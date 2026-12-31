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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · Nederlands · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Bestandsstructuur

## In de repository

```
VD-dropbear/
├── module/                # de installeerbare module
│   ├── module.prop        # id, naam, versie
│   ├── service.sh         # boot-ingang (BFU/AFU-startbeleid)
│   ├── action.sh          # manager-Action: start de daemon of meldt de status
│   ├── customize.sh       # setup tijdens de installatie
│   ├── uninstall.sh       # stopt de daemon bij verwijdering
│   ├── sepolicy.rule      # SELinux-regels (geen nodig, gedocumenteerd)
│   ├── update.json        # versie-informatie voor de updatecontrole van de manager
│   ├── common/
│   │   ├── vddropbear.sh  # kernbibliotheek (config, geheimenopslag, daemon, argv)
│   │   ├── vddb-webui.sh  # WebUI-backend (de verbs die de pagina aanroept)
│   │   └── config.default # meegeleverde standaardconfiguratie (gedocumenteerd)
│   ├── webroot/
│   │   ├── index.html     # de WebUI
│   │   ├── scripts.js     # paginalogica
│   │   ├── styles.css     # paginastijlen
│   │   ├── lang/          # interfaceteksten, één bestand per taal
│   │   ├── vdlu-i18n/     # teksten van het paneel Updates, één bestand per taal
│   │   └── assets/        # logo's
│   ├── bin/<abi>/         # gecommitte SSH-binaries (de CI herbouwt ze om reproduceerbaarheid te bewijzen)
│   ├── vdlu/              # de updater-engine, zijn verifier en de vertrouwde sleutel
│   ├── licenses/          # licenties van de meegeleverde binaries
│   ├── .vd/               # integriteitscontrole bij het flashen van de zip
│   └── META-INF/          # Magisk/KSU-installerstub
├── patches/               # controleerbare patches ten opzichte van upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # bouwt de daemon voor alle ABI's
│   ├── build-bundles.sh   # bouwt sftp-server, scp, rsync voor alle ABI's
│   ├── preflight.sh       # controles die vóór een release moeten slagen
│   └── repack-baseline.sh # verpakt en ondertekent het updatermanifest
├── tools/
│   ├── webui-test.py      # browsertests van de WebUI
│   ├── rollback-test.sh   # tests van het terugzetten van de instellingen en van de nieuwe poging bij het opstarten
│   └── screenshots/       # screenshotgenerator voor de WebUI
├── docs/                  # documentatie (deze map) + submappen per taal
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # controles en generatoren die de CI gebruikt
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # de vastgezette upstream Dropbear-tag
```

## Tijdens runtime (op het toestel, niet in de repo)

```
/data/adb/vddropbear/
├── config              # de actieve configuratie die jij (of de WebUI) bewerkt
├── config.good         # de laatste configuratie die is gestart
├── config.failed       # de laatste die is geweigerd, apart gezet
├── bin/                # kopieën van de meegeleverde tools voor deze ABI (bij elke start gecontroleerd)
├── state/daemon.log    # het daemon-log
├── vdlu/               # instellingen en status van de updater
└── secret/             # geheimen, ALLEEN wanneer START_IN_BFU=1 (device-encrypted)

/data/misc_ce/0/vddropbear/
└── secret/             # geheimen standaard (credential-encrypted, alleen AFU)
    ├── hostkey_<type>  # de hostsleutel
    ├── authorized_keys # publieke sleutels
    └── passwd          # wachtwoordhashes (PBKDF2)
```

De runtimeconfiguratie en geheimen worden bij het verwijderen bewust behouden, zodat een herinstallatie je instellingen en sleutels behoudt. Om ze te wissen, verwijder die mappen met de hand. Het daemonlogboek en de werkbestanden van de updater (downloads, terugzetkopieën) worden verwijderd. De instellingen van de updater blijven staan. De kopieën van de tools in `bin/` worden ook verwijderd.

<!-- doc-footer -->

---

> _Deze documentatie is gegenereerd met Claude (Anthropic) en wordt onderhouden door VD171. Correcties en verbeteringen zijn welkom, zie [CONTRIBUTING.md](CONTRIBUTING.md)._
