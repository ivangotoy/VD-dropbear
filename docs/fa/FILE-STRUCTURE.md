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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · فارسی · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# ساختار فایل‌ها

## در مخزن

```
VD-dropbear/
├── module/                # ماژول قابل نصب
│   ├── module.prop        # id، نام، نسخه
│   ├── service.sh         # ورودی بوت (سیاست آغاز BFU/AFU)
│   ├── action.sh          # دکمهٔ Action مدیر: دیمون را راه‌اندازی می‌کند یا وضعیتش را گزارش می‌دهد
│   ├── customize.sh       # راه‌اندازی در زمان نصب
│   ├── uninstall.sh       # دیمون را هنگام حذف متوقف می‌کند
│   ├── sepolicy.rule      # قواعد SELinux (نیازی به هیچ‌کدام نیست، مستندشده)
│   ├── update.json        # اطلاعات نسخه برای بررسی به‌روزرسانی در مدیر
│   ├── common/
│   │   ├── vddropbear.sh  # کتابخانهٔ هسته (پیکربندی، انبار راز، دیمون، argv)
│   │   ├── vddb-webui.sh  # بک‌اند WebUI (فرمان‌هایی که صفحه اجرا می‌کند)
│   │   └── config.default # پیکربندی پیش‌فرض عرضه‌شده (مستندشده)
│   ├── webroot/
│   │   ├── index.html     # همان WebUI
│   │   ├── scripts.js     # منطق صفحه
│   │   ├── styles.css     # سبک‌های صفحه
│   │   ├── lang/          # متن‌های رابط، یک فایل برای هر زبان
│   │   ├── vdlu-i18n/     # متن‌های پنل به‌روزرسانی‌ها، یک فایل برای هر زبان
│   │   └── assets/        # لوگوها
│   ├── bin/<abi>/         # باینری‌های SSH کامیت‌شده (CI برای اثبات بازتولیدپذیری دوباره می‌سازد)
│   ├── vdlu/              # موتور به‌روزرسان، راستی‌آزما و کلید مورداعتماد آن
│   ├── licenses/          # مجوزهای باینری‌های همراه
│   ├── .vd/               # بررسی یکپارچگی که هنگام فلش‌کردن زیپ اجرا می‌شود
│   └── META-INF/          # استاب نصب‌کنندهٔ Magisk/KSU
├── patches/               # وصله‌های قابل‌ممیزی در برابر Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # ساخت دیمون برای همهٔ ABIها
│   ├── build-bundles.sh   # ساخت sftp-server, scp, rsync برای همهٔ ABIها
│   ├── preflight.sh       # بررسی‌هایی که پیش از ریلیز باید موفق شوند
│   └── repack-baseline.sh # بسته‌بندی و امضای مانیفست به‌روزرسان
├── tools/
│   ├── webui-test.py      # آزمون‌های مرورگری WebUI
│   ├── rollback-test.sh   # آزمون بازگردانی تنظیمات و تلاش دوباره هنگام بوت
│   └── screenshots/       # سازندهٔ اسکرین‌شات‌های WebUI
├── docs/                  # مستندات (همین پوشه) + زیرپوشه‌ها برای هر زبان
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # بررسی‌ها و مولدهای مورد استفادهٔ CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # تگ پین‌شدهٔ Dropbear upstream
```

## در زمان اجرا (روی دستگاه، نه در مخزن)

```
/data/adb/vddropbear/
├── config              # پیکربندی زنده‌ای که شما (یا WebUI) ویرایش می‌کنید
├── config.good         # آخرین پیکربندی‌ای که شروع شده
├── config.failed       # آخرین پیکربندی‌ای که رد شده و کنار گذاشته شده
├── bin/                # نسخه‌هایی از ابزارهای همراه برای این ABI (در هر شروع بررسی می‌شوند)
├── state/daemon.log    # لاگ دیمون
├── vdlu/               # تنظیمات و وضعیت به‌روزرسان
└── secret/             # رازها، فقط وقتی START_IN_BFU=1 (رمزنگاری‌شده با دستگاه)

/data/misc_ce/0/vddropbear/
└── secret/             # رازها به‌صورت پیش‌فرض (رمزنگاری‌شده با اعتبارنامه، فقط AFU)
    ├── hostkey_<type>  # کلید میزبان
    ├── authorized_keys # کلیدهای عمومی
    └── passwd          # هش‌های رمز عبور (PBKDF2)
```

پیکربندی و رازهای زمان اجرا عمداً هنگام حذف نصب نگه داشته می‌شوند، تا نصب مجدد تنظیمات و کلیدهای شما را حفظ
کند. برای پاک‌کردن آن‌ها، آن دایرکتوری‌ها را دستی حذف کنید. لاگ دیمون و فایل‌های کاری به‌روزرسان (دانلودها، نسخه‌های بازگردانی) حذف می‌شوند. تنظیمات خودِ به‌روزرسان باقی می‌ماند. نسخه‌های ابزارها در `bin/` هم حذف می‌شوند.

<!-- doc-footer -->

---

> _این مستندات با Claude (Anthropic) تولید شده و توسط VD171 نگهداری می‌شود. اصلاحات و بهبودها خوش‌آمد است، به [CONTRIBUTING.md](CONTRIBUTING.md) مراجعه کنید._
