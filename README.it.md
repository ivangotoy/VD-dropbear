<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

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

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/it-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/it-USER-GUIDE">Guida utente</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/it-CONFIGURATION">Configurazione</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/it-ARCHITECTURE">Architettura</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/it-AI-AGENTS">Agenti AI</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · Italiano · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

Un **server SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) autonomo e completamente configurabile**,
distribuito come modulo KernelSU / APatch / Magisk. Si avvia da solo e non dipende da nessun altro modulo.

> ⚠️ **Per impostazione predefinita, un login apre una shell ROOT completa.** Trattala come le chiavi del
> dispositivo: preferisci le chiavi pubbliche alle password e tieni la porta lontana da Internet pubblica.

## Schermate

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Perché

Il modo nativo di Android per ottenere una shell sul proprio telefono è ADB (debug USB), e attivarlo è
invasivo e ti espone. `adb_enabled` e `development_settings_enabled` sono impostazioni leggibili da
chiunque: qualsiasi app, SDK o libreria antifrode / RASP può leggerle, la connessione viene registrata e
non esiste un modo supportato per nascondere che ADB è, o è mai stato, attivo. L'esposizione ti segue
anche su un telefono stock e non rootato: per ottenere una shell devi dichiararlo.

VD Dropbear è l'alternativa privata. Su un dispositivo rootato ti dà un vero server SSH: shell root,
SFTP e rsync sulla rete, senza la traccia `adb_enabled`, senza il flag di debug USB, con un banner
che nasconde la versione e con credenziali che controlli tu. Il tuo accesso resta tuo, invece di un
flag "sto venendo sottoposto a debug" leggibile a livello globale che qualunque cosa sul dispositivo può leggere.

## Funzionalità

- **Un solo daemon, sempre.** Si avvia al boot e dal pulsante **Action** del manager, e puoi
  **avviarlo / arrestarlo / riavviarlo** dalla WebUI in qualsiasi momento, mai più di un'istanza.
- **Tutto è configurabile** dalla WebUI (o da `/data/adb/vddropbear/config`):
  - porta, e bind su loopback / tutte / IPv4 / IPv6 / indirizzi specifici
  - **avvio prima del primo sblocco (BFU) o solo dopo di esso (AFU)**, un singolo interruttore
  - autenticazione a chiave pubblica e/o a password, numero massimo di tentativi di autenticazione
  - shell di login, `HOME`, environment aggiuntivo
  - timeout di inattività, keepalive, finestra di ricezione
  - port forwarding locale / remoto e gateway ports (tutti **disattivati** di default)
  - tipo di host key (ed25519 / ecdsa)
- **Banner di versione nascosto.** Il protocollo SSH richiede *un* banner, quindi non può essere rimosso,
  ma VD Dropbear lo sostituisce con uno che non rivela né il server né la sua versione. Lo scambio di
  chiavi permette comunque di capire che è un Dropbear, quindi questo nasconde la versione, non il software.
