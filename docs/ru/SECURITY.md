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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · Русский · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Политика безопасности

## Единственное, что нужно понять

VD Dropbear запускает SSH-сервер, и **вход по умолчанию даёт root-шелл**. Таким образом, безопасность
вашего устройства равна безопасности конфигурации и учётных данных этого сервера. Пожалуйста:

- **Предпочитайте открытые ключи паролям.** Вход по паролю выключен по умолчанию.
- Если вам всё же нужен пароль, используйте надёжный. WebUI требует не менее 12 символов и хранит только хеш.
- **Не открывайте порт в публичный Интернет.** Привязывайтесь к адресу в доверенной LAN или VPN. Loopback
  доступен только с самого устройства, зато там любому приложению.
- Поймите **компромисс BFU**: включение запуска до разблокировки помещает ключ хоста и учётные данные
  в хранилище, зашифрованное на уровне устройства, читаемое до того, как устройство разблокировано.
  Оставьте это выключенным, если только вам не нужен SSH до разблокировки.
- Держите проброс выключенным, если он вам не нужен (по умолчанию он выключен).

## Что VD Dropbear делает, чтобы помочь

- Нейтральный баннер, который не называет ни сервер, ни его версию. По обмену ключами всё ещё можно понять,
  что это Dropbear, поэтому скрывается версия, а не само ПО.
- Учётные данные по умолчанию в хранилище, зашифрованном учётными данными (расшифровываются только после разблокировки).
- SSH-демон не делает собственных сетевых обращений, никакой телеметрии, никакой аналитики. Инкрементальный апдейтер (VDLU) **включён по умолчанию**: при загрузке и при открытии WebUI он скачивает свой подписанный фид с git.digtvbg.com и устанавливает то, что изменилось. Чтобы это прекратить, выключите оба переключателя на вкладке **Обновления**.

## Поддерживаемые версии

Исправления безопасности выходят в последнем релизе. Бинарник сервера следует за апстрим-Dropbear.
Релиз безопасности апстрима пересобирается и коммитится вручную, а затем поставляется в следующем релизе.

## Сообщение об уязвимости

Пожалуйста, сообщайте о проблемах безопасности в частном порядке, а не в публичной issue:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Укажите версию, описание и (в идеале) способ воспроизведения. Вы получите подтверждение, и мы
согласуем с вами исправление и сроки раскрытия. Об уязвимостях в самом Dropbear, пожалуйста, сообщайте
также в апстрим по адресу <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Эта документация создана с помощью Claude (Anthropic) и поддерживается VD171. Исправления и улучшения приветствуются, см. [CONTRIBUTING.md](CONTRIBUTING.md)._
