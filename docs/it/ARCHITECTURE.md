<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

   Copyright (C) 2026  VD171
   SPDX-License-Identifier: Apache-2.0

   Licensed under the Apache License, Version 2.0; you may obtain a copy at
   http://www.apache.org/licenses/LICENSE-2.0

   Site           : https://vd171.ru
   Site           : https://vd.priv8.ru
   Site           : https://vd171.github.io/VD-Modules/
   Source         : https://github.com/VD171/VD-dropbear
   GitHub         : @VD171 https://github.com/VD171
   XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
   XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
   Telegram       : @VD_Priv8 https://t.me/VD_Priv8
   Channel        : @Priv8_VD https://t.me/Priv8_VD
   Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
   E-mail         : vd.priv8@pm.me
  ======================================================================
-->

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · Italiano · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architettura

VD Dropbear è un modulo KernelSU / APatch / Magisk che esegue esattamente un daemon SSH Dropbear,
guidato interamente dalla configurazione. Nulla del server SSH è cablato a un singolo dispositivo,
tutto ciò che è specifico è configurazione di runtime o un segreto.

## Componenti

- `module/common/vddropbear.sh`, la libreria centrale: carica la configurazione (con default
  incorporati sicuri), risolve l'archivio dei segreti, garantisce una host key, costruisce il vettore di
  argomenti di Dropbear e gestisce una singola istanza del daemon (start / stop / status / restart).
- `module/service.sh`: punto d'ingresso all'avvio. Rispetta la politica di avvio BFU/AFU, in modalità
  AFU attende che lo storage credential-encrypted si sblocchi senza bloccare l'avvio.
- `module/action.sh`, il pulsante **Action** del manager: avvia il daemon, o ne riporta lo stato se è già in esecuzione. Non legge mai lo stdin
  e distacca il daemon nella sua sessione, così il manager non si blocca.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: il backend e la pagina della WebUI.
- `patches/`: piccole patch verificabili applicate a Dropbear upstream in fase di build.
- `scripts/build.sh`, `scripts/build-bundles.sh`: la build. `.github/workflows/release.yml`: un dispatch manuale che ricompila i binari, dimostra che corrispondono a quelli committati, comprime l'albero e pubblica la release. Questa è la release dell'upstream; le release di questo fork escono da `.forgejo/module-ci.sh` e `.forgejo/module-ci.conf`, i workflow di GitHub qui non vengono eseguiti.

## Ciclo di vita del daemon (istanza singola)

`vddb_start` carica la configurazione, garantisce che esista una host key, ferma ogni
listener in esecuzione, avvia un daemon e attende che sia attivo. Ogni sessione aperta è un fork del listener con
lo stesso nome di processo, quindi il listener viene identificato dal suo file pid. Un riavvio sostituisce solo il
listener e le sessioni aperte sopravvivono, mentre `vddb_stop_all` (**Arresta** nella WebUI, oppure `ENABLED=0`)
chiude anche quelle. Quando una configurazione che non è mai partita fallisce, il daemon viene riavviato con le impostazioni di avvio dell'ultima che
ha funzionato (`config.good`), sia al boot sia da Action e dalla WebUI. Il binario è distribuito come `vddropbear`, così il suo nome di processo
corrisponde esattamente a `pgrep -x` (il `mksh` di Android non ha `exec -a`). Viene avviato con `setsid`
così da distaccarsi dal gruppo di processi del chiamante: è questo che impedisce all'Action del manager
di bloccarsi.

`setsid` non ha mai coperto i cgroups, e quella lacuna era una vera regressione: il pulsante Action e
la WebUI girano dentro l'app del manager, così un daemon avviato da uno dei due ereditava il freezer
cgroup dell'app (`/apps/uid_<uid>/pid_<pid>`). Il `CachedAppOptimizer` di Android congela quel cgroup
non appena mette l'app in cache, e il daemon viene congelato con esso mentre tiene ancora il suo
socket in ascolto. Le connessioni TCP continuano a completarsi perché il backlog vive nel kernel, ma
nulla chiama `accept()`, così i client restano bloccati su
"Connection established ... Local version string" senza errore su nessuno dei due lati, e
`/proc/<pid>/wchan` riporta `do_freezer_trap` invece di `do_select`. Ora `vddb_escape_freezer` sposta
la shell che fa lo spawn nel cgroup root (che il freezer non tocca mai) prima del fork, così il daemon
eredita questa uscita. È un no-op al boot (già su `/`) e sulle piattaforme senza freezer, non
"semplificare" lo spawn riportandolo a un `setsid` nudo.

Un avvio al boot che fallisce, o che lascia non associato un indirizzo di `LISTEN_ADDRESSES`, viene ritentato in background, sempre meno spesso, finché tutti gli indirizzi non sono associati o qualcuno non ferma il daemon. Gli indirizzi IPv6 non vengono controllati. Avvii e arresti non si sovrappongono mai: un unico blocco mette in fila il nuovo tentativo del boot, il pulsante Action e la WebUI. Il log del daemon viene ridotto alla sua parte più recente quando supera 1 MiB.

## L'archivio dei segreti (CE vs DE, BFU vs AFU)

Le impostazioni non sono segrete e risiedono sullo storage device-encrypted (`/data/adb/vddropbear`),
leggibile all'avvio. I segreti (host key, `authorized_keys`, hash delle password) risiedono per
impostazione predefinita sullo storage **credential-encrypted** (`/data/misc_ce/0/vddropbear`), che si
sblocca solo dopo l'autenticazione dell'utente. Attivare `START_IN_BFU` sposta i segreti sullo storage
device-encrypted così che il daemon possa avviarsi prima del primo sblocco, al prezzo di rendere quei segreti leggibili prima. Quando la WebUI cambia l'impostazione, trasferisce i segreti nel nuovo
archivio e rimuove la vecchia copia.

## L'insieme di patch

Il server SSH resta Dropbear upstream, le nostre modifiche sono poche patch verificabili (vedi
[patches/README.md](../../patches/README.md)):

- un banner d'identità neutro, configurabile a runtime;
- `authorized_keys` letto da un percorso impostato tramite environment (così le chiavi vivono nell'archivio dei segreti);
- autenticazione con password contro un file di hash PBKDF2 anziché il `crypt()`/shadow di sistema, che
  Android non ha (vedi [BUILDING.md](BUILDING.md));
- una patch di home di sessione e shell di login, così che `HOME_DIR` e `LOGIN_SHELL` abbiano effetto
  (bionic non ha `/etc/passwd`, quindi senza di essa la home e la shell di root erano fisse);
- `/system/bin/sh` accettata come shell di login su Android, che non ha `/etc/shells`;
- una `\"` con escape dentro `command="..."` in `authorized_keys` non chiude più l'elenco delle opzioni;
- la cartella degli strumenti inclusi, consegnata come descrittore aperto a una sessione che non è root e non può entrare in `/data/adb`.

## La WebUI

Una pagina statica nella WebUI del manager (KernelSU / APatch / WebUI-X). Guida
`module/common/vddb-webui.sh` attraverso il bridge `ksu.exec`: stato, start/stop/restart, lettura/scrittura
della configurazione e gestione di chiavi e account password. I dati attraversano il bridge
codificati in base64 o protetti da virgolette shell, così la shell non li interpreta mai, gli hash delle password sono calcolati nel
browser con WebCrypto, così la password in chiaro non lascia mai la pagina.

<!-- doc-footer -->

---

> _Questa documentazione è stata generata con Claude (Anthropic) ed è gestita da VD171. Correzioni e miglioramenti sono benvenuti, vedi [CONTRIBUTING.md](CONTRIBUTING.md)._
