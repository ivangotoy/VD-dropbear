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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · Українська · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Структура файлів

## У репозиторії

```
VD-dropbear/
├── module/                # встановлюваний модуль
│   ├── module.prop        # id, назва, версія
│   ├── service.sh         # точка входу під час завантаження (політика запуску BFU/AFU)
│   ├── action.sh          # Action менеджера: запуск демона або виведення його стану
│   ├── customize.sh       # налаштування під час встановлення
│   ├── uninstall.sh       # зупинка демона під час видалення
│   ├── sepolicy.rule      # правила SELinux (не потрібні, задокументовано)
│   ├── update.json        # відомості про версію для перевірки оновлень у менеджері
│   ├── common/
│   │   ├── vddropbear.sh  # основна бібліотека (config, сховище секретів, демон, argv)
│   │   ├── vddb-webui.sh  # бекенд WebUI (команди, які викликає сторінка)
│   │   └── config.default # конфігурація за замовчуванням, що постачається (задокументована)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # логіка сторінки
│   │   ├── styles.css     # стилі сторінки
│   │   ├── lang/          # рядки інтерфейсу, по файлу на мову
│   │   ├── vdlu-i18n/     # рядки панелі «Оновлення», по файлу на мову
│   │   └── assets/        # логотипи
│   ├── bin/<abi>/         # закомічені бінарники SSH (CI перезбирає їх, щоб довести відтворюваність)
│   ├── vdlu/              # рушій оновлення, його верифікатор і довірений ключ
│   ├── licenses/          # ліцензії комплектних бінарників
│   ├── .vd/               # перевірка цілісності під час прошивки zip
│   └── META-INF/          # заглушка інсталятора Magisk/KSU
├── patches/               # перевірні патчі відносно upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # збирання демона для всіх ABI
│   ├── build-bundles.sh   # збирання sftp-server, scp, rsync для всіх ABI
│   ├── preflight.sh       # перевірки, обов'язкові перед релізом
│   └── repack-baseline.sh # пакування й підписання маніфесту оновлення
├── tools/
│   ├── webui-test.py      # браузерні тести WebUI
│   ├── rollback-test.sh   # тести відкату налаштувань і повторного запуску під час завантаження
│   └── screenshots/       # генератор знімків екрана WebUI
├── docs/                  # документація (ця папка) + підкаталоги за мовами
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # перевірки та генератори, які використовує CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # закріплений тег upstream Dropbear
```

## Під час виконання (на пристрої, не в репозиторії)

```
/data/adb/vddropbear/
├── config              # чинна конфігурація, яку редагуєте ви (або WebUI)
├── config.good         # остання конфігурація, що запустилася
├── config.failed       # остання відхилена, відкладена вбік
├── bin/                # копії комплектних інструментів для цього ABI (перевіряються під час кожного запуску)
├── state/daemon.log    # лог демона
├── vdlu/               # налаштування і стан засобу оновлення
└── secret/             # секрети, ЛИШЕ коли START_IN_BFU=1 (шифрування на рівні пристрою)

/data/misc_ce/0/vddropbear/
└── secret/             # секрети за замовчуванням (шифрування обліковими даними, лише AFU)
    ├── hostkey_<type>  # ключ хоста
    ├── authorized_keys # відкриті ключі
    └── passwd          # хеші паролів (PBKDF2)
```

Конфігурація середовища виконання та секрети навмисно зберігаються під час видалення, тож повторне
встановлення зберігає ваші налаштування й ключі. Щоб стерти їх, видаліть ці каталоги вручну. Журнал демона та робочі файли оновлювача (завантаження, копії для відкату) видаляються. Налаштування самого оновлювача залишаються. Копії інструментів у `bin/` теж видаляються.

<!-- doc-footer -->

---

> _Ця документація створена за допомогою Claude (Anthropic) і підтримується VD171. Виправлення та покращення вітаються, див. [CONTRIBUTING.md](CONTRIBUTING.md)._
