<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   File structure.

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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · Italiano · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Struttura dei file

## Nel repository

```
VD-dropbear/
├── module/                # il modulo installabile
│   ├── module.prop        # id, nome, versione
│   ├── service.sh         # punto d'ingresso al boot (criteri di avvio BFU/AFU)
│   ├── action.sh          # Action del manager: avvia il daemon o ne riporta lo stato
│   ├── customize.sh       # configurazione al momento dell'installazione
│   ├── uninstall.sh       # ferma il daemon alla rimozione
│   ├── sepolicy.rule      # regole SELinux (non ne serve nessuna, documentato)
│   ├── update.json        # informazioni di versione per il controllo degli aggiornamenti del manager
│   ├── common/
│   │   ├── vddropbear.sh  # libreria principale (config, archivio dei segreti, daemon, argv)
│   │   ├── vddb-webui.sh  # backend della WebUI (i verbi che la pagina richiama)
│   │   └── config.default # configurazione predefinita inclusa (documentata)
│   ├── webroot/
│   │   ├── index.html     # la WebUI
│   │   ├── scripts.js     # logica della pagina
│   │   ├── styles.css     # stili della pagina
│   │   ├── lang/          # testi dell'interfaccia, un file per lingua
│   │   ├── vdlu-i18n/     # testi del pannello Aggiornamenti, un file per lingua
│   │   └── assets/        # logo
│   ├── bin/<abi>/         # binari SSH committati (la CI li ricompila per dimostrarli riproducibili)
│   ├── vdlu/              # il motore dell'aggiornatore, il suo verificatore e la chiave attendibile
│   ├── licenses/          # licenze dei binari inclusi
│   ├── .vd/               # controllo di integrità eseguito quando si flasha lo zip
│   └── META-INF/          # stub installer Magisk/KSU
├── patches/               # patch verificabili rispetto a Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # compila il daemon per tutte le ABI
│   ├── build-bundles.sh   # compila sftp-server, scp, rsync per tutte le ABI
│   ├── preflight.sh       # controlli da superare prima di una release
│   └── repack-baseline.sh # impacchetta e firma il manifesto dell'aggiornatore
├── tools/
│   ├── webui-test.py      # test della WebUI nel browser
│   ├── rollback-test.sh   # test del ripristino delle impostazioni e del nuovo tentativo al boot
│   └── screenshots/       # generatore di schermate della WebUI
├── docs/                  # documentazione (questa cartella) + sottocartelle per lingua
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # controlli e generatori usati dalla CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # il tag fissato di Dropbear upstream
```

## A runtime (sul dispositivo, non nel repo)

```
/data/adb/vddropbear/
├── config              # la configurazione attiva che tu (o la WebUI) modifichi
├── config.good         # l'ultima configurazione che si è avviata
├── config.failed       # l'ultima che è stata rifiutata, messa da parte
├── bin/                # copie degli strumenti inclusi per questa ABI (controllate a ogni avvio)
├── state/daemon.log    # il log del daemon
├── vdlu/               # impostazioni e stato dell'aggiornatore
└── secret/             # segreti, SOLO quando START_IN_BFU=1 (device-encrypted)

/data/misc_ce/0/vddropbear/
└── secret/             # segreti per impostazione predefinita (credential-encrypted, solo AFU)
    ├── hostkey_<type>  # la host key
    ├── authorized_keys # chiavi pubbliche
    └── passwd          # hash delle password (PBKDF2)
```

La configurazione di runtime e i segreti vengono mantenuti di proposito quando disinstalli, così una
reinstallazione conserva le tue impostazioni e chiavi. Per cancellarli, rimuovi quelle directory a
mano. Il log del daemon e i file di lavoro dell'updater (download, copie di ripristino) vengono rimossi. Le impostazioni dell'updater restano. Anche le copie degli strumenti in `bin/` vengono rimosse.

<!-- doc-footer -->

---

> _Questa documentazione è stata generata con Claude (Anthropic) ed è gestita da VD171. Correzioni e miglioramenti sono benvenuti, vedi [CONTRIBUTING.md](CONTRIBUTING.md)._
