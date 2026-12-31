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

> **Languages:** [English](../ARCHITECTURE.md) · العربية · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# البنية

‏VD Dropbear هو وحدة KernelSU / APatch / Magisk تشغّل خادم Dropbear SSH واحداً بالضبط، مُدار بالكامل
عبر الإعدادات. لا شيء في خادم SSH مُثبَّت مسبقاً لجهاز بعينه؛ فكل ما هو خاص إما إعداد وقت تشغيل أو سر.

## المكوّنات

- ‏`module/common/vddropbear.sh`، المكتبة الأساسية: تحميل الإعدادات (مع قيم افتراضية مدمجة آمنة)،
  وتحديد مخزن الأسرار، وضمان وجود مفتاح مضيف، وبناء متجه وسائط Dropbear، وإدارة نسخة واحدة من الخادم
  الخفي (تشغيل / إيقاف / حالة / إعادة تشغيل).
- `module/service.sh`: مدخل الإقلاع. يحترم سياسة بدء التشغيل BFU/AFU؛ وفي وضع AFU ينتظر فتح التخزين
  المشفَّر ببيانات الاعتماد دون تعطيل الإقلاع.
- `module/action.sh`، زر **Action** في المدير: يشغّل الخادم الخفي، أو يعرض حالته إن كان يعمل بالفعل. لا يقرأ stdin أبداً
  ويفصل الخادم الخفي إلى جلسته الخاصة، فلا يتجمّد المدير.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: الواجهة الخلفية لـ WebUI وصفحتها.
- `patches/`: تصحيحات صغيرة قابلة للتدقيق تُطبَّق على Dropbear الأصلي وقت البناء.
- `scripts/build.sh` و`scripts/build-bundles.sh`: عملية البناء. أما `.github/workflows/release.yml` فهو سير عمل يُشغَّل يدويًا يعيد بناء الملفات الثنائية، ويثبت أنها تطابق المُودَعة، ويضغط الشجرة وينشر الإصدار. هذا إصدار المشروع الأصلي (upstream)؛ أما إصدارات هذا الـ fork فتأتي من `.forgejo/module-ci.sh` و`.forgejo/module-ci.conf`، ولا تعمل مسارات عمل GitHub هنا.

## دورة حياة الخادم الخفي (نسخة واحدة)

يحمّل `vddb_start` الإعدادات، ويضمن وجود مفتاح مضيف، ويوقف أي عملية استماع قيد التشغيل، ثم يطلق خادماً خفياً
واحداً وينتظر حتى يصبح جاهزاً. كل جلسة مفتوحة هي عملية متفرعة (fork) من عملية الاستماع وتحمل اسم العملية نفسه، لذا
تُعرَف عملية الاستماع من ملف pid الخاص بها. إعادة التشغيل تستبدل عملية الاستماع وحدها وتبقى الجلسات المفتوحة،
بينما يغلقها `vddb_stop_all` أيضاً (وهو **إيقاف** في WebUI، أو `ENABLED=0`).
وأي إعدادات لم تعمل من قبل وفشلت يُعاد التشغيل معها بإعدادات الإطلاق الخاصة بآخر إعدادات عملت (`config.good`)، سواء عند الإقلاع أو من Action أو من WebUI. يُشحَن الملف الثنائي باسم `vddropbear`، فيطابق اسم عمليته `pgrep -x` تماماً (لا يملك `mksh`
في أندرويد الخيار `exec -a`). يُطلَق بـ `setsid` كي ينفصل عن مجموعة عمليات المُستدعي: وهذا ما يمنع
زر Action في المدير من التوقف.

لم يُغطِّ `setsid` يوماً مجموعات cgroups، وتلك الفجوة كانت انحداراً حقيقياً: زر Action وواجهة WebUI
يعملان داخل تطبيق المدير، لذا فإن أي خادم خفي يُطلَق من أيٍّ منهما يرث مجموعة freezer cgroup الخاصة
بالتطبيق (`/apps/uid_<uid>/pid_<pid>`). يجمّد `CachedAppOptimizer` في أندرويد تلك المجموعة بمجرد تخزين
التطبيق مؤقتاً، فيتجمّد الخادم الخفي معها بينما لا يزال يمسك بمقبس الإصغاء الخاص به. تبقى اتصالات TCP
تكتمل لأن قائمة الانتظار تعيش في النواة، لكن لا شيء يستدعي `accept()`، فيعلق العملاء عند
"Connection established ... Local version string" دون أي خطأ على أيٍّ من الطرفين، ويقرأ
`/proc/<pid>/wchan` القيمة `do_freezer_trap` بدل `do_select`. ينقل `vddb_escape_freezer` الآن الصدفة
المُطلِقة إلى مجموعة الجذر cgroup (التي لا يمسّها freezer أبداً) قبل الـ fork، فيرث الخادم الخفي هذا
الخروج. وهي عملية بلا أثر عند الإقلاع (تكون أصلاً عند `/`) وعلى المنصات التي لا يوجد بها freezer، فلا
"تبسِّط" الإطلاق بإعادته إلى `setsid` مجرّد.

