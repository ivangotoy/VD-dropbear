<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · فارسی · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# معماری

‏VD Dropbear یک ماژول KernelSU / APatch / Magisk است که دقیقاً یک دیمون SSH Dropbear را اجرا می‌کند و
کاملاً با پیکربندی هدایت می‌شود. هیچ چیزِ سرور SSH برای یک دستگاه خاص در کد ثابت نشده است؛ هر چیز خاصی یا
پیکربندی زمان اجرا است یا یک راز.

## اجزا

- ‏`module/common/vddropbear.sh`، کتابخانهٔ هسته‌ای: بارگذاری پیکربندی (با مقادیر پیش‌فرض داخلی و ایمن)،
  یافتن انبار راز، تضمین وجود یک کلید میزبان، ساختن بردار آرگومان‌های Dropbear و مدیریت یک نمونهٔ واحد از دیمون
  (start / stop / status / restart).
- `module/service.sh`: نقطهٔ ورود در بوت. سیاست شروع BFU/AFU را رعایت می‌کند؛ در حالت AFU منتظر می‌ماند تا
  فضای ذخیره‌سازی رمزنگاری‌شده با اعتبارنامه باز شود، بدون اینکه بوت را متوقف کند.
- `module/action.sh`، دکمهٔ **Action** مدیر: دیمون را راه‌اندازی می‌کند، یا اگر از پیش در حال اجراست وضعیتش را گزارش می‌دهد. هرگز stdin را نمی‌خواند و
  دیمون را به نشست خودش جدا می‌کند، بنابراین مدیر معلق نمی‌ماند.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: بک‌اند و صفحهٔ WebUI.
- `patches/`: وصله‌های کوچک و قابل‌ممیزی که در زمان ساخت روی Dropbear upstream اعمال می‌شوند.
- `scripts/build.sh`، `scripts/build-bundles.sh`: ساخت. `.github/workflows/release.yml`: یک گردش‌کار با اجرای دستی که باینری‌ها را بازسازی می‌کند، ثابت می‌کند که با باینری‌های کامیت‌شده یکسان‌اند، درخت را زیپ می‌کند و ریلیز را منتشر می‌کند. این انتشار upstream است؛ انتشارهای این fork از `.forgejo/module-ci.sh` و `.forgejo/module-ci.conf` می‌آیند و گردش‌کارهای GitHub اینجا اجرا نمی‌شوند.

## چرخهٔ عمر دیمون (نمونهٔ واحد)

‏`vddb_start` پیکربندی را بارگذاری می‌کند، وجود یک کلید میزبان را تضمین می‌کند، هر شنوندهٔ در حال اجرا را متوقف
می‌کند، یک دیمون واحد را به‌راه می‌اندازد و منتظر آماده‌شدنش می‌ماند. هر نشست باز یک fork از شنونده با همان نام
فرایند است، پس شنونده از روی فایل pid آن شناسایی می‌شود. راه‌اندازی مجدد فقط شنونده را جایگزین می‌کند و
نشست‌های باز باقی می‌مانند، در حالی که `vddb_stop_all` (یعنی **توقف** در WebUI، یا `ENABLED=0`) آن‌ها را هم می‌بندد.
پیکربندی‌ای که هرگز شروع نشده و شکست می‌خورد، دوباره با تنظیمات راه‌اندازیِ آخرین پیکربندیِ کارآمد (`config.good`) شروع می‌شود، چه در بوت، چه از Action و چه از WebUI. باینری با نام `vddropbear` عرضه می‌شود، بنابراین نام
فرایندش دقیقاً با `pgrep -x` مطابقت دارد (`mksh` اندروید `exec -a` ندارد). با `setsid` راه‌اندازی می‌شود تا
از گروه فرایند فراخوان جدا شود: همین است که Action مدیر را از مسدودشدن باز می‌دارد.

‏`setsid` هرگز cgroupها را پوشش نمی‌داد و همان شکاف یک پس‌رفت واقعی بود: دکمهٔ Action و WebUI درون
برنامهٔ مدیر اجرا می‌شوند، پس هر دیمونی که از هر کدام آغاز شود، freezer cgroup آن برنامه را به ارث
می‌برد (`/apps/uid_<uid>/pid_<pid>`). `CachedAppOptimizer` اندروید به‌محض کش‌کردن برنامه آن cgroup را
منجمد می‌کند و دیمون هم همراه آن منجمد می‌شود در حالی که هنوز سوکت شنوندهٔ خود را نگه داشته است.
اتصال‌های TCP همچنان کامل می‌شوند چون صف در هسته زندگی می‌کند، اما هیچ‌چیز `accept()` را صدا نمی‌زند،
پس کلاینت‌ها روی "Connection established ... Local version string" بدون هیچ خطایی در هیچ‌یک از دو سو
معلق می‌مانند و `/proc/<pid>/wchan` مقدار `do_freezer_trap` را به‌جای `do_select` نشان می‌دهد. اکنون
`vddb_escape_freezer` پیش از fork شل آغازگر را به cgroup ریشه (که freezer هرگز به آن دست نمی‌زند)
منتقل می‌کند، تا دیمون این خروج را به ارث ببرد. این کار در بوت بی‌اثر است (از پیش روی `/` است) و روی
سکوهای بدون freezer نیز، پس آغاز را به یک `setsid` خالی «ساده» نکنید.

