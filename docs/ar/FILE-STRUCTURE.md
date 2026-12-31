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

> **Languages:** [English](../FILE-STRUCTURE.md) · العربية · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# بنية الملفات

## في المستودع

```
VD-dropbear/
├── module/                # الوحدة القابلة للتثبيت
│   ├── module.prop        # id، الاسم، الإصدار
│   ├── service.sh         # مدخل الإقلاع (سياسة بدء BFU/AFU)
│   ├── action.sh          # زر Action في المدير: يشغّل الخادم الخفي أو يعرض حالته
│   ├── customize.sh       # الإعداد وقت التثبيت
│   ├── uninstall.sh       # يوقف الخادم الخفي عند الإزالة
│   ├── sepolicy.rule      # قواعد SELinux (لا حاجة لأي منها، موثَّق)
│   ├── update.json        # معلومات الإصدار لفحص التحديثات في المدير
│   ├── common/
│   │   ├── vddropbear.sh  # المكتبة الأساسية (الإعدادات، مخزن الأسرار، الخادم الخفي، argv)
│   │   ├── vddb-webui.sh  # خلفية WebUI (الأوامر التي تستدعيها الصفحة)
│   │   └── config.default # الإعدادات الافتراضية المُضمَّنة (موثَّقة)
│   ├── webroot/
│   │   ├── index.html     # الـ WebUI
│   │   ├── scripts.js     # منطق الصفحة
│   │   ├── styles.css     # أنماط الصفحة
│   │   ├── lang/          # نصوص الواجهة، ملف لكل لغة
│   │   ├── vdlu-i18n/     # نصوص لوحة التحديثات، ملف لكل لغة
│   │   └── assets/        # الشعارات
│   ├── bin/<abi>/         # ثنائيات SSH مُضمَّنة في المستودع (CI يعيد بناءها لإثبات قابلية إعادة الإنتاج)
│   ├── vdlu/              # محرّك المُحدِّث وأداة التحقق والمفتاح الموثوق
│   ├── licenses/          # تراخيص الملفات الثنائية المُضمَّنة
│   ├── .vd/               # فحص السلامة الذي يعمل عند تثبيت ملف zip
│   └── META-INF/          # ملف تثبيت أوّلي (stub) لـ Magisk/KSU
├── patches/               # تصحيحات قابلة للتدقيق مقابل Dropbear الأصلي + localoptions.h
├── scripts/
│   ├── build.sh           # بناء الخادم الخفي لجميع معماريات ABI
│   ├── build-bundles.sh   # بناء sftp-server, scp, rsync لجميع معماريات ABI
│   ├── preflight.sh       # فحوص يجب اجتيازها قبل الإصدار
│   └── repack-baseline.sh # تجميع بيان المُحدِّث وتوقيعه
├── tools/
│   ├── webui-test.py      # اختبارات WebUI في المتصفح
│   ├── rollback-test.sh   # اختبار استعادة الإعدادات السابقة وإعادة المحاولة عند الإقلاع
│   └── screenshots/       # مولّد لقطات شاشة WebUI
├── docs/                  # الوثائق (هذا المجلد) + مجلدات فرعية لكل لغة
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # فحوص ومولّدات يستخدمها CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # وسم Dropbear الأصلي المحدَّد بإصدار ثابت
```

## وقت التشغيل (على الجهاز، لا في المستودع)

```
/data/adb/vddropbear/
├── config              # الإعدادات الحيّة التي تحرّرها أنت (أو الـ WebUI)
├── config.good         # آخر إعدادات بدأ بها الخادم
├── config.failed       # آخر إعدادات رُفضت، محفوظة جانبًا
├── bin/                # نسخ من الأدوات المُضمَّنة لهذا الـ ABI (تُفحَص عند كل بدء)
├── state/daemon.log    # سجلّ الخادم الخفي
├── vdlu/               # إعدادات المُحدِّث وحالته
└── secret/             # الأسرار، فقط عندما START_IN_BFU=1 (مشفَّرة بالجهاز)

/data/misc_ce/0/vddropbear/
└── secret/             # الأسرار افتراضيًا (مشفَّرة ببيانات الاعتماد، AFU فقط)
    ├── hostkey_<type>  # مفتاح المضيف
    ├── authorized_keys # المفاتيح العامة
    └── passwd          # تجزئات كلمة المرور (PBKDF2)
```

يُحتفَظ عمداً بإعدادات وقت التشغيل والأسرار عند إلغاء التثبيت، فتحافظ إعادة التثبيت على إعداداتك
ومفاتيحك. ولمسحها، احذف تلك الأدلة يدوياً. يُحذف سجل الخادم وملفات عمل المحدِّث (التنزيلات ونسخ الاستعادة). أما إعدادات المحدِّث نفسه فتبقى. وتُحذف أيضًا نسخ الأدوات في `bin/`.

<!-- doc-footer -->

---

> _تم إنشاء هذا التوثيق باستخدام Claude (Anthropic) ويتولى صيانته VD171. التصحيحات والتحسينات مرحّب بها، راجع [CONTRIBUTING.md](CONTRIBUTING.md)._
