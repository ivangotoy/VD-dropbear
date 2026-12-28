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
  <a href="https://github.com/VD171/VD-dropbear/wiki/fa-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fa-USER-GUIDE">راهنمای کاربر</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fa-CONFIGURATION">پیکربندی</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fa-ARCHITECTURE">معماری</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fa-AI-AGENTS">عامل‌های هوش مصنوعی</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · فارسی · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**یک سرور SSH مستقل و کاملاً قابل‌پیکربندی بر پایه‌ی [Dropbear](https://matt.ucc.asn.au/dropbear/)**
که به‌صورت ماژول KernelSU / APatch / Magisk بسته‌بندی شده است. خودش راه می‌افتد و به هیچ ماژول دیگری وابسته نیست.

> ⚠️ **ورود به‌صورت پیش‌فرض یک شل ROOT کامل می‌دهد.** با آن مانند کلیدهای دستگاه رفتار کن:
> کلیدهای عمومی را به رمز عبور ترجیح بده و پورت را از اینترنت عمومی دور نگه دار.

## اسکرین‌شات‌ها

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## چرا

راه توکار اندروید برای گرفتن یک شل روی گوشی خودت، ADB (اشکال‌زدایی USB) است، و روشن‌کردنش تهاجمی است
و خودت را لو می‌دهد. تنظیمات `adb_enabled` و `development_settings_enabled` برای همه قابل‌خواندن‌اند:
هر اپ، SDK یا کتابخانه‌ی ضدتقلب / RASP می‌تواند آن‌ها را بخواند، اتصال ثبت می‌شود، و هیچ راه پشتیبانی‌شده‌ای
برای پنهان‌کردن اینکه ADB روشن است، یا زمانی روشن بوده، وجود ندارد. این افشا حتی روی یک گوشی کارخانه‌ای
و بدون روت هم دنبالت می‌آید: برای گرفتن یک شل، باید آن را اعلام کنی.

VD Dropbear جایگزین خصوصی است. روی یک دستگاه روت‌شده یک سرور SSH واقعی به تو می‌دهد: شل روت، SFTP و
rsync روی شبکه، بدون نشانه‌ی `adb_enabled`، بدون پرچم اشکال‌زدایی USB، با بَنری از نسخه که چیزی لو
نمی‌دهد، و با اعتبارنامه‌هایی که خودت کنترلشان می‌کنی. دسترسی‌ات مال خودت می‌ماند، به‌جای یک پرچمِ
«دارم اشکال‌زدایی می‌شوم» که به‌صورت سراسری قابل‌خواندن است و هر چیزی روی دستگاه می‌تواند آن را بخواند.

## ویژگی‌ها

- **یک دیمِن، همیشه.** هنگام بوت و از دکمه‌ی **Action** مدیر راه می‌افتد، و هر زمان می‌توانی از WebUI
  آن را **راه‌اندازی / متوقف / راه‌اندازی مجدد** کنی؛ هرگز بیش از یک نمونه.
- **همه‌چیز قابل‌پیکربندی است** از WebUI (یا `/data/adb/vddropbear/config`):
  - پورت، و بایند به loopback / همه / IPv4 / IPv6 / نشانی‌های مشخص
  - **شروع پیش از نخستین قفل‌گشایی (BFU) یا فقط پس از آن (AFU)**، یک تک‌کلید
  - احراز هویت با کلید عمومی و/یا رمز عبور، بیشینه‌ی تلاش‌های احراز هویت
  - شل ورود، `HOME`، محیط افزوده
  - مهلت بی‌کاری، keepalive، پنجره‌ی دریافت
  - بازارسال پورت محلی / راه‌دور و gateway ports (همه به‌صورت پیش‌فرض **خاموش**)
  - نوع کلید میزبان (ed25519 / ecdsa)
- **بَنر نسخه‌ی پنهان.** پروتکل SSH به *یک* بَنر نیاز دارد، پس نمی‌توان آن را حذف کرد، اما VD Dropbear
  آن را با بَنری بی‌اطلاع جایگزین می‌کند تا اسکنرها نتوانند سرور یا نسخه‌ی دقیق را انگشت‌نگاری کنند و
  حمله‌های مخصوص آن نسخه را به سمتش نشانه بگیرند.