شروعی که هنگام بوت شکست بخورد، یا یکی از آدرس‌های `LISTEN_ADDRESSES` را متصل‌نشده باقی بگذارد، در پس‌زمینه و با فاصله‌های رو به افزایش دوباره امتحان می‌شود، تا زمانی که همه آدرس‌ها متصل شوند یا کسی دیمون را متوقف کند. آدرس‌های IPv6 بررسی نمی‌شوند. شروع‌ها و توقف‌ها هرگز هم‌پوشانی ندارند: یک قفل واحد، تلاش دوبارهٔ بوت، دکمهٔ Action و WebUI را به صف می‌کند. لاگ دیمون وقتی از 1 MiB بگذرد به تازه‌ترین بخش آن کوتاه می‌شود.

## انبار راز (CE در برابر DE، BFU در برابر AFU)

تنظیمات راز نیستند و روی فضای ذخیره‌سازی رمزنگاری‌شده با دستگاه (`/data/adb/vddropbear`) قرار دارند که در
بوت خواندنی است. رازها (کلید میزبان، `authorized_keys`، هش‌های رمز عبور) به‌طور پیش‌فرض روی فضای
**رمزنگاری‌شده با اعتبارنامه** (`/data/misc_ce/0/vddropbear`) قرار دارند که فقط پس از احراز هویت کاربر باز
می‌شود. روشن‌کردن `START_IN_BFU` رازها را به فضای ذخیره‌سازی رمزنگاری‌شده با دستگاه منتقل می‌کند تا دیمون
بتواند پیش از نخستین قفل‌گشایی اجرا شود، به بهای اینکه آن رازها زودتر خواندنی می‌شوند. وقتی WebUI این تنظیم را
تغییر می‌دهد، رازها را به انبار جدید می‌برد و نسخهٔ قدیمی را حذف می‌کند.

## مجموعهٔ وصله‌ها

سرور SSH همان Dropbear upstream می‌ماند؛ تغییرات ما تنها چند وصلهٔ قابل‌بازبینی است (نگاه کنید به
[patches/README.md](../../patches/README.md)):

- یک بنر هویت خنثی و قابل‌پیکربندی در زمان اجرا؛
- `authorized_keys` که از مسیری تعیین‌شده با محیط خوانده می‌شود (تا کلیدها در انبار راز قرار گیرند)؛
- احراز هویت با رمز عبور در برابر یک فایل هش PBKDF2 به‌جای `crypt()`/shadow سیستم که اندروید فاقد آن است
  (نگاه کنید به [BUILDING.md](BUILDING.md))؛
- یک وصله برای پوشهٔ خانگی نشست و شل ورود تا `HOME_DIR` و `LOGIN_SHELL` اثرگذار شوند (bionic فاقد `/etc/passwd` است، پس بدون آن پوشهٔ خانگی و شل روت ثابت بودند)؛
- پذیرش `/system/bin/sh` به‌عنوان شل ورود در Android که `/etc/shells` ندارد؛
- نویسهٔ escape‌شدهٔ `\"` درون `command="..."` در `authorized_keys` دیگر فهرست گزینه‌ها را پایان نمی‌دهد؛
- پوشهٔ ابزارهای همراه که به‌صورت یک توصیف‌گر باز به نشستی داده می‌شود که root نیست و نمی‌تواند وارد `/data/adb` شود.

## WebUI

یک صفحهٔ ایستا در WebUI مدیر (KernelSU / APatch / WebUI-X). این صفحه `module/common/vddb-webui.sh` را از
طریق پل `ksu.exec` هدایت می‌کند: وضعیت، start/stop/restart، خواندن/نوشتن پیکربندی و مدیریت کلیدها و
حساب‌های رمز عبور. داده‌ها به‌صورت کدگذاری‌شده با base64 یا نقل‌قول‌شده برای شل از پل عبور می‌کنند، بنابراین شل هرگز آن‌ها را
تفسیر نمی‌کند؛ هش‌های رمز عبور در مرورگر با WebCrypto محاسبه می‌شوند، پس رمز عبور به‌صورت متن روشن هرگز صفحه
را ترک نمی‌کند.

<!-- doc-footer -->

---

> _این مستندات با Claude (Anthropic) تولید شده و توسط VD171 نگهداری می‌شود. اصلاحات و بهبودها خوش‌آمد است، به [CONTRIBUTING.md](CONTRIBUTING.md) مراجعه کنید._
