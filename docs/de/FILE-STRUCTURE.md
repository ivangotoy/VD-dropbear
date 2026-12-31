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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · Deutsch · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Dateistruktur

## Im Repository

```
VD-dropbear/
├── module/                # das installierbare Modul
│   ├── module.prop        # id, Name, Version
│   ├── service.sh         # Einstiegspunkt beim Booten (BFU/AFU-Startrichtlinie)
│   ├── action.sh          # Manager-Action: startet den Daemon oder meldet seinen Status
│   ├── customize.sh       # Einrichtung zur Installationszeit
│   ├── uninstall.sh       # stoppt den Daemon beim Entfernen
│   ├── sepolicy.rule      # SELinux-Regeln (keine nötig, dokumentiert)
│   ├── update.json        # Versionsinformationen für die Update-Prüfung des Managers
│   ├── common/
│   │   ├── vddropbear.sh  # Kernbibliothek (Konfiguration, Geheimnisspeicher, Daemon, argv)
│   │   ├── vddb-webui.sh  # WebUI-Backend (die Verben, die die Seite aufruft)
│   │   └── config.default # mitgelieferte Standardkonfiguration (dokumentiert)
│   ├── webroot/
│   │   ├── index.html     # die WebUI
│   │   ├── scripts.js     # Seitenlogik
│   │   ├── styles.css     # Seitenstile
│   │   ├── lang/          # Oberflächentexte, eine Datei pro Sprache
│   │   ├── vdlu-i18n/     # Texte des Panels Aktualisierungen, eine Datei pro Sprache
│   │   └── assets/        # Logos
│   ├── bin/<abi>/         # committete SSH-Binärdateien (die CI baut sie neu, um die Reproduzierbarkeit zu beweisen)
│   ├── vdlu/              # die Updater-Engine, ihr Verifizierer und der vertrauenswürdige Schlüssel
│   ├── licenses/          # Lizenzen der mitgelieferten Binärdateien
│   ├── .vd/               # Integritätsprüfung beim Flashen des Zips
│   └── META-INF/          # Magisk/KSU-Installer-Stub
├── patches/               # nachprüfbare Patches gegenüber dem Upstream-Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # den Daemon für alle ABIs bauen
│   ├── build-bundles.sh   # sftp-server, scp, rsync für alle ABIs bauen
│   ├── preflight.sh       # Prüfungen, die vor einem Release bestehen müssen
│   └── repack-baseline.sh # packt und signiert das Updater-Manifest
├── tools/
│   ├── webui-test.py      # Browser-Tests der WebUI
│   ├── rollback-test.sh   # Tests der Wiederherstellung der Einstellungen und des erneuten Versuchs beim Booten
│   └── screenshots/       # Screenshot-Generator für die WebUI
├── docs/                  # Dokumentation (dieser Ordner) + Unterverzeichnisse pro Sprache
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # von der CI genutzte Prüfungen und Generatoren
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # das fixierte Upstream-Tag von Dropbear
```

## Zur Laufzeit (auf dem Gerät, nicht im Repo)

```
/data/adb/vddropbear/
├── config              # die Live-Konfiguration, die du (oder die WebUI) bearbeitest
├── config.good         # die letzte Konfiguration, die gestartet ist
├── config.failed       # die letzte, die abgelehnt wurde, beiseitegelegt
├── bin/                # Kopien der mitgelieferten Tools für diese ABI (bei jedem Start geprüft)
├── state/daemon.log    # das Daemon-Protokoll
├── vdlu/               # Einstellungen und Status des Updaters
└── secret/             # Geheimnisse, NUR wenn START_IN_BFU=1 (geräteverschlüsselt)

/data/misc_ce/0/vddropbear/
└── secret/             # Geheimnisse standardmäßig (mit Zugangsdaten verschlüsselt, nur AFU)
    ├── hostkey_<type>  # der Host-Schlüssel
    ├── authorized_keys # öffentliche Schlüssel
    └── passwd          # Passwort-Hashes (PBKDF2)
```

Die Laufzeitkonfiguration und die Geheimnisse bleiben bei der Deinstallation absichtlich erhalten,
sodass eine Neuinstallation deine Einstellungen und Schlüssel behält. Um sie zu löschen, entferne
diese Verzeichnisse von Hand. Das Daemon-Log und die Arbeitsdateien des Updaters (Downloads, Rollback-Kopien) werden entfernt. Die Einstellungen des Updaters bleiben erhalten. Die Kopien der Tools in `bin/` werden ebenfalls entfernt.

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._
