<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Security policy.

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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · Українська · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Політика безпеки

## Головне, що треба зрозуміти

VD Dropbear запускає SSH-сервер, і **вхід за замовчуванням дає root-оболонку**. Тому безпека вашого
пристрою дорівнює безпеці конфігурації та облікових даних цього сервера. Будь ласка:

- **Віддавайте перевагу відкритим ключам, а не паролям.** Вхід за паролем вимкнено за замовчуванням.
- Якщо вам доводиться використовувати пароль, використовуйте надійний. WebUI вимагає щонайменше 12 символів
  і зберігає лише хеш.
- **Не відкривайте порт у публічний Інтернет.** Прив'язуйтеся до адреси в довіреній LAN чи VPN. Loopback
  доступний лише із самого пристрою, зате там будь-якому застосунку.
- Усвідомте **компроміс BFU**: увімкнення запуску до розблокування розміщує ключ хоста та облікові дані
  в сховищі, зашифрованому на рівні пристрою й доступному до розблокування пристрою. Лишайте його вимкненим, якщо вам
  не потрібен SSH до розблокування.
- Тримайте переадресацію вимкненою, доки вона вам не потрібна (за замовчуванням вона вимкнена).

## Чим допомагає VD Dropbear

- Нейтральний банер, що не називає ні сервера, ні його версії. З обміну ключами все ще можна зрозуміти,
  що це Dropbear, тож приховується версія, а не саме ПЗ.
- Облікові дані в сховищі, зашифрованому на рівні облікових даних, за замовчуванням (розшифровуються лише після
  розблокування).
- Демон SSH не робить жодних власних мережевих викликів, жодної телеметрії, жодної аналітики.
  Інкрементний засіб оновлення (VDLU) **увімкнено за замовчуванням**: під час завантаження й під час відкриття
  WebUI він завантажує свій підписаний канал із git.digtvbg.com і встановлює те, що змінилося. Щоб припинити це,
  вимкніть обидва перемикачі на вкладці **Оновлення**.

## Підтримувані версії

Виправлення безпеки потрапляють у найновіший реліз. Бінарний файл сервера слідкує за upstream-версією
Dropbear, upstream-випуск з виправленнями безпеки перезбирається й комітиться вручну, а потім
постачається в наступному релізі.

## Повідомлення про вразливість

Будь ласка, повідомляйте про проблеми безпеки приватно, а не в публічній issue:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Вкажіть версію, опис і (бажано) відтворення. Ви отримаєте підтвердження, і ми узгодимо з вами
виправлення та графік розкриття. Про вразливості в самому Dropbear також повідомляйте upstream за
адресою <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Ця документація створена за допомогою Claude (Anthropic) і підтримується VD171. Виправлення та покращення вітаються, див. [CONTRIBUTING.md](CONTRIBUTING.md)._
