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

> **Languages:** [English](../../CONTRIBUTING.md) · العربية · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# المساهمة في VD Dropbear

شكراً لاهتمامك. هذا مشروع صغير حسّاس أمنياً (فهو يمنح صلاحية الجذر)، لذا تُراجَع التغييرات مع وضع ذلك
في الحسبان.

## بنية المستودع

```
module/     وحدة KernelSU / APatch / Magisk القابلة للتثبيت (السكربتات، WebUI، الإعدادات، المُثبِّت)
patches/    مجموعة التصحيحات المطبَّقة فوق Dropbear الأصلي (التغييرات الوحيدة على خادم SSH)
build/      حيث تفكّ السكربتات المصادر الأصلية للبناء (غير مُودَع في المستودع)
scripts/    أدوات مساعدة للبناء والصيانة
tools/      الاختبارات وأدوات المطوّرين
.github/    مسارات عمل CI وقوالب المشكلات وطلبات الدمج
docs/       الوثائق (تُنسَخ إلى الويكي)
```

## البناء

يُبنى الملف الثنائي من **[mkj/dropbear](https://github.com/mkj/dropbear) الأصلي** بالإضافة إلى
التصحيحات الموجودة في `patches/`، ويُودَع تحت `module/bin/`، ويتحقق الـ CI منه فقط مقابل `module/bin/PROVENANCE.json`. وللبناء محلياً تحتاج إلى Android NDK:

```sh
scripts/build.sh            # يجلب الإصدار الأصلي المتتبَّع، ويطبّق التصحيحات، ويبني معماريات ABI الأربع
```

مجموعة التصحيحات مُصمَّمة عمداً لتكون بالحد الأدنى وقابلة للتدقيق: سلسلة هوية محايدة/قابلة للضبط،
ومسارات تُحدَّد عبر الإعدادات لـ `authorized_keys` وملف كلمة المرور، وتصحيح للدليل الرئيسي للجلسة
وصدفة الدخول، وقبول `/system/bin/sh` صدفةَ دخول، وعلامة اقتباس مُهرَّبة في قائمة خيارات `authorized_keys`. من فضلك أبقِ التصحيحات الجديدة صغيرة وموثَّقة ومبرَّرة في الـ PR.

## طلبات الدمج

- تغيير منطقي واحد لكل PR، وصِف الدافع والأثر الأمني.
- التزم بأسلوب الصدفة القائم (POSIX `sh` / Android `mksh`؛ دون bashisms).
- كل ملف يحمل لافتة المشروع وفيها سطر SPDX. أبقِها وانسخها إلى الملفات الجديدة.
- إذا غيّرت WebUI أو منطق البدء، فشغّل `python3 tools/webui-test.py` و`sh tools/rollback-test.sh`، وأضف حالة لما أصلحته.
- حدّث [`CHANGELOG.md`](../../CHANGELOG.md) تحت `[Unreleased]` عند أي تغيير حقيقي يراه المستخدم.
- بتقديمك PR فإنك توافق على ترخيص مساهمتك بموجب رخصة [Apache-2.0](../../LICENSE) الخاصة بالمشروع.

## الترجمات

يُصان ملف README والوثائق بعدة لغات (`README.<lang>.md`). الإنجليزية هي المصدر الموثوق؛ والترجمات
تتبعها. إذا حسّنت ترجمة أو أضفت لغة، فأبقِ البنية ومراسي الأقسام مطابقة للنسخة الإنجليزية.

## الإبلاغ عن العلل والمشكلات الأمنية

استخدم قوالب المشكلات للعلل وطلبات الميزات. وبالنسبة لأي شيء قد يُعرّض جهازاً للخطر، اتّبع
[`SECURITY.md`](SECURITY.md) وأبلِغ بسرّية بدلاً من فتح مشكلة علنية.

<!-- doc-footer -->

---

> _تم إنشاء هذا التوثيق باستخدام Claude (Anthropic) ويتولى صيانته VD171. التصحيحات والتحسينات مرحّب بها، راجع [CONTRIBUTING.md](CONTRIBUTING.md)._
