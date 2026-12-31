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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · Čeština · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Struktura souborů

## V repozitáři

```
VD-dropbear/
├── module/                # instalovatelný modul
│   ├── module.prop        # id, název, verze
│   ├── service.sh         # vstupní bod při startu (politika startu BFU/AFU)
│   ├── action.sh          # Action správce: spustí démona nebo ohlásí jeho stav
│   ├── customize.sh       # nastavení při instalaci
│   ├── uninstall.sh       # zastaví démona při odebrání
│   ├── sepolicy.rule      # pravidla SELinux (žádná nejsou potřeba, zdokumentováno)
│   ├── update.json        # informace o verzi pro kontrolu aktualizací ve správci
│   ├── common/
│   │   ├── vddropbear.sh  # základní knihovna (konfigurace, úložiště tajemství, démon, argv)
│   │   ├── vddb-webui.sh  # backend WebUI (příkazy, které stránka volá)
│   │   └── config.default # dodávaná výchozí konfigurace (zdokumentovaná)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # logika stránky
│   │   ├── styles.css     # styly stránky
│   │   ├── lang/          # texty rozhraní, jeden soubor na jazyk
│   │   ├── vdlu-i18n/     # texty panelu Aktualizace, jeden soubor na jazyk
│   │   └── assets/        # loga
│   ├── bin/<abi>/         # commitnuté SSH binárky (CI je znovu sestavuje jako důkaz reprodukovatelnosti)
│   ├── vdlu/              # engine aktualizátoru, jeho ověřovač a důvěryhodný klíč
│   ├── licenses/          # licence přibalených binárek
│   ├── .vd/               # kontrola integrity spouštěná při flashování zipu
│   └── META-INF/          # instalační stub pro Magisk/KSU
├── patches/               # auditovatelné záplaty oproti upstream Dropbearu + localoptions.h
├── scripts/
│   ├── build.sh           # sestavit démona pro všechny ABI
│   ├── build-bundles.sh   # sestavit sftp-server, scp, rsync pro všechny ABI
│   ├── preflight.sh       # kontroly, které musí projít před vydáním
│   └── repack-baseline.sh # zabalí a podepíše manifest aktualizátoru
├── tools/
│   ├── webui-test.py      # testy WebUI v prohlížeči
│   ├── rollback-test.sh   # testy obnovení předchozího nastavení a opakování spuštění při startu systému
│   └── screenshots/       # generátor snímků obrazovky WebUI
├── docs/                  # dokumentace (tato složka) + podsložky podle jazyka
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # kontroly a generátory používané v CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # připnutý upstream tag Dropbearu
```

## Za běhu (na zařízení, ne v repozitáři)

```
/data/adb/vddropbear/
├── config              # živá konfigurace, kterou upravujete vy (nebo WebUI)
├── config.good         # poslední konfigurace, která naběhla
├── config.failed       # poslední odmítnutá, odložená stranou
├── bin/                # kopie přibalených nástrojů pro tuto ABI (kontrolují se při každém startu)
├── state/daemon.log    # log démona
├── vdlu/               # nastavení a stav aktualizátoru
└── secret/             # tajemství, POUZE když START_IN_BFU=1 (šifrováno zařízením)

/data/misc_ce/0/vddropbear/
└── secret/             # výchozí umístění tajemství (šifrováno přihlašovacími údaji, pouze AFU)
    ├── hostkey_<type>  # hostitelský klíč
    ├── authorized_keys # veřejné klíče
    └── passwd          # hashe hesel (PBKDF2)
```

Běhová konfigurace a tajemství se při odinstalaci záměrně zachovávají, takže přeinstalace ponechá vaše
nastavení a klíče. Chcete-li je vymazat, odstraňte tyto adresáře ručně. Log démona a pracovní soubory aktualizátoru (stažené soubory, kopie pro obnovení) se odstraní. Vlastní nastavení aktualizátoru zůstává. Kopie nástrojů v `bin/` se odstraní také.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._
