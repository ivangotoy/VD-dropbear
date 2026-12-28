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
  <a href="https://github.com/VD171/VD-dropbear/wiki/uk-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/uk-USER-GUIDE">Посібник користувача</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/uk-CONFIGURATION">Налаштування</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/uk-ARCHITECTURE">Архітектура</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/uk-AI-AGENTS">ШІ-агенти</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · Українська · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Автономний, повністю налаштовуваний SSH-сервер [Dropbear](https://matt.ucc.asn.au/dropbear/)**,
зібраний у вигляді модуля KernelSU / APatch / Magisk. Він запускається самостійно й не залежить від жодного іншого модуля.

> ⚠️ **Вхід за замовчуванням дає повноцінний ROOT-шелл.** Ставтеся до цього як до
> ключів від пристрою: віддавайте перевагу відкритим ключам перед паролями й не виставляйте порт у публічний Інтернет.

## Знімки екрана

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Навіщо

Штатним способом отримати шелл на власному телефоні в Android є ADB (налагодження через USB), і його
увімкнення нав'язливе та викриває вас. `adb_enabled` і `development_settings_enabled` є
налаштуваннями, доступними для читання всім: їх може прочитати будь-який застосунок, SDK чи бібліотека
захисту від шахрайства / RASP, з'єднання логується, і немає штатного способу приховати, що ADB
увімкнено або будь-коли було увімкнено. Це викриття переслідує вас навіть на стоковому телефоні без
root: щоб отримати шелл, вам доводиться оголошувати про це на весь світ.

VD Dropbear є приватною альтернативою. На пристрої з root він дає вам справжній SSH-сервер:
root-шелл, SFTP і rsync через мережу, без викривального `adb_enabled`, без прапорця налагодження
через USB, з банером версії, який нічого не розкриває, і з обліковими даними, якими керуєте ви. Ваш
доступ лишається вашим, а не перетворюється на доступний для читання будь-ким прапорець «мене
налагоджують», який може прочитати будь-що на пристрої.

## Можливості

- **Завжди один демон.** Він запускається під час завантаження та за кнопкою **Action** у
  менеджері, а з WebUI ви будь-якої миті можете його **запустити / зупинити / перезапустити**;
  ніколи не більше одного екземпляра.
- **Усе налаштовується** з WebUI (або в `/data/adb/vddropbear/config`):
  - порт і прив'язка до loopback / усіх / IPv4 / IPv6 / конкретних адрес
  - **запуск до першого розблокування (BFU) або лише після нього (AFU)**, одним перемикачем
  - автентифікація за відкритим ключем та/або паролем, максимум спроб автентифікації
  - shell для входу, `HOME`, додаткові змінні середовища
  - таймаут простою, keepalive, вікно прийому
  - локальне / віддалене переспрямування портів і gateway-порти (усе **вимкнено** за замовчуванням)
  - тип хост-ключа (ed25519 / ecdsa)
- **Прихований банер версії.** Протокол SSH вимагає *якогось* банера, тому прибрати його не можна,
  але VD Dropbear замінює його на неінформативний, щоб сканери не могли визначити точний сервер чи
  версію й націлити на нього атаки під конкретну версію.
