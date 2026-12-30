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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · Українська · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Внесок у VD Dropbear

Дякуємо за інтерес. Це невеликий проєкт, чутливий до безпеки (він надає root), тож зміни переглядаються
з огляду на це.

## Структура репозиторію

```
module/     встановлюваний модуль KernelSU / APatch / Magisk (скрипти, WebUI, конфігурація, інсталятор)
patches/    набір патчів поверх upstream Dropbear (єдині зміни SSH-сервера)
build/      куди скрипти розпаковують вихідний код upstream для збирання (не комітиться)
scripts/    допоміжні скрипти збирання та супроводу
tools/      тести й інструменти розробника
.github/    CI workflow і шаблони issue/PR
docs/       документація (дзеркалюється у wiki)
```

## Збирання

Бінарний файл збирається з **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** плюс патчі
з `patches/`, закомічується в `module/bin/` і в CI лише звіряється з `module/bin/PROVENANCE.json`. Для
локального збирання вам потрібен Android NDK:

```sh
scripts/build.sh            # завантажує відстежуваний upstream, застосовує патчі, збирає всі чотири ABI
```

Набір патчів навмисно мінімальний і придатний для аудиту: нейтральний/налаштовуваний рядок
ідентичності, шляхи, керовані конфігурацією, для `authorized_keys` і файлу паролів, патч
домашнього каталогу сесії та оболонки входу, `/system/bin/sh` як дозволена оболонка входу, а також
екранована лапка у списку опцій `authorized_keys`. Будь ласка, тримайте нові патчі невеликими,
задокументованими й обґрунтованими в PR.

## Pull requests

- Одна логічна зміна на PR, опишіть мотивацію та вплив на безпеку.
- Дотримуйтеся наявного стилю оболонки (POSIX `sh` / Android `mksh`, без башизмів).
- Кожен файл містить банер проєкту з рядком SPDX. Зберігайте його й копіюйте в нові файли.
- Якщо ви змінюєте WebUI або логіку запуску, запустіть `python3 tools/webui-test.py` і `sh tools/rollback-test.sh` та додайте випадок для того, що виправили.
- Оновлюйте [`CHANGELOG.md`](../../CHANGELOG.md) у розділі `[Unreleased]` для будь-якої реальної
  зміни, видимої користувачу.
- Надсилаючи PR, ви погоджуєтеся ліцензувати свій внесок за ліцензією проєкту
  [Apache-2.0](../../LICENSE).

## Переклади

README та документація підтримуються багатьма мовами (`README.<lang>.md`). Англійська є джерелом істини, переклади слідують за нею. Якщо ви покращуєте переклад або додаєте мову, зберігайте структуру та якорі
розділів ідентичними англійській версії.

## Повідомлення про помилки та проблеми безпеки

Використовуйте шаблони issue для помилок і запитів на функції. Для всього, що може скомпрометувати
пристрій, дотримуйтеся [`SECURITY.md`](SECURITY.md) і повідомляйте приватно замість відкриття публічної
issue.

<!-- doc-footer -->

---

> _Ця документація створена за допомогою Claude (Anthropic) і підтримується VD171. Виправлення та покращення вітаються, див. [CONTRIBUTING.md](CONTRIBUTING.md)._
