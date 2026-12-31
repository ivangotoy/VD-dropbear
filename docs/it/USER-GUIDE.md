<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · Italiano · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Guida utente

VD Dropbear dà al tuo dispositivo con root un server SSH privato. Questa guida ti porta
dall'installazione a una connessione funzionante, incluso il trasferimento di file e la modalità
prima del primo sblocco (BFU).

> **Un accesso è per impostazione predefinita una shell root completa.** Preferisci le chiavi alle password, fai il
> bind solo su reti di cui ti fidi e non esporre mai la porta all'Internet aperta senza un motivo.

## 1. Installazione

Flasha lo zip del modulo nel manager **KernelSU**, **APatch** o **Magisk** (oppure da una shell con
`ksud module install` / `apd module install`) e riavvia, perché è allora che il manager lo attiva. Poi
apri la **WebUI** del modulo. Magisk non ha una WebUI propria: apri la pagina con un'app che ospita le WebUI dei moduli,
come KsuWebUIStandalone o WebUI X.

## 2. Aggiungi una chiave (consigliato)

Nella WebUI, sotto **Chiavi autorizzate**, incolla la tua chiave pubblica (`ssh-ed25519 AAAA... you@host`)
e premi **Aggiungi chiave**. Le chiavi sono il default e il modo più sicuro per entrare.

Per generare una chiave sul tuo computer, se non ne hai una:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # incolla questo nella WebUI
```

## 3. Oppure imposta una password

L'accesso con password è disattivato per impostazione predefinita (un accesso è root per impostazione predefinita, quindi le
chiavi sono da preferire). Per abilitarlo, attiva **Accesso con password** nelle impostazioni, poi sotto
**Account con password** imposta una password per l'utente di accesso. L'hash viene calcolato nel tuo
browser con PBKDF2, la password stessa non lascia mai la pagina.

## 4. Scegli una porta e dove ascoltare

Sotto **Impostazioni**, imposta la **Porta** e scegli i bind. Per impostazione predefinita VD Dropbear
ascolta solo su **loopback**, che nessun'altra macchina può raggiungere. Per la tua LAN o una VPN, aggiungi l'indirizzo che il
dispositivo ha lì a **Bind aggiuntivi**. Evita **Ascolta su tutte le interfacce** a meno che tu non comprenda l'esposizione.

Premi **Salva e riavvia** per applicare. Le sessioni SSH aperte sopravvivono a un riavvio del daemon. Se il
daemon non riesce ad avviarsi con la nuova porta o i nuovi indirizzi, torna in ascolto sugli ultimi che funzionavano, con
le opzioni di password e di forwarding più restrittive tra le vecchie e le nuove, e la WebUI lo segnala.

## 5. Connetti

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` e `rsync` sono inclusi, così SFTP, `sshfs`, i client GUI e i backup funzionano
tutti sulla stessa connessione.

### Connettersi via USB (senza wifi, senza ADB)

Per trasferimenti più veloci e stabili, senza alcuna rete di mezzo, raggiungi il daemon tramite il cavo USB usando il **tethering USB**, senza ADB né debug USB:

1. Collega il cavo, poi sul telefono attiva il **tethering USB** (Impostazioni -> Rete -> Hotspot e tethering).
2. Il telefono entra in una piccola rete solo-USB. Trova il suo indirizzo con `ip addr`: le versioni più vecchie di Android usano sempre `192.168.42.129`, quelle più recenti ne scelgono un altro ogni volta.
3. Con il tethering ancora attivo, torna al passo 4 qui sopra, aggiungi quell'indirizzo al campo **Bind aggiuntivi** (`LISTEN_ADDRESSES`) e lascia **tutte le interfacce** disattivato, così il daemon risponde solo tramite il cavo.

Poi connettiti all'indirizzo USB invece che a quello wireless:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Sostituisci `192.168.42.129` con l'indirizzo mostrato dal tuo dispositivo.


## 6. Prima del primo sblocco (BFU)

Per impostazione predefinita il daemon si avvia solo **dopo** che hai sbloccato il dispositivo una
volta (AFU), perché i suoi segreti risiedono sullo storage credential-encrypted. Questa protezione richiede un PIN, una sequenza o una password nella schermata di blocco. Se hai bisogno di SSH
**prima** del primo sblocco (per esempio per sbloccare un dispositivo da remoto dopo un riavvio),
attiva **Avvia prima del primo sblocco (BFU)**. La WebUI sposta allora le chiavi, le password e la host key sullo
storage device-encrypted, che è leggibile prima dello sblocco: un compromesso deliberato e documentato.
Disattivandolo tornano al loro posto. Vedi [Modello di sicurezza](../../README.it.md#modello-di-sicurezza) nel
README.

## 7. Controllare il daemon

- **WebUI:** **Avvia**, **Riavvia** (le sessioni aperte sopravvivono), **Arresta** (chiude anche quelle), e stato in tempo reale (in esecuzione, PID, porta, modalità, fingerprint della host key).
- **Pulsante Action del manager:** avvia il daemon, o ne riporta lo stato se è già in esecuzione.
- Si avvia anche automaticamente al boot (a meno che tu non lo disabiliti).

## 8. Personalizza l'interfaccia

La sezione **Interfaccia**, in cima a **Impostazioni**, adatta la WebUI a te senza toccare il daemon:

- **Lingua.** Scegli tra 22 lingue. Il layout segue automaticamente le scritture da destra a sinistra
  (arabo, persiano).
- **Tema.** Passa tra **Sistema** (segue il dispositivo), **Scuro** e **Chiaro**.
- **Scala dell'interfaccia.** Rendi l'intera interfaccia più grande o più piccola per adattarla al tuo
  schermo.

Ogni scelta viene salvata sul dispositivo e applicata alla successiva apertura della WebUI. Niente di
tutto ciò cambia il modo in cui gira il daemon SSH.

## 9. Aggiornamenti

Il modulo si aggiorna da solo da un feed firmato, e questo è **attivo per impostazione predefinita**: controlla e
installa al boot e quando apri la WebUI. La scheda **Aggiornamenti** contiene entrambi gli interruttori, un
controllo manuale, un criterio di rete (qualsiasi, solo Wi-Fi, solo dati mobili) e una modalità silenziosa. Vedi
la [Configurazione](CONFIGURATION.md) per tutte le chiavi.

## Risoluzione dei problemi

- **Non si avvia.** Controlla `/data/adb/vddropbear/state/daemon.log`. Assicurati che **Abilitato** sia
  attivo e che sia stato possibile generare una host key. Se gli indirizzi su cui ascolta non esistono ancora all'avvio, parte da solo appena ne compare uno.
- **Chiave rifiutata.** Verifica che la riga della chiave pubblica sia esattamente quella che il tuo
  client offre, e che il nome utente sia `root`: l'accesso con chiave funziona solo per root.
- **Non riesco a connettermi da un'altra macchina.** Probabilmente sei ancora in bind solo su loopback:
  aggiungi l'indirizzo del dispositivo a **Bind aggiuntivi** e premi **Salva e riavvia**.
- **SFTP/scp fallisce ma la shell funziona.** Gli strumenti di trasferimento file sono compilati per Android 9 e versioni
  successive. Funzionano anche per `shell` e `system`: una sessione di questo tipo parte in `/` e usa percorsi completi. Lo stato della WebUI mostra l'ABI rilevata.

<!-- doc-footer -->

---

> _Questa documentazione è stata generata con Claude (Anthropic) ed è gestita da VD171. Correzioni e miglioramenti sono benvenuti, vedi [CONTRIBUTING.md](CONTRIBUTING.md)._