- **Розумне зберігання секретів** (див. [Модель безпеки](#модель-безпеки)).
- **Власні облікові дані.** Додавайте авторизовані ключі та облікові записи з паролем. За ключем можна
  увійти лише як **root**; обліковий запис із паролем створюється для **root** або для
  Android-акаунта з меншими привілеями (`shell`, `system`). WebUI вимагає
  мінімальну надійність пароля й ніколи не зберігає пароль у відкритому вигляді.
- **Передавання та синхронізація файлів без налаштування.** У комплект входять `sftp-server`, `scp` і
  `rsync`, тож SFTP, sshfs, графічні клієнти та резервні копії працюють через те саме з'єднання.
- **SSH через USB, без ADB.** Увімкніть USB-модем і прив'яжіть демон до USB-адреси: та сама сесія через кабель, швидше та стабільніше за wifi для великих передач.
- **Будь-який пристрій та емулятор.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`.
- **Локалізований WebUI з темами.** Інтерфейс розмовляє 22 мовами (з підтримкою письма справа наліво
  для арабської та перської), з темами **Системна / Темна / Світла** та регульованим масштабом
  інтерфейсу. Кожен вибір запам'ятовується на пристрої, усе це в розділі **Інтерфейс** на вкладці **Налаштування**.

## ШІ-агенти

Постійна SSH-точка перетворює ваш телефон на те, чим **автономний ШІ-агент може керувати
безпосередньо**. Будь-який агент, що вміє працювати з шеллом чи SSH-з'єднанням (Claude Code, aider,
скрипт із LLM у циклі, ваша власна автоматизація) отримує справжню root-сесію на пристрої через
мережу, без USB-модема і без викривальних налагоджувальних прапорців ADB. Агент бачить
звичайний Linux-подібний шелл і може:

- читати й редагувати файли, змінювати налаштування та керувати модулями, пакетами й службами;
- розбирати логи, вивантажувати артефакти й на запит запускати діагностику чи форензику;
- переміщувати та синхронізувати файли в обидва боки через `scp` / `sftp` / `rsync`: для резервних копій, міграцій чи початкового налаштування;
- керувати цілим парком root-пристроїв з одного місця, де до кожного можна під'єднатися за власним ключем.

Оскільки проєкт від початку зроблено **дружнім до ШІ** (документований файл конфігурації, явний
[контракт щодо змінних середовища](patches/README.md) часу виконання, передбачувані шляхи та статус
у вигляді звичайного тексту), агент може сам розібратися, як ним користуватися, без здогадок.

> **За замовчуванням root, тож і ставтеся до нього як до root.** Вхід за замовчуванням дає права root,
> і за ключем можна увійти лише як root. Для входу з меншими привілеями (`shell`, `system`) потрібен
> обліковий запис із паролем, див. попередження нижче. Передаючи доступ агентові, заведіть йому власні облікові дані (не ваш особистий ключ),
> створіть йому обліковий запис із паролем для `shell`, якщо хочете обмежити його
> охоплення, обмежте прив'язки довіреними мережами (loopback або VPN, а не відкритий
> інтернет), без такого облікового запису тримайте автентифікацію за паролем вимкненою й пам'ятайте, що будь-якої миті можете
> відкликати ключ або зупинити демон із WebUI.

## Встановлення

Прошийте zip-модуль у менеджері KernelSU, APatch чи Magisk (або з командного рядка через
`ksud module install` / `apd module install`), відкрийте **WebUI** модуля, щоб задати порт і додати
свої ключі, потім перезавантажтеся (або натисніть **Action**, щоб запустити його одразу).

## Модель безпеки

### Де зберігаються секрети: BFU чи AFU

`/data/adb` є сховищем з **шифруванням на рівні пристрою (DE)**: воно розшифровується *до того*,
як користувач розблокує телефон (Before First Unlock), тож усе, що там лежить, доступне для читання
до розблокування. `/data/misc_ce` використовує **шифрування на рівні облікових даних (CE)**: Android
тримає його зашифрованим, доки користувач не розблокує пристрій (After First Unlock).

- **Режим AFU (за замовчуванням, `START_IN_BFU=0`):** демон чекає на розблокування й читає свій
  хост-ключ, `authorized_keys` і хеші паролів зі сховища CE. Максимальний захист, SSH працює лише
  після того, як пристрій хоча б раз було розблоковано з моменту завантаження.
- **Режим BFU (`START_IN_BFU=1`):** демон запускається до розблокування, щоб ви могли під'єднатися
  через SSH заздалегідь (наприклад, щоб розблокувати пристрій віддалено). Його секрети при цьому лежать
  у сховищі DE й доступні для читання до розблокування, свідомий і задокументований компроміс.
  Вмикайте цей режим лише тоді, коли вам потрібен SSH до розблокування.

Ми свідомо **не** додаємо власне шифрування поверх CE: воно вже зашифроване обліковими даними
користувача, а накладання ще одного шифру потребувало б ключа, який десь має зберігатися (у DE він
був би відкритий, а виведення його з облікових даних користувача є просто повторною реалізацією CE).
Це дало б хибне відчуття безпеки, а не справжній захист.

### Паролі

Вхід за паролем **вимкнено за замовчуванням**, бо вхід за замовчуванням дає root, а ключі значно
безпечніші. Якщо ви все ж задаєте пароль, WebUI вимагає мінімальну надійність і зберігає лише хеш,
а не відкритий текст.

## Збирання

Бінарник сервера збирається з **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** з
невеликим набором патчів, придатних до аудиту (див. [`patches/`](patches/)): нейтральний/налаштовуваний
рядок ідентифікації, задані в конфізі шляхи до `authorized_keys` і файлу паролів, патч
домашнього каталогу сесії та оболонки входу, `/system/bin/sh` як дозволена оболонка входу на Android, а також
екранована лапка в `command="..."` в `authorized_keys`, яка більше не завершує список опцій. Бінарники перезбираються локально через `scripts/build.sh` і
комітяться разом з їхніми sha256 у `module/bin/PROVENANCE.json`, які CI перевіряє перед складанням zip. Див. [`.github/workflows/`](.github/workflows/) і
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Інкрементні оновлення (VDLU)

VD Dropbear постачається з рушієм **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (вбудований у `vdlu/`): модуль оновлює себе сам, завантажуючи лише змінені файли (адресовані за вмістом блоби + підписаний `manifest.json`), замість повторного завантаження всього `.zip`. Профіль **Hardened**: підпис ed25519 обов'язковий і зниження версій заблоковані, повний `.zip` лишається дійсним як запасний варіант.

- **Увімкнено за замовчуванням:** рушій перевіряє підписаний канал і встановлює те, що змінилося, під час завантаження (у фоні, ніколи його не затримуючи) і під час відкриття WebUI. Обидва перемикачі розташовані на вкладці **Оновлення**.
- **LIVE** (без перезавантаження): файли замінюються на місці. No-op, якщо немає жодного доступного каналу.
- **Стан** у `/data/adb/<module>/vdlu/`, поза модулем, тож він переживає перепрошивку.
- **WebUI:** панель **Оновлення** з тостом прогресу та скасуванням, мережевою політикою й тихим режимом.

## Документація

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/uk-Home)**: уся документація, доступна для перегляду онлайн.
- **[Посібник користувача](https://github.com/VD171/VD-dropbear/wiki/uk-USER-GUIDE)**: встановлення, ключі, паролі, під'єднання, передавання файлів, BFU/AFU.
- **[Налаштування](https://github.com/VD171/VD-dropbear/wiki/uk-CONFIGURATION)**: кожне налаштування з типовими значеннями.
- **[Архітектура](https://github.com/VD171/VD-dropbear/wiki/uk-ARCHITECTURE)** та **[Структура файлів](https://github.com/VD171/VD-dropbear/wiki/uk-FILE-STRUCTURE)**: як працюють модуль і демон і де все міститься.
- **[ШІ-агенти](https://github.com/VD171/VD-dropbear/wiki/uk-AI-AGENTS)**: безпечне використання автономного агента через SSH.
- **[Збирання](https://github.com/VD171/VD-dropbear/wiki/uk-BUILDING)**: збирання та історія crypt()/крос-компіляції в Android.
- **[Як зробити внесок](CONTRIBUTING.md)** та **[Безпека](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** та **[Кодекс поведінки](CODE_OF_CONDUCT.md)**.

Кожну сторінку вікі також перекладено всіма мовами з перемикача вище, ті самі джерела лежать у [`docs/`](docs/).
<!-- /vd-docs -->

## Дивіться також

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: глобальна підміна відбитка пристрою, для всього пристрою з охопленням за застосунками і з WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: повне резервне копіювання та відновлення застосунків і даних з root-правами, повністю кероване з WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: ваші сервіси Google (RCS, Wallet, атестації Play Integrity), зчитуються на пристрої через root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: безпроблемний інсталятор з root-правами для окремих, пакетних і розділених APK в обхід магазину, з перемикачем перевірки Play Protect і підміною джерела встановлення.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: налагоджувач методів пристрою, який зчитує кожен елемент усіма методами, здатними його зчитати, і порівнює їх поряд.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: інкрементний рушій самооновлення без прошивки, вбудований у модулі KernelSU, APatch і Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: дім і каталог Android-екосистеми VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: набір даних відбитків `build.prop` пристроїв Pixel (форк [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: використовуйте Telegram як сховище об'єктів із крихітного Go CLI.

## Контакти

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

## Ліцензія

Власний код VD Dropbear поширюється під **Apache-2.0**, див. [LICENSE](LICENSE). Модуль також
містить сторонні бінарники: [Dropbear](https://matt.ucc.asn.au/dropbear/) (ліцензія у стилі MIT),
`sftp-server` і `scp` з OpenSSH (BSD) та `rsync` (GPL-3.0), кожен під власною ліцензією, див.
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), зокрема про те, як ми дотримуємося GPL для rsync.
На наш код під Apache-2.0 це не впливає (бінарник під GPL лише агреговано, а не злінковано).

## Торгові марки

VD Dropbear є незалежним неофіційним проєктом, не пов'язаним із жодними третіми сторонами й не
схваленим ними. «Android» є торговою маркою Google LLC. «SSH» є зареєстрованою торговою маркою
SSH Communications Security. VD Dropbear працює цілком на вашому пристрої.

## Tags

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Приєднуйтесь до каналу для оновлень:** @Priv8_VD https://t.me/Priv8_VD
