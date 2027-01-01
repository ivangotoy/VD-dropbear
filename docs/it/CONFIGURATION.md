<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Configuration reference.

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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · Italiano · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Configurazione

Le impostazioni risiedono in `/data/adb/vddropbear/config` (inizializzate da
`module/common/config.default` all'installazione). La **WebUI** modifica questo file al posto tuo, puoi
anche modificarlo a mano. Viene caricato come shell, quindi usa `KEY=value` senza spazi attorno a `=`, e metti
tra virgolette un valore che contiene spazi o `;`.
Le impostazioni non sono segrete e risiedono sullo storage device-encrypted, i segreti (host key,
chiavi autorizzate, hash delle password) risiedono nell'archivio dei segreti, mai qui.

Applica le modifiche riavviando il daemon (il **Salva e riavvia** della WebUI fa questo). L'ultima
configurazione che si è davvero avviata è conservata in `config.good`: quando una nuova non riesce ad avviarsi, la
porta, i bind, la finestra di ricezione, il tipo di host key e `START_IN_BFU` vengono ripresi da lì. Possono essere più ampi
di quelli nuovi, quindi un permesso di accesso o di forwarding resta attivo solo se entrambe le configurazioni lo
concedono.

## Generale

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `ENABLED` | `1` | Consente al daemon di girare. `0` blocca ogni avvio (boot, Action, WebUI), e applicarlo ferma un daemon in esecuzione e le sue sessioni. |
| `START_IN_BFU` | `0` | `0`: avvia solo dopo il primo sblocco (AFU), i segreti restano sullo storage credential-encrypted (CE). `1`: avvia anche prima del primo sblocco (BFU), i segreti risiedono sullo storage device-encrypted (DE), leggibili prima dello sblocco. Cambiarlo nella WebUI sposta i segreti, una modifica a mano no. |
| `PORT` | `2222` | Porta di ascolto predefinita (le porte per-bind possono sovrascriverla in `LISTEN_ADDRESSES`). |

## Ascolto / bind (componibili)

È ammessa qualsiasi combinazione, i bind selezionati vengono uniti. Se cancelli tutto, VD Dropbear fa
il bind su loopback anziché su ogni interfaccia.

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Ascolta su `127.0.0.1` / `::1`. Con solo questo attivo, nessun'altra macchina può connettersi, ma tutte le app sul dispositivo possono ancora farlo. |
| `LISTEN_ALL` | `0` | Ascolta su ogni interfaccia (`0.0.0.0` / `::`), espone il dispositivo. |
| `LISTEN_IPV4` | `1` | Includi i bind IPv4. |
| `LISTEN_IPV6` | `1` | Includi i bind IPv6. |
| `LISTEN_ADDRESSES` | `""` | Bind specifici aggiuntivi, separati da virgola: `addr` (usa `PORT`) o `addr:port`, IPv4 o IPv6. |

All'avvio, un indirizzo che non esiste ancora (il Wi-Fi ancora in connessione, per esempio) viene associato dal daemon stesso appena compare, sia che il daemon lo stesse aspettando per avviarsi sia che fosse già in esecuzione sugli altri indirizzi. Dopo un avvio manuale, lo stato mostra gli indirizzi su cui non ha potuto ascoltare: riavvia il daemon quando esistono. Vengono controllati solo gli indirizzi IPv4: finché il daemon è in esecuzione su un altro indirizzo, un IPv6 mancante non viene né mostrato né ritentato.

> **SSH via USB (senza wifi, senza ADB).** Attiva il **tethering USB** del telefono e aggiungi il suo indirizzo USB (lo vedi con `ip addr`, le versioni più recenti di Android lo cambiano) a `LISTEN_ADDRESSES`, con `LISTEN_ALL` disattivato. Il daemon è così raggiungibile solo tramite il cavo, di norma più veloce e stabile del wireless per i trasferimenti grandi. Il bind sull'indirizzo avviene all'avvio del daemon, quindi attiva prima il tethering e poi premi **Salva e riavvia**.

## Identità

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Usa `IDENT_STRING` quando è valida. In ogni altro caso il banner è neutro (`SSH-2.0-ssh`), `0` non rivela mai la versione. |
| `IDENT_STRING` | `""` | Un'identità personalizzata: `SSH-2.0-` più un nome, meno di 64 caratteri, senza spazi né altri `-`. Vuota o non valida usa il default neutro. |

## Autenticazione

Un accesso viene eseguito con l'account con cui ti autentichi: **root** per impostazione predefinita, oppure un account con privilegi inferiori (`shell`). Le chiavi sono il default e accedono solo come root, `shell` richiede una password. Le password sono opzionali.

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Consenti l'accesso con chiave pubblica (legge le chiavi autorizzate nell'archivio dei segreti). |
| `PASSWORD_AUTH` | `0` | Consenti l'accesso con password. Quando è disattivato, il daemon viene avviato con l'autenticazione password disabilitata. |
| `MAX_AUTH_TRIES` | `3` | Tentativi falliti consentiti per connessione. `0`, vuoto o non valido significa `3`. |

