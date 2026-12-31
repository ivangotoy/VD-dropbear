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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · Polski · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Struktura plików

## W repozytorium

```
VD-dropbear/
├── module/                # moduł instalowalny
│   ├── module.prop        # id, nazwa, wersja
│   ├── service.sh         # punkt wejścia przy rozruchu (polityka startu BFU/AFU)
│   ├── action.sh          # Action menedżera: uruchamia demona albo podaje jego stan
│   ├── customize.sh       # konfiguracja w czasie instalacji
│   ├── uninstall.sh       # zatrzymuje demona przy usuwaniu
│   ├── sepolicy.rule      # reguły SELinux (żadne nie są potrzebne, udokumentowane)
│   ├── update.json        # informacje o wersji do sprawdzania aktualizacji przez menedżera
│   ├── common/
│   │   ├── vddropbear.sh  # biblioteka główna (config, magazyn sekretów, demon, argv)
│   │   ├── vddb-webui.sh  # backend WebUI (polecenia, które wywołuje strona)
│   │   └── config.default # dostarczona konfiguracja domyślna (udokumentowana)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # logika strony
│   │   ├── styles.css     # style strony
│   │   ├── lang/          # teksty interfejsu, jeden plik na język
│   │   ├── vdlu-i18n/     # teksty panelu Aktualizacje, jeden plik na język
│   │   └── assets/        # logo
│   ├── bin/<abi>/         # commitowane binarki SSH (CI przebudowuje je, aby udowodnić odtwarzalność)
│   ├── vdlu/              # silnik aktualizacji, jego weryfikator i zaufany klucz
│   ├── licenses/          # licencje dołączonych binarek
│   ├── .vd/               # kontrola integralności uruchamiana przy wgrywaniu zipa
│   └── META-INF/          # stub instalatora Magisk/KSU
├── patches/               # audytowalne łatki względem upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # buduje demona dla wszystkich ABI
│   ├── build-bundles.sh   # buduje sftp-server, scp, rsync dla wszystkich ABI
│   ├── preflight.sh       # kontrole do przejścia przed wydaniem
│   └── repack-baseline.sh # pakuje i podpisuje manifest aktualizacji
├── tools/
│   ├── webui-test.py      # testy WebUI w przeglądarce
│   ├── rollback-test.sh   # testy przywracania ustawień i ponawiania startu przy rozruchu
│   └── screenshots/       # generator zrzutów ekranu WebUI
├── docs/                  # dokumentacja (ten folder) + podkatalogi na język
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # kontrole i generatory używane przez CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # przypięty tag upstream Dropbear
```

## W czasie działania (na urządzeniu, nie w repozytorium)

```
/data/adb/vddropbear/
├── config              # aktywna konfiguracja, którą edytujesz ty (lub WebUI)
├── config.good         # ostatnia konfiguracja, która wystartowała
├── config.failed       # ostatnia odrzucona, odłożona na bok
├── bin/                # kopie dołączonych narzędzi dla tego ABI (sprawdzane przy każdym starcie)
├── state/daemon.log    # log demona
├── vdlu/               # ustawienia i stan mechanizmu aktualizacji
└── secret/             # sekrety, TYLKO gdy START_IN_BFU=1 (szyfrowane na poziomie urządzenia)

/data/misc_ce/0/vddropbear/
└── secret/             # sekrety domyślnie (szyfrowane poświadczeniami, tylko AFU)
    ├── hostkey_<type>  # klucz hosta
    ├── authorized_keys # klucze publiczne
    └── passwd          # hashe haseł (PBKDF2)
```

Konfiguracja uruchomieniowa i sekrety są celowo zachowywane przy odinstalowaniu, więc ponowna
instalacja zachowuje Twoje ustawienia i klucze. Aby je usunąć, skasuj te katalogi ręcznie. Log demona i pliki robocze aktualizatora (pobrane pliki, kopie do przywrócenia) są usuwane. Ustawienia samego aktualizatora zostają. Kopie narzędzi w `bin/` też są usuwane.

<!-- doc-footer -->

---

> _Ta dokumentacja została wygenerowana za pomocą Claude (Anthropic) i jest utrzymywana przez VD171. Poprawki i ulepszenia są mile widziane, zobacz [CONTRIBUTING.md](CONTRIBUTING.md)._
