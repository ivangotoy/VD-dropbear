<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Contributing guide.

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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · Русский · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Участие в VD Dropbear

Спасибо за интерес. Это небольшой, чувствительный к безопасности проект (он раздаёт root), поэтому
изменения проверяются с учётом этого.

## Структура репозитория

```
module/     устанавливаемый модуль KernelSU / APatch / Magisk (скрипты, WebUI, конфигурация, установщик)
patches/    набор патчей поверх upstream Dropbear (единственные изменения SSH-сервера)
build/      куда скрипты распаковывают исходники upstream для сборки (не коммитится)
scripts/    вспомогательные скрипты сборки и сопровождения
tools/      тесты и инструменты разработчика
.github/    CI workflow и шаблоны issue/PR
docs/       документация (зеркалируется в wiki)
```

## Сборка

Бинарник собирается из **апстрима [mkj/dropbear](https://github.com/mkj/dropbear)** плюс патчи в
`patches/`, он закоммичен в `module/bin/` и в CI только сверяется с `module/bin/PROVENANCE.json`. Для локальной сборки вам нужен Android NDK:

```sh
scripts/build.sh            # скачивает отслеживаемый upstream, применяет патчи, собирает все четыре ABI
```

Набор патчей намеренно минимален и поддаётся аудиту: нейтральная/настраиваемая строка идентификации,
задаваемые конфигурацией пути к `authorized_keys` и файлу паролей, патч домашнего каталога и
шелла входа сессии, `/system/bin/sh` как допустимый шелл входа, а также экранированная кавычка в списке
опций `authorized_keys`. Пожалуйста, делайте новые патчи небольшими, документированными и обоснованными в PR.

## Pull request'ы

- Одно логическое изменение на PR, опишите мотивацию и влияние на безопасность.
- Придерживайтесь существующего стиля шелла (POSIX `sh` / Android `mksh`, без башизмов).
- В каждом файле есть баннер проекта со строкой SPDX. Сохраняйте его и копируйте в новые файлы.
- Если вы меняете WebUI или логику запуска, запустите `python3 tools/webui-test.py` и `sh tools/rollback-test.sh` и добавьте случай для того, что исправили.
- Обновляйте [`CHANGELOG.md`](../../CHANGELOG.md) в разделе `[Unreleased]` при любом реальном, видимом пользователю изменении.
- Отправляя PR, вы соглашаетесь лицензировать свой вклад под лицензией проекта [Apache-2.0](../../LICENSE).

## Переводы

README и документация поддерживаются на многих языках (`README.<lang>.md`). Английский является источником
истины, переводы следуют за ним. Если вы улучшаете перевод или добавляете язык, сохраняйте структуру и
якоря разделов идентичными английской версии.

## Сообщения об ошибках и проблемах безопасности

Используйте шаблоны issue для ошибок и запросов функций. Для всего, что может скомпрометировать
устройство, следуйте [`SECURITY.md`](SECURITY.md) и сообщайте об этом в частном порядке, а не открывая
публичную issue.

<!-- doc-footer -->

---

> _Эта документация создана с помощью Claude (Anthropic) и поддерживается VD171. Исправления и улучшения приветствуются, см. [CONTRIBUTING.md](CONTRIBUTING.md)._