## Sessione / environment

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell di login (percorso assoluto). Vuota usa il default dell'account. |
| `HOME_DIR` | `/data/adb` | `HOME` e directory iniziale della sessione (percorso assoluto). Vuota usa la home di root (`/`). Solo root può entrare in quella predefinita. |
| `PASS_ENV` | `1` | Passa l'environment di piattaforma del daemon (`BOOTCLASSPATH`, ecc.) alle sessioni di login, necessario per gli strumenti root-ops eseguiti tramite SSH che richiamano il framework Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Environment aggiuntivo, `'K=V;K2=V2'` (richiede `PASS_ENV` attivo). Una voce che non è nella forma `NAME=value` viene ignorata. I nomi che iniziano con `DROPBEAR_` vengono ignorati. |
| `IDLE_TIMEOUT` | `0` | Disconnetti dopo N secondi di inattività. `0` disabilita. |
| `KEEPALIVE` | `0` | Invia un keepalive ogni N secondi. `0` disabilita. |
| `RECEIVE_WINDOW` | `""` | Dimensione della finestra di ricezione di Dropbear. Vuota usa il default. |

## Forwarding (disattivato per impostazione predefinita)

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Consenti il port forwarding locale (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Consenti il port forwarding remoto (`-R`). |
| `GATEWAY_PORTS` | `0` | Consenti alle porte remote inoltrate di fare il bind su tutte le interfacce (richiede `ALLOW_REMOTE_FORWARD`). |

## Host key

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Tipo di host key: `ed25519` o `ecdsa`. Generata al primo avvio nell'archivio dei segreti. |

> **RSA è stato rimosso come tipo di host key**: le sue firme `ssh-rsa` legacy (SHA-1) non sono sicure, e `ed25519` ed `ECDSA` sono moderne, molto più robuste e veloci.

> **Una host key `ecdsa` creata da una versione precedente alla v1.17** proviene da un Dropbear con una falla nel modo di generarla
> (CVE-2026-146431). Elimina `hostkey_ecdsa` dall'archivio dei segreti e riavvia per ottenerne una nuova.

## L'archivio dei segreti

Non configurato qui, risolto da `START_IN_BFU`:

- **AFU (default):** `/data/misc_ce/0/vddropbear/secret`: credential-encrypted, disponibile solo dopo
  che sblocchi il dispositivo.
- **BFU:** `/data/adb/vddropbear/secret`: device-encrypted, leggibile prima del primo sblocco.

Contiene la host key, `authorized_keys` e il file di hash `passwd`. Vedi
[BUILDING.md](BUILDING.md) per il formato dell'hash delle password.

## Aggiornatore

La scheda **Aggiornamenti** conserva le proprie impostazioni in `/data/adb/vddropbear/vdlu/config`:

| Chiave | Predefinito | Significato |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Cerca aggiornamenti, e li installa, quando si apre la WebUI. |
| `auto_on_reboot` | `1` | Lo stesso a ogni boot, anche quando il daemon è disabilitato. Con `0`, un aggiornamento che attende già un riavvio viene comunque completato. |
| `silent_update` | `0` | Non mostra la barra di riavvio. |
| `boot_retry_interval` | `30` | Secondi tra un tentativo e il successivo all'avvio quando non c'è rete, nessuna consentita da `net_policy`, o la connessione cade. Dopo ogni richiesta fallita l'attesa raddoppia, fino a 15 minuti, finché la rete resta disponibile. |
| `boot_retry_minutes` | `1440` | Per quanto tempo continuare a provare. `0` disabilita i nuovi tentativi. |
| `net_policy` | `any` | Rete consentita per i download: `any`, `wifi` o `mobile`. Il piccolo controllo di una nuova versione avviene su qualsiasi rete. |
| `source` | il feed pubblico | Da dove viene letto il feed firmato. |
| `channel` | `stable` | Canale di rilascio del feed. Esiste solo `stable`. |
| `profile` | `hardened` | Firma obbligatoria e downgrade bloccati. Lascialo com'è. |

L'aggiornatore non modifica mai i propri file (la cartella `vdlu/` del modulo): un nuovo motore o una nuova chiave di firma arriva solo installando il `.zip`.
Un nuovo binario del daemon ha effetto al prossimo riavvio del daemon.

Imposta entrambe le chiavi `auto_` a `0` e il modulo non effettua alcuna richiesta di rete, a meno che tu non prema un pulsante.

## Preferenze dell'interfaccia

La lingua, il tema e la scala dell'interfaccia della WebUI **non** fanno parte di questa
configurazione. Sono impostazioni di visualizzazione personali, mantenute dalla WebUI sul dispositivo
e scelte in **Interfaccia**, nella sua scheda **Impostazioni**, senza effetto sul daemon o sul file di configurazione.
Vedi la [guida utente](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Questa documentazione è stata generata con Claude (Anthropic) ed è gestita da VD171. Correzioni e miglioramenti sono benvenuti, vedi [CONTRIBUTING.md](CONTRIBUTING.md)._