البدء عند الإقلاع الذي يفشل، أو الذي يترك أحد عناوين `LISTEN_ADDRESSES` غير مربوط، تُعاد محاولته في الخلفية على فترات متباعدة، حتى تُربَط كل العناوين أو يوقف أحدهم الخادم. لا تُفحَص عناوين IPv6. عمليات البدء والإيقاف لا تتداخل أبداً: قفل واحد يصفّ إعادة المحاولة عند الإقلاع وزر Action و WebUI. يُختصَر سجل الخادم إلى أحدث جزء منه عندما يتجاوز 1 MiB.

## مخزن الأسرار (CE مقابل DE، BFU مقابل AFU)

الإعدادات ليست سرّية وتقيم على التخزين المشفَّر بالجهاز (`/data/adb/vddropbear`)، وهي قابلة للقراءة
عند الإقلاع. أما الأسرار (مفتاح المضيف و`authorized_keys` وتجزئات كلمات المرور) فتكون افتراضياً على
التخزين **المشفَّر ببيانات الاعتماد** (`/data/misc_ce/0/vddropbear`)، الذي لا يُفتَح إلا بعد مصادقة
المستخدم. تفعيل `START_IN_BFU` ينقل الأسرار إلى التخزين المشفَّر بالجهاز كي يستطيع الخادم الخفي العمل
قبل أول فتح، على حساب أن تصبح تلك الأسرار قابلة للقراءة في وقت أبكر. وعندما يغيّر WebUI هذا الإعداد
ينقل الأسرار إلى المخزن الجديد ويزيل النسخة القديمة.

## مجموعة التصحيحات

يبقى خادم SSH هو Dropbear الأصلي؛ وتغييراتنا ليست سوى بضعة تصحيحات قابلة للمراجعة (انظر
[patches/README.md](../../patches/README.md)):

- لافتة هوية محايدة قابلة للضبط وقت التشغيل؛
- قراءة `authorized_keys` من مسار يُحدَّد عبر البيئة (كي تقيم المفاتيح في مخزن الأسرار)؛
- مصادقة كلمة المرور مقابل ملف تجزئات PBKDF2 بدلاً من `crypt()`/shadow في النظام، وهو ما يفتقر إليه
  أندرويد (انظر [BUILDING.md](BUILDING.md))؛
- تصحيح للدليل الرئيسي للجلسة وصدفة الدخول كي يصبح `HOME_DIR` و`LOGIN_SHELL` فعّالَين (لا تملك bionic
  ملف `/etc/passwd`، فبدونه كان الدليل الرئيسي للجذر وصدفته ثابتَين)؛
- قبول `/system/bin/sh` صدفةَ دخول على أندرويد الذي لا يملك `/etc/shells`؛
- لم تعد `\"` المُهرَّبة داخل `command="..."` في `authorized_keys` تُنهي قائمة الخيارات؛
- مجلد الأدوات المُضمَّنة، يُسلَّم كواصف مفتوح إلى جلسة ليست root ولا يمكنها دخول `/data/adb`.

## واجهة WebUI

صفحة ثابتة ضمن WebUI الخاص بالمدير (KernelSU / APatch / WebUI-X). تقود
`module/common/vddb-webui.sh` عبر جسر `ksu.exec`: الحالة، والتشغيل/الإيقاف/إعادة التشغيل،
وقراءة/كتابة الإعدادات، وإدارة المفاتيح وحسابات كلمات المرور. تعبر البيانات الجسر مُرمَّزة بـ
base64 أو مقتبسة للصدفة، فلا تفسّرها الصدفة أبداً؛ وتُحسَب تجزئات كلمات المرور في المتصفح باستخدام WebCrypto، فلا تغادر
كلمة المرور الصريحة الصفحة أبداً.

<!-- doc-footer -->

---

> _تم إنشاء هذا التوثيق باستخدام Claude (Anthropic) ويتولى صيانته VD171. التصحيحات والتحسينات مرحّب بها، راجع [CONTRIBUTING.md](CONTRIBUTING.md)._