- **Segreti conservati con criterio** (vedi [Modello di sicurezza](#modello-di-sicurezza)).
- **Porta le tue credenziali.** Aggiungi chiavi autorizzate e account con password. Un login viene
  eseguito come l'account con cui ti autentichi: **root** per impostazione predefinita, oppure un account
  Android con privilegi inferiori (`shell`, `system`) con una password. L'accesso con chiave funziona solo per root. La WebUI chiede una
  password di almeno 12 caratteri e non la memorizza mai in chiaro.
- **Trasferimento e sincronizzazione file integrati.** Il pacchetto include `sftp-server`, `scp` e
  `rsync`, così SFTP, sshfs, client GUI e backup funzionano tutti sulla stessa connessione.
- **SSH via USB, senza ADB.** Attiva il tethering USB e lega il daemon all'indirizzo USB: la stessa sessione via cavo, più veloce e stabile del wifi per i trasferimenti grandi.
- **Ogni dispositivo ed emulatore.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Il daemon è compilato per Android 7.0 e versioni successive, gli strumenti di trasferimento file per Android 9.
- **WebUI localizzata e con temi.** L'interfaccia parla 22 lingue (con riconoscimento della scrittura
  da destra a sinistra per l'arabo e il persiano), con i temi **Sistema / Scuro / Chiaro** e una scala
  dell'interfaccia regolabile. Ogni scelta viene ricordata sul dispositivo, tutto in **Interfaccia**, nella scheda **Impostazioni**.

## Agenti AI

Un endpoint SSH sempre attivo trasforma il tuo telefono in qualcosa che un **agente AI autonomo può
operare direttamente**. Qualsiasi agente in grado di guidare una shell o una connessione SSH (Claude
Code, aider, uno script con un LLM nel loop, la tua automazione) ottiene una vera sessione root sul
dispositivo, sulla rete, senza cavo USB e senza nessuno dei flag di debug di ADB che ti espongono.
L'agente vede una normale shell in stile Linux e può:

- leggere e modificare file, cambiare impostazioni e gestire moduli, pacchetti e servizi;
- analizzare log, prelevare artefatti ed eseguire diagnostica o analisi forense su richiesta;
- spostare e sincronizzare file in entrambe le direzioni tramite `scp` / `sftp` / `rsync`, per backup, migrazioni o provisioning;
- gestire da un unico posto un'intera flotta di dispositivi rootati, ciascuno raggiungibile con la propria chiave.

Poiché il progetto è pensato per essere **AI-friendly** (un file di configurazione documentato, un
esplicito [contratto env](patches/README.md) di runtime, percorsi prevedibili e stato in testo semplice),
un agente può scoprire come usarlo senza tirare a indovinare.

> **Root per impostazione predefinita, quindi trattalo come root.** Un login predefinito entra come root,
> e puoi anche accedere come un account con privilegi inferiori (`shell`, `system`), vedi
> l'avviso qui sotto. Quando affidi l'accesso a un agente, dagli una credenziale propria (non la tua
> chiave personale) e limita i bind alle reti di cui ti fidi (un indirizzo VPN, o loopback quando l'agente
> gira sul dispositivo stesso, mai l'internet aperta). Per
> limitarne la portata, puntalo a un account con privilegi inferiori come `shell`, che richiede il login con
> password. Altrimenti tieni disattivata l'autenticazione a password. Rimuovere una chiave blocca i nuovi
> accessi, e **Arresta** nella WebUI chiude anche tutte le sessioni aperte.

## Installazione

Flasha lo zip del modulo nel manager KernelSU, APatch o Magisk (o da riga di comando con
`ksud module install` / `apd module install`) e riavvia, perché è allora che il manager lo attiva. Poi apri la sua
**WebUI**, imposta la porta e aggiungi le tue chiavi. Magisk non ha una WebUI propria: apri la pagina con un'app che
ospita le WebUI dei moduli, come KsuWebUIStandalone o WebUI X.

## Modello di sicurezza

### Dove vivono i segreti: BFU vs AFU

`/data/adb` è uno storage **device-encrypted (DE)**: viene decrittato *prima* che l'utente sblocchi il
telefono (Before First Unlock), quindi tutto ciò che vi si trova è leggibile prima dello sblocco.
`/data/misc_ce` è **credential-encrypted (CE)**: Android lo mantiene crittato finché l'utente non sblocca
(After First Unlock).

- **Modalità AFU (default, `START_IN_BFU=0`):** il daemon attende lo sblocco e legge la sua host key,
  `authorized_keys` e gli hash delle password dallo storage CE. Massima protezione, SSH funziona solo dopo
  che il dispositivo è stato sbloccato almeno una volta dal boot.
- **Modalità BFU (`START_IN_BFU=1`):** il daemon si avvia prima dello sblocco così puoi fare SSH presto
  (per esempio, per sbloccare il dispositivo da remoto). I suoi segreti vivono allora sullo storage DE e
  sono leggibili prima dello sblocco, un compromesso deliberato e documentato. Attivala solo se hai bisogno
  di SSH prima dello sblocco.

Cambiare modalità nella WebUI sposta le chiavi, le password e la host key nell'altro storage, così nulla di
leggibile resta indietro. Se modifichi il file di configurazione a mano, spostale tu.

Deliberatamente **non** aggiungiamo una nostra cifratura sopra a CE: è già crittato con la credenziale
dell'utente, e sovrapporre un altro cifrario richiederebbe una chiave che deve risiedere da qualche parte
(su DE sarebbe esposta, derivarla dalla credenziale dell'utente non fa che re-implementare CE). Darebbe
un falso senso di sicurezza, non una protezione reale.

### Password

Il login con password è **disattivato di default**, perché un login è root per impostazione predefinita e le chiavi sono molto più
sicure. Quando imposti una password, la WebUI chiede almeno 12 caratteri e memorizza solo un hash, mai
testo in chiaro.

## Compilazione

Il binario del server è compilato a partire dall'**upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
con un piccolo set di patch verificabili (vedi [`patches/`](patches/)): una stringa di identità
neutra/configurabile, percorsi guidati dalla configurazione per `authorized_keys` e il file delle password,
una patch di home di sessione e shell di login, `/system/bin/sh` accettata come shell di login su Android, e
una virgoletta con escape dentro `command="..."` in `authorized_keys` che non chiude più l'elenco delle opzioni. Inoltre: la cartella degli strumenti inclusi, consegnata come descrittore aperto a una sessione che non è root e non può entrare in `/data/adb`. I binari vengono ricompilati in locale con `scripts/build.sh` e
committati, con il loro sha256 in `module/bin/PROVENANCE.json`, che la CI verifica prima di assemblare lo zip. Vedi [`.github/workflows/`](.github/workflows/) e
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Aggiornamenti incrementali (VDLU)

VD Dropbear include il motore **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (incorporato in `module/vdlu/`): il modulo si aggiorna da solo scaricando soltanto i file cambiati (blob indirizzati per contenuto + un `manifest.json` firmato), invece di riscaricare l'intero `.zip`. Profilo **Hardened**: la firma ed25519 è obbligatoria e i downgrade sono bloccati, il `.zip` completo resta valido come fallback.

- **Attivo per impostazione predefinita:** controlla il feed firmato e installa ciò che è cambiato al boot (in background, senza mai bloccarlo) e quando apri la WebUI. Entrambi gli interruttori sono nella scheda **Aggiornamenti**.
- **LIVE** (senza riavvio): i file vengono sostituiti sul posto. Un no-op quando nessun feed è raggiungibile.
- **Stato** in `/data/adb/vddropbear/vdlu/`, fuori dal modulo: impostazioni e download sopravvivono a un reflash, un aggiornamento in corso no.
- **WebUI:** un pannello **Aggiornamenti** con un toast di avanzamento e annulla, un criterio di rete e una modalità silenziosa.

## Documentazione

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/it-Home)**: la documentazione completa, consultabile online.
- **[Guida utente](https://github.com/VD171/VD-dropbear/wiki/it-USER-GUIDE)**: installazione, chiavi, password, connessione, trasferimento file, BFU/AFU.
- **[Configurazione](https://github.com/VD171/VD-dropbear/wiki/it-CONFIGURATION)**: ogni impostazione, con i valori predefiniti.
- **[Architettura](https://github.com/VD171/VD-dropbear/wiki/it-ARCHITECTURE)** e **[Struttura dei file](https://github.com/VD171/VD-dropbear/wiki/it-FILE-STRUCTURE)**: come funzionano il modulo e il daemon, e dove si trova ogni cosa.
- **[Agenti AI](https://github.com/VD171/VD-dropbear/wiki/it-AI-AGENTS)**: usare un agente autonomo via SSH, in sicurezza.
- **[Compilazione](https://github.com/VD171/VD-dropbear/wiki/it-BUILDING)**: il build e la storia di crypt()/cross-compilazione su Android.
- **[Come contribuire](CONTRIBUTING.md)** e **[Sicurezza](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** e **[Codice di Condotta](CODE_OF_CONDUCT.md)**.

Ogni pagina della wiki è tradotta anche in ciascuna lingua del selettore qui sopra, le stesse fonti si trovano sotto [`docs/`](docs/).
<!-- /vd-docs -->

## Vedi anche

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: spoofing globale dell'impronta del dispositivo, sull'intero dispositivo con ambito per app e una WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: backup e ripristino completi di app e dati come root, gestiti interamente da una WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: i tuoi servizi Google (RCS, Wallet, attestazioni Play Integrity), letti sul tuo dispositivo tramite root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: un installer root via sideload senza attriti per APK singoli, in batch e split, con un interruttore per il verificatore Play Protect e spoofing dell'origine di installazione.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: un debugger di metodi per il dispositivo che legge ogni voce tramite ogni metodo in grado di leggerla e li confronta fianco a fianco.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: un motore di autoaggiornamento incrementale e senza flash, integrato nei moduli KernelSU, APatch e Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: la casa e il catalogo dell'ecosistema Android di VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: un dataset di fingerprint `build.prop` di Pixel (fork di [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: usa Telegram come archivio di oggetti da un piccolo CLI Go.

## Contatti

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## Licenza

Il codice proprio di VD Dropbear è **Apache-2.0**, vedi [LICENSE](LICENSE). Il modulo include anche
binari di terze parti: [Dropbear](https://matt.ucc.asn.au/dropbear/) (stile MIT), `sftp-server` e `scp`
di OpenSSH (BSD) e `rsync` (GPL-3.0), ciascuno sotto la propria licenza, vedi
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), incluso come rispettiamo la GPL per rsync. Il nostro
codice Apache-2.0 non ne è influenzato (il binario GPL è semplicemente aggregato, non linkato).

## Marchi

VD Dropbear è un progetto indipendente e non ufficiale, non affiliato né approvato da alcuna terza parte.
"Android" è un marchio di Google LLC. "SSH" è un marchio registrato di SSH Communications Security. VD
Dropbear funziona interamente sul tuo dispositivo.

## Etichette

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Unisciti al canale per gli aggiornamenti:** @Priv8_VD https://t.me/Priv8_VD
