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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · Svenska · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Filstruktur

## I repot

```
VD-dropbear/
├── module/                # den installerbara modulen
│   ├── module.prop        # id, namn, version
│   ├── service.sh         # boot-ingång (BFU/AFU-startpolicy)
│   ├── action.sh          # hanterarens Action: startar daemonen eller rapporterar dess status
│   ├── customize.sh       # konfiguration vid installation
│   ├── uninstall.sh       # stoppar daemonen vid borttagning
│   ├── sepolicy.rule      # SELinux-regler (inga behövs, dokumenterat)
│   ├── update.json        # versionsinformation för hanterarens uppdateringskontroll
│   ├── common/
│   │   ├── vddropbear.sh  # kärnbibliotek (config, hemlighetslager, daemon, argv)
│   │   ├── vddb-webui.sh  # WebUI-backend (verben som sidan anropar)
│   │   └── config.default # medföljande standardkonfiguration (dokumenterad)
│   ├── webroot/
│   │   ├── index.html     # WebUI:et
│   │   ├── scripts.js     # sidans logik
│   │   ├── styles.css     # sidans stilar
│   │   ├── lang/          # gränssnittstexter, en fil per språk
│   │   ├── vdlu-i18n/     # texter för panelen Uppdateringar, en fil per språk
│   │   └── assets/        # logotyper
│   ├── bin/<abi>/         # incheckade SSH-binärer (CI bygger om för att bevisa reproducerbarhet)
│   ├── vdlu/              # uppdaterarens motor, dess verifierare och betrodda nyckel
│   ├── licenses/          # licenser för de medföljande binärerna
│   ├── .vd/               # integritetskontroll som körs när zip-filen flashas
│   └── META-INF/          # Magisk/KSU-installerar-stub
├── patches/               # granskningsbara patchar mot upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # bygg daemonen för alla ABI:er
│   ├── build-bundles.sh   # bygg sftp-server, scp, rsync för alla ABI:er
│   ├── preflight.sh       # kontroller som måste klaras före en release
│   └── repack-baseline.sh # paketerar och signerar uppdaterarens manifest
├── tools/
│   ├── webui-test.py      # webbläsartester av WebUI:et
│   ├── rollback-test.sh   # tester av återställningen av inställningarna och av det nya försöket vid uppstart
│   └── screenshots/       # skärmbildsgenerator för WebUI:et
├── docs/                  # dokumentation (den här mappen) + underkataloger per språk
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # kontroller och generatorer som CI använder
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # den fästa upstream-taggen för Dropbear
```

## Vid körning (på enheten, inte i repot)

```
/data/adb/vddropbear/
├── config              # den aktiva konfigurationen som du (eller WebUI:et) redigerar
├── config.good         # den senaste konfigurationen som startade
├── config.failed       # den senaste som nekades, lagd åt sidan
├── bin/                # kopior av de medföljande verktygen för den här ABI:n (kontrolleras vid varje start)
├── state/daemon.log    # daemon-loggen
├── vdlu/               # uppdaterarens inställningar och tillstånd
└── secret/             # hemligheter, ENDAST när START_IN_BFU=1 (device-encrypted)

/data/misc_ce/0/vddropbear/
└── secret/             # hemligheter som standard (credential-encrypted, endast AFU)
    ├── hostkey_<type>  # värdnyckeln
    ├── authorized_keys # publika nycklar
    └── passwd          # lösenordshashar (PBKDF2)
```

Körtidskonfigurationen och hemligheterna behålls avsiktligt när du avinstallerar, så att en
ominstallation behåller dina inställningar och nycklar. För att radera dem, ta bort de katalogerna för
hand. Daemonens logg och uppdaterarens arbetsfiler (nedladdningar, återställningskopior) tas bort. Uppdaterarens egna inställningar finns kvar. Kopiorna av verktygen i `bin/` tas också bort.

<!-- doc-footer -->

---

> _Denna dokumentation genererades med Claude (Anthropic) och underhålls av VD171. Rättelser och förbättringar välkomnas, se [CONTRIBUTING.md](CONTRIBUTING.md)._