- **رازها به‌شکل سنجیده نگهداری می‌شوند** (نگاه کن به [مدل امنیتی](#مدل-امنیتی)).
- **اعتبارنامه‌ی خودت را بیاور.** کلیدهای مجازشمرده و حساب‌های دارای رمز عبور اضافه کن. با کلید فقط
  به‌عنوان **root** وارد می‌شوی؛ حساب دارای رمز عبور برای **root** یا یک حساب اندروید با سطح
  دسترسی پایین‌تر (`shell`، `system`) است. WebUI یک
  حداقل قدرت رمز عبور را الزامی می‌کند و هرگز رمز عبور را به‌صورت متن ساده ذخیره نمی‌کند.
- **انتقال و همگام‌سازی فایل توکار.** این بسته `sftp-server`، `scp` و `rsync` را همراه دارد، پس SFTP،
  sshfs، کلاینت‌های گرافیکی و پشتیبان‌گیری‌ها همگی روی همین اتصال کار می‌کنند.
- **‏SSH از طریق USB، بدون ADB.** اشتراک اینترنت USB را روشن کنید و دیمن را به نشانی USB بایند کنید: همان نشست از طریق کابل، برای انتقال‌های بزرگ سریع‌تر و پایدارتر از بی‌سیم.
- **هر دستگاه و شبیه‌ساز.** `arm64-v8a`، `armeabi-v7a`، `x86`، `x86_64`.
- **رابط وب بومی‌سازی‌شده و قابل‌شخصی‌سازی.** رابط به ۲۲ زبان صحبت می‌کند (با پشتیبانی از راست‌به‌چپ
  برای عربی و فارسی)، با پوسته‌های **سیستم / تیره / روشن** و مقیاس رابط قابل‌تنظیم. هر انتخاب روی دستگاه
  به خاطر سپرده می‌شود، همه در بخش **رابط** از زبانهٔ **تنظیمات**.

## عامل‌های هوش مصنوعی

یک نقطه‌ی اتصال SSH همیشگی، گوشی‌ات را به چیزی بدل می‌کند که **یک عامل هوش مصنوعی خودمختار می‌تواند
مستقیماً آن را به کار بگیرد**. هر عاملی که بتواند یک شل یا یک اتصال SSH را براند (Claude Code، aider،
یک اسکریپت با LLM در حلقه، اتوماسیون خودت) یک نشست روت واقعی روی دستگاه به دست می‌آورد، روی شبکه،
بدون بند USB و بدون هیچ‌کدام از پرچم‌های اشکال‌زدایی خودافشای ADB. عامل یک شل معمولی و شبیه لینوکس
می‌بیند و می‌تواند:

- فایل‌ها را بخواند و ویرایش کند، تنظیمات را تغییر دهد و ماژول‌ها، بسته‌ها و سرویس‌ها را مدیریت کند؛
- لاگ‌ها را دسته‌بندی کند، آرتیفکت‌ها را بیرون بکشد و در صورت نیاز تشخیص یا پزشکی‌قانونی اجرا کند؛
- فایل‌ها را در هر دو جهت از طریق `scp` / `sftp` / `rsync` جابه‌جا و همگام کند، برای پشتیبان‌گیری، مهاجرت یا آماده‌سازی؛
- یک ناوگان کامل از دستگاه‌های روت‌شده را از یک جا براند، هرکدام از راه کلید خودش قابل‌دسترس.

چون این پروژه طوری ساخته شده که **دوستدار هوش مصنوعی** باشد (یک فایل پیکربندی مستندشده، یک
[پیمان محیطِ](patches/README.md) صریح در زمان اجرا، مسیرهای قابل‌پیش‌بینی و وضعیت به‌صورت متن ساده)،
یک عامل می‌تواند بدون حدس‌وگمان بفهمد چگونه از آن استفاده کند.

> **به‌صورت پیش‌فرض روت است، پس با آن مثل روت رفتار کن.** ورود پیش‌فرض به‌صورت روت فرود می‌آید، و
> با کلید فقط به‌عنوان روت وارد می‌شوی. حساب با سطح دسترسی پایین‌تر (`shell`، `system`) به یک حساب دارای رمز عبور
> نیاز دارد؛ نگاه کن به هشدار پایین. وقتی دسترسی را به یک عامل می‌سپاری، به او اعتبارنامه‌ی خودش را بده (نه کلید شخصی‌ات)،
> اگر می‌خواهی دامنه‌اش را محدود کنی برایش یک حساب دارای رمز عبور برای `shell` بساز، بایندها
> را به شبکه‌هایی که به آن‌ها اعتماد داری محدود کن (loopback یا یک VPN به‌جای اینترنت باز)، بدون چنین حسابی احراز هویت
> با رمز عبور را خاموش نگه دار، و به یاد داشته باش که هر زمان می‌توانی یک کلید را باطل کنی یا دیمِن را
> از WebUI متوقف کنی.

## نصب

فایل zip ماژول را در مدیر KernelSU، APatch یا Magisk فلش کن (یا از خط فرمان با
`ksud module install` / `apd module install`)، **WebUI** ماژول را باز کن تا پورت را تنظیم کرده و
کلیدهایت را بیفزایی، سپس ری‌بوت کن (یا **Action** را فشار بده تا همین حالا راه بیفتد).

## مدل امنیتی

### رازها کجا زندگی می‌کنند: BFU در برابر AFU

`/data/adb` فضای ذخیره‌سازی **رمزگذاری‌شده در سطح دستگاه (DE)** است: *پیش از* آنکه کاربر گوشی را
قفل‌گشایی کند رمزگشایی می‌شود (پیش از نخستین قفل‌گشایی)، پس هر چیزی آنجا پیش از قفل‌گشایی قابل‌خواندن
است. `/data/misc_ce` **رمزگذاری‌شده با اعتبارنامه (CE)** است: اندروید آن را رمزگذاری‌شده نگه می‌دارد تا
کاربر قفل‌گشایی کند (پس از نخستین قفل‌گشایی).

- **حالت AFU (پیش‌فرض، `START_IN_BFU=0`):** دیمِن منتظر قفل‌گشایی می‌ماند و کلید میزبان، `authorized_keys`
  و هش‌های رمز عبور خود را از فضای CE می‌خواند. بیشینه‌ی حفاظت؛ SSH فقط پس از آنکه دستگاه از زمان بوت یک
  بار قفل‌گشایی شده باشد کار می‌کند.
- **حالت BFU (`START_IN_BFU=1`):** دیمِن پیش از قفل‌گشایی راه می‌افتد تا بتوانی زود با SSH وارد شوی
  (برای مثال، تا دستگاه را از راه دور قفل‌گشایی کنی). آن‌گاه رازهایش روی فضای DE زندگی می‌کنند و پیش از
  قفل‌گشایی قابل‌خواندن‌اند، یک بده‌بستانِ عمدی و مستند. فقط اگر به SSH پیش از قفل‌گشایی نیاز داری آن را
  فعال کن.

ما عمداً رمزگذاری خودمان را روی CE **نمی‌افزاییم**: پیش‌تر با اعتبارنامه‌ی کاربر رمزگذاری شده است، و
لایه‌کردن یک رمز دیگر به کلیدی نیاز دارد که باید جایی زندگی کند (روی DE افشا می‌شود؛ مشتق‌کردنش از
اعتبارنامه‌ی کاربر صرفاً دوباره CE را پیاده‌سازی می‌کند). آن تنها یک حس کاذب از امنیت می‌دهد، نه حفاظت
واقعی.

### رمزهای عبور

ورود با رمز عبور **به‌صورت پیش‌فرض خاموش** است، چون ورود به‌صورت پیش‌فرض روت است و کلیدها بسیار امن‌ترند. وقتی
رمز عبوری تعیین می‌کنی، WebUI یک حداقل قدرت را الزامی می‌کند و تنها یک هش را ذخیره می‌کند، هرگز متن ساده.

## ساخت

باینری سرور از **آپستریم [mkj/dropbear](https://github.com/mkj/dropbear)** با یک مجموعه‌پچ کوچک
و قابل‌ممیزی ساخته می‌شود (نگاه کن به [`patches/`](patches/)): یک رشته‌ی هویت خنثی/قابل‌پیکربندی،
مسیرهای پیکربندی‌محور برای `authorized_keys` و فایل رمز عبور، یک وصلهٔ خانهٔ نشست و شل ورود، پذیرش `/system/bin/sh` به‌عنوان شل ورود در اندروید، و نقل‌قول escape‌شده در `command="..."` در `authorized_keys` که دیگر فهرست گزینه‌ها را پایان نمی‌دهد. باینری‌ها به‌صورت محلی با `scripts/build.sh` بازسازی و همراه با sha256 خود در `module/bin/PROVENANCE.json` کامیت می‌شوند و CI پیش از ساختن zip آن‌ها را بررسی می‌کند. نگاه کن به
[`.github/workflows/`](.github/workflows/) و [`CONTRIBUTING.md`](CONTRIBUTING.md).

## به‌روزرسانی‌های افزایشی (VDLU)

VD Dropbear موتور **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** را همراه دارد (جاسازی‌شده در `vdlu/`): ماژول خودش را با دریافت تنها فایل‌های تغییریافته به‌روز می‌کند (بلاب‌های نشانی‌گذاری‌شده با محتوا + یک `manifest.json` امضاشده)، به‌جای دانلود دوبارهٔ کل `.zip`. نمایهٔ **Hardened**: امضای ed25519 اجباری است و تنزل نسخه مسدود می‌شود، و `.zip` کامل به‌عنوان جایگزین معتبر می‌ماند.

- **به‌طور پیش‌فرض روشن:** فید امضاشده را بررسی و آنچه را تغییر کرده نصب می‌کند، هم در بوت (در پس‌زمینه، بدون متوقف‌کردن آن) و هم هنگام باز کردن WebUI. هر دو کلید در زبانهٔ **به‌روزرسانی‌ها** هستند.
- **LIVE** (بدون راه‌اندازی مجدد): فایل‌ها در جای خود جایگزین می‌شوند. وقتی هیچ فیدی در دسترس نیست، یک no-op است.
- **وضعیت** در `/data/adb/<module>/vdlu/`، بیرون از ماژول، تا از یک ری‌فلش جان سالم به در ببرد.
- **WebUI:** یک پنل **به‌روزرسانی‌ها** با توست پیشرفت و لغو، یک سیاست شبکه و یک حالت بی‌صدا.

## مستندات

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/fa-Home)**: مستندات کامل، قابل مرور به‌صورت آنلاین.
- **[راهنمای کاربر](https://github.com/VD171/VD-dropbear/wiki/fa-USER-GUIDE)**: نصب، کلیدها، رمزهای عبور، اتصال، انتقال فایل، BFU/AFU.
- **[پیکربندی](https://github.com/VD171/VD-dropbear/wiki/fa-CONFIGURATION)**: هر تنظیم، همراه با مقادیر پیش‌فرض.
- **[معماری](https://github.com/VD171/VD-dropbear/wiki/fa-ARCHITECTURE)** و **[ساختار فایل](https://github.com/VD171/VD-dropbear/wiki/fa-FILE-STRUCTURE)**: نحوه‌ی کار ماژول و دیمِن، و اینکه هر چیزی کجا قرار دارد.
- **[عامل‌های هوش مصنوعی](https://github.com/VD171/VD-dropbear/wiki/fa-AI-AGENTS)**: استفاده از یک عامل خودمختار روی SSH، با امنیت.
- **[ساخت](https://github.com/VD171/VD-dropbear/wiki/fa-BUILDING)**: ساخت، و داستان crypt()/کامپایل متقابل در اندروید.
- **[مشارکت](CONTRIBUTING.md)** و **[امنیت](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** و **[آیین‌نامه رفتار](CODE_OF_CONDUCT.md)**.

هر صفحه‌ی ویکی نیز به هر زبان موجود در سوئیچر بالا ترجمه شده است؛ همان منابع زیر [`docs/`](docs/) قرار دارند.
<!-- /vd-docs -->

## همچنین ببینید

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: جعل سراسری اثرانگشت دستگاه، برای کل دستگاه با دامنهٔ هر اپ و یک WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: پشتیبان‌گیری و بازیابی کامل اپ و داده با root، که به‌طور کامل از یک WebUI اداره می‌شود.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: سرویس‌های Google شما (RCS، Wallet، گواهی‌های Play Integrity)، روی دستگاه‌تان با root خوانده می‌شوند.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: نصب‌کنندهٔ نصب جانبی روان با root برای APKهای تکی، دسته‌ای و تکه‌تکه، با کلید فعال‌سازی بررسی‌کنندهٔ Play Protect و جعل منبع نصب.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: دیباگر روش‌های دستگاه که هر مورد را از طریق هر روشی که می‌تواند آن را بخواند می‌خواند و آن‌ها را کنار هم مقایسه می‌کند.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: موتور به‌روزرسانی خودکار افزایشی و بدون فلش، تعبیه‌شده در ماژول‌های KernelSU، APatch و Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: خانه و فهرست اکوسیستم اندروید VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: مجموعه‌داده‌ای از اثرانگشت‌های `build.prop` دستگاه‌های Pixel (فورک از [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: از Telegram به‌عنوان یک انباره اشیا از طریق یک Go CLI کوچک استفاده کنید.

## تماس‌ها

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

## مجوز

کد خودِ VD Dropbear با **Apache-2.0** است، نگاه کن به [LICENSE](LICENSE). این ماژول همچنین باینری‌های
شخص ثالث را همراه دارد: [Dropbear](https://matt.ucc.asn.au/dropbear/) (سبک MIT)، `sftp-server` و
`scp` از OpenSSH (BSD)، و `rsync` (GPL-3.0)، هرکدام زیر مجوز خودش، نگاه کن به
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)، از جمله اینکه چگونه برای rsync با GPL همخوانی داریم.
کد Apache-2.0 ما از این بابت تأثیری نمی‌پذیرد (باینری GPL صرفاً تجمیع شده، نه پیوند).

## علامت‌های تجاری

VD Dropbear یک پروژه‌ی مستقل و غیررسمی است، بدون وابستگی یا تأیید از سوی هیچ شخص ثالثی. «Android» یک
علامت تجاری Google LLC است. «SSH» یک علامت تجاری ثبت‌شده‌ی SSH Communications Security است. VD Dropbear
به‌طور کامل روی دستگاه تو اجرا می‌شود.

## Tags

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **برای دریافت به‌روزرسانی‌ها به کانال بپیوندید:** @Priv8_VD https://t.me/Priv8_VD
