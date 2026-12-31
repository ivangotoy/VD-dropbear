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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · Русский · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Структура файлов

## В репозитории

```
VD-dropbear/
├── module/                # устанавливаемый модуль
│   ├── module.prop        # id, имя, версия
│   ├── service.sh         # точка входа при загрузке (политика запуска BFU/AFU)
│   ├── action.sh          # Action менеджера: запуск демона или вывод его состояния
│   ├── customize.sh       # настройка во время установки
│   ├── uninstall.sh       # остановка демона при удалении
│   ├── sepolicy.rule      # правила SELinux (не нужны, задокументировано)
│   ├── update.json        # сведения о версии для проверки обновлений в менеджере
│   ├── common/
│   │   ├── vddropbear.sh  # основная библиотека (config, хранилище секретов, демон, argv)
│   │   ├── vddb-webui.sh  # бэкенд WebUI (команды, которые вызывает страница)
│   │   └── config.default # поставляемая конфигурация по умолчанию (документирована)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # логика страницы
│   │   ├── styles.css     # стили страницы
│   │   ├── lang/          # строки интерфейса, по файлу на язык
│   │   ├── vdlu-i18n/     # строки панели «Обновления», по файлу на язык
│   │   └── assets/        # логотипы
│   ├── bin/<abi>/         # закоммиченные бинарники SSH (CI пересобирает их, чтобы доказать воспроизводимость)
│   ├── vdlu/              # движок апдейтера, его верификатор и доверенный ключ
│   ├── licenses/          # лицензии входящих в комплект бинарников
│   ├── .vd/               # проверка целостности при прошивке zip
│   └── META-INF/          # заглушка установщика Magisk/KSU
├── patches/               # проверяемые патчи относительно upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # сборка демона для всех ABI
│   ├── build-bundles.sh   # сборка sftp-server, scp, rsync для всех ABI
│   ├── preflight.sh       # проверки, обязательные перед релизом
│   └── repack-baseline.sh # упаковка и подпись манифеста апдейтера
├── tools/
│   ├── webui-test.py      # браузерные тесты WebUI
│   ├── rollback-test.sh   # тесты отката настроек и повторного запуска при загрузке
│   └── screenshots/       # генератор снимков экрана WebUI
├── docs/                  # документация (эта папка) + подкаталоги по языкам
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # проверки и генераторы, используемые в CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # закреплённый тег upstream Dropbear
```

## Во время работы (на устройстве, не в репозитории)

```
/data/adb/vddropbear/
├── config              # действующая конфигурация, которую редактируете вы (или WebUI)
├── config.good         # последняя запустившаяся конфигурация
├── config.failed       # последняя отклонённая, отложена в сторону
├── bin/                # копии входящих в комплект инструментов для этого ABI (проверяются при каждом запуске)
├── state/daemon.log    # лог демона
├── vdlu/               # настройки и состояние апдейтера
└── secret/             # секреты, ТОЛЬКО когда START_IN_BFU=1 (шифрование на уровне устройства)

/data/misc_ce/0/vddropbear/
└── secret/             # секреты по умолчанию (шифрование учётными данными, только AFU)
    ├── hostkey_<type>  # ключ хоста
    ├── authorized_keys # открытые ключи
    └── passwd          # хеши паролей (PBKDF2)
```

Конфигурация времени выполнения и секреты намеренно сохраняются при удалении, поэтому переустановка
сохраняет ваши настройки и ключи. Чтобы стереть их, удалите эти каталоги вручную. Журнал демона и рабочие файлы апдейтера (загрузки, копии для отката) удаляются. Настройки самого апдейтера остаются. Копии инструментов в `bin/` тоже удаляются.

<!-- doc-footer -->

---

> _Эта документация создана с помощью Claude (Anthropic) и поддерживается VD171. Исправления и улучшения приветствуются, см. [CONTRIBUTING.md](CONTRIBUTING.md)._
