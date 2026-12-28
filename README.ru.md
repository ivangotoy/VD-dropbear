<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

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

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ru-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ru-USER-GUIDE">Руководство пользователя</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ru-CONFIGURATION">Конфигурация</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ru-ARCHITECTURE">Архитектура</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ru-AI-AGENTS">ИИ-агенты</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · Русский · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Автономный, полностью настраиваемый SSH-сервер [Dropbear](https://matt.ucc.asn.au/dropbear/)**,
собранный в виде модуля KernelSU / APatch / Magisk. Он запускается самостоятельно и не зависит ни от одного другого модуля.

> ⚠️ **Вход по умолчанию даёт полноценный ROOT-шелл.** Относитесь к этому как к
> ключам от устройства: предпочитайте открытые ключи паролям и не выставляйте порт в публичный Интернет.

## Снимки экрана

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Зачем

Штатным способом получить шелл на собственном телефоне в Android служит ADB (отладка по USB), и его
включение навязчиво и выдаёт вас. `adb_enabled` и `development_settings_enabled` являются настройками,
доступными для чтения всем: их может прочитать любое приложение, SDK или библиотека защиты от
мошенничества / RASP, соединение логируется, и нет штатного способа скрыть, что ADB включён или
когда-либо был включён. Эта засветка преследует вас даже на стоковом телефоне без root: чтобы
получить шелл, вам приходится объявлять об этом во всеуслышание.

VD Dropbear является приватной альтернативой. На устройстве с root он даёт вам настоящий SSH-сервер:
root-шелл, SFTP и rsync по сети, без выдающего вас `adb_enabled`, без флага отладки по USB, с
баннером версии, который ничего не раскрывает, и с учётными данными, которыми управляете вы. Ваш
доступ остаётся вашим, а не превращается в доступный для чтения кем угодно флаг «меня отлаживают»,
который может прочитать что угодно на устройстве.

## Возможности

- **Всегда один демон.** Он запускается при загрузке и по кнопке **Action** в менеджере, а из
  WebUI вы в любой момент можете его **запустить / остановить / перезапустить**, никогда не больше
  одного экземпляра.
- **Всё настраивается** из WebUI (или в `/data/adb/vddropbear/config`):
  - порт и привязка к loopback / всем / IPv4 / IPv6 / конкретным адресам
  - **запуск до первой разблокировки (BFU) или только после неё (AFU)**, одним переключателем
  - аутентификация по открытому ключу и/или паролю, максимум попыток аутентификации
  - shell для входа, `HOME`, дополнительные переменные окружения
  - таймаут простоя, keepalive, окно приёма
  - локальный / удалённый проброс портов и gateway-порты (всё **выключено** по умолчанию)
  - тип хост-ключа (ed25519 / ecdsa)
- **Скрытый баннер версии.** Протокол SSH требует *какой-то* баннер, поэтому убрать его нельзя, но
  VD Dropbear заменяет его на неинформативный, чтобы сканеры не могли определить точный сервер или
  версию и нацелить на него атаки под конкретную версию.
- **Разумное хранение секретов** (см. [Модель безопасности](#модель-безопасности)).
- **Свои учётные данные.** Добавляйте авторизованные ключи и учётные записи с паролем. По ключу можно
  войти только как **root**; учётная запись с паролем создаётся для **root** или для
  Android-аккаунта с меньшими привилегиями (`shell`, `system`). WebUI требует
  минимальную надёжность пароля и никогда не хранит пароль в открытом виде.
- **Передача и синхронизация файлов из коробки.** В комплект входят `sftp-server`, `scp` и `rsync`,
  поэтому SFTP, sshfs, графические клиенты и резервное копирование работают через одно и то же соединение.
- **SSH по USB, без ADB.** Включите USB-модем и привяжите демон к USB-адресу: та же сессия по кабелю, быстрее и стабильнее wifi при больших передачах.
- **Любое устройство и эмулятор.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`.
- **Локализованный WebUI с темами.** Интерфейс говорит на 22 языках (с поддержкой письма справа налево
  для арабского и персидского), с темами **Системная / Тёмная / Светлая** и регулируемым масштабом
  интерфейса. Каждый выбор запоминается на устройстве, всё это в разделе **Интерфейс** на вкладке **Настройки**.

## ИИ-агенты

Постоянная SSH-точка превращает ваш телефон в то, чем **автономный ИИ-агент может управлять
напрямую**. Любой агент, умеющий работать с шеллом или SSH-соединением (Claude Code, aider, скрипт
с LLM в цикле, ваша собственная автоматизация) получает настоящую root-сессию на устройстве по
сети, без привязки по USB и без выдающих вас отладочных флагов ADB. Агент видит обычный
Linux-подобный шелл и может:

- читать и редактировать файлы, менять настройки и управлять модулями, пакетами и службами;
- разбирать логи, выгружать артефакты и по запросу запускать диагностику или форензику;
- перемещать и синхронизировать файлы в обе стороны через `scp` / `sftp` / `rsync`: для резервных копий, миграций или первичной настройки;
- управлять целым парком root-устройств из одного места, где к каждому можно подключиться по своему ключу.

Поскольку проект изначально сделан **дружественным к ИИ** (документированный файл конфигурации,
явный [контракт по переменным окружения](patches/README.md) времени выполнения, предсказуемые пути
и статус в виде обычного текста), агент может сам разобраться, как им пользоваться, без догадок.

> **По умолчанию root, поэтому и относитесь к нему как к root.** Вход по умолчанию даёт права root, и
> по ключу можно войти только как root. Для входа с меньшими привилегиями (`shell`, `system`) нужна
> учётная запись с паролем, см. предупреждение ниже. Передавая доступ агенту, заведите ему собственные учётные данные (не ваш личный ключ),
> создайте ему учётную запись с паролем для `shell`, если хотите ограничить
> его охват, ограничьте привязки доверенными сетями (loopback или VPN, а не открытый
> интернет), без такой учётной записи держите аутентификацию по паролю выключенной и помните, что в любой момент можете
> отозвать ключ или остановить демон из WebUI.

## Установка

Прошейте zip-модуль в менеджере KernelSU, APatch или Magisk (или из командной строки через
`ksud module install` / `apd module install`), откройте **WebUI** модуля, чтобы задать порт и
добавить свои ключи, затем перезагрузитесь (или нажмите **Action**, чтобы запустить его сразу).

## Модель безопасности

### Где хранятся секреты: BFU или AFU

`/data/adb` является хранилищем с **шифрованием на уровне устройства (DE)**: оно расшифровывается
*до того*, как пользователь разблокирует телефон (Before First Unlock), поэтому всё, что там лежит,
доступно для чтения до разблокировки. `/data/misc_ce` использует **шифрование на уровне учётных
данных (CE)**: Android держит его зашифрованным, пока пользователь не разблокирует устройство
(After First Unlock).

- **Режим AFU (по умолчанию, `START_IN_BFU=0`):** демон ждёт разблокировки и читает свой хост-ключ,
  `authorized_keys` и хеши паролей из CE-хранилища. Максимальная защита, SSH работает только после
  того, как устройство хотя бы раз было разблокировано с момента загрузки.
- **Режим BFU (`START_IN_BFU=1`):** демон запускается до разблокировки, чтобы вы могли подключиться
  по SSH заранее (например, чтобы разблокировать устройство удалённо). Его секреты при этом лежат в
  DE-хранилище и доступны для чтения до разблокировки, осознанный и задокументированный компромисс.
  Включайте этот режим, только если вам нужен SSH до разблокировки.

Мы намеренно **не** добавляем собственное шифрование поверх CE: оно уже зашифровано учётными данными
пользователя, а добавление ещё одного шифра потребовало бы ключа, который где-то должен храниться
(в DE он был бы открыт, а вывод его из учётных данных пользователя является просто повторной реализацией
CE). Это дало бы ложное чувство безопасности, а не реальную защиту.

### Пароли

Вход по паролю **выключен по умолчанию**, потому что вход по умолчанию даёт root, а ключи намного
безопаснее. Если вы всё же задаёте пароль, WebUI требует минимальную надёжность и хранит только хеш,
а не открытый текст.

## Сборка

Бинарник сервера собирается из **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** с
небольшим, поддающимся аудиту набором патчей (см. [`patches/`](patches/)): нейтральная/настраиваемая
строка идентификации, задаваемые в конфиге пути к `authorized_keys` и файлу паролей,
патч домашнего каталога и шелла входа сессии, `/system/bin/sh` как допустимый шелл входа на Android, а также
экранированная кавычка в `command="..."` в `authorized_keys`, которая больше не завершает список опций. Бинарники пересобираются локально через `scripts/build.sh` и
коммитятся вместе с их sha256 в `module/bin/PROVENANCE.json`, которые CI проверяет перед сборкой zip. См. [`.github/workflows/`](.github/workflows/)
и [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Инкрементальные обновления (VDLU)

VD Dropbear поставляется с движком **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (встроен в `vdlu/`): модуль обновляет себя сам, загружая только изменившиеся файлы (адресуемые по содержимому блобы + подписанный `manifest.json`), вместо повторной загрузки всего `.zip`. Профиль **Hardened**: подпись ed25519 обязательна и понижения версии заблокированы, полный `.zip` остаётся действительным как запасной вариант.

- **Включено по умолчанию:** движок проверяет подписанный фид и устанавливает изменившееся при загрузке (в фоне, никогда её не задерживая) и при открытии WebUI. Оба переключателя находятся на вкладке **Обновления**.
- **LIVE** (без перезагрузки): файлы заменяются на месте. No-op, если нет ни одного доступного фида.
- **Состояние** в `/data/adb/<module>/vdlu/`, вне модуля, чтобы оно пережило перепрошивку.
- **WebUI:** панель **Обновления** с тостом прогресса и отменой, сетевой политикой и тихим режимом.

## Документация

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/ru-Home)**: полная документация для просмотра онлайн.
- **[Руководство пользователя](https://github.com/VD171/VD-dropbear/wiki/ru-USER-GUIDE)**: установка, ключи, пароли, подключение, передача файлов, BFU/AFU.
- **[Конфигурация](https://github.com/VD171/VD-dropbear/wiki/ru-CONFIGURATION)**: каждая настройка со значениями по умолчанию.
- **[Архитектура](https://github.com/VD171/VD-dropbear/wiki/ru-ARCHITECTURE)** и **[Структура файлов](https://github.com/VD171/VD-dropbear/wiki/ru-FILE-STRUCTURE)**: как работают модуль и демон и где что находится.
- **[ИИ-агенты](https://github.com/VD171/VD-dropbear/wiki/ru-AI-AGENTS)**: безопасное использование автономного агента по SSH.
- **[Сборка](https://github.com/VD171/VD-dropbear/wiki/ru-BUILDING)**: сборка и история crypt()/кросс-компиляции на Android.
- **[Участие в разработке](CONTRIBUTING.md)** и **[Безопасность](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** и **[Кодекс поведения](CODE_OF_CONDUCT.md)**.

Каждая страница вики также переведена на каждый язык из переключателя выше, те же исходники лежат в [`docs/`](docs/).
<!-- /vd-docs -->

## Смотрите также

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: глобальная подмена отпечатка устройства, для всего устройства с охватом по приложениям и с WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: полное резервное копирование и восстановление приложений и данных с root, полностью управляемое из WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: ваши сервисы Google (RCS, Wallet, аттестации Play Integrity), считываются на устройстве через root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: беспроблемный установщик с root для одиночных, пакетных и разделённых APK в обход магазина, с переключателем проверки Play Protect и подменой источника установки.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: отладчик методов устройства, который читает каждый элемент всеми методами, способными его прочитать, и сравнивает их рядом.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: инкрементальный движок самообновления без прошивки, встроенный в модули KernelSU, APatch и Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: дом и каталог Android-экосистемы VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: набор данных отпечатков `build.prop` устройств Pixel (форк [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: используйте Telegram как объектное хранилище из крошечного Go CLI.

## Контакты

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## Лицензия

Собственный код VD Dropbear распространяется под **Apache-2.0**, см. [LICENSE](LICENSE). Модуль также
включает сторонние бинарники: [Dropbear](https://matt.ucc.asn.au/dropbear/) (лицензия в стиле MIT),
`sftp-server` и `scp` из OpenSSH (BSD) и `rsync` (GPL-3.0), каждый под своей лицензией, см.
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), в том числе о том, как мы соблюдаем GPL для rsync.
На наш код под Apache-2.0 это не влияет (бинарник под GPL лишь агрегирован, а не слинкован).

## Товарные знаки

VD Dropbear является независимым неофициальным проектом, не связанным с какими-либо третьими сторонами и не
одобренным ими. «Android» является товарным знаком Google LLC. «SSH» является зарегистрированным товарным знаком
SSH Communications Security. VD Dropbear работает целиком на вашем устройстве.

## Tags

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Подпишитесь на канал для обновлений:** @Priv8_VD https://t.me/Priv8_VD
