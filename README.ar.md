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
  <a href="https://github.com/VD171/VD-dropbear/wiki/ar-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ar-USER-GUIDE">دليل المستخدم</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ar-CONFIGURATION">الإعداد</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ar-ARCHITECTURE">البنية</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ar-AI-AGENTS">وكلاء الذكاء الاصطناعي</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · العربية · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**خادم SSH مستقل وقابل للتهيئة بالكامل يعتمد على [Dropbear](https://matt.ucc.asn.au/dropbear/)**،
معبّأ كوحدة لـ KernelSU / APatch / Magisk. يعمل بمفرده ولا يعتمد على أي وحدة أخرى.

> ⚠️ **يمنح تسجيل الدخول افتراضيًا صدفة ROOT كاملة.** تعامل مع هذا كأنه مفاتيح الجهاز:
> فضّل المفاتيح العامة على كلمات المرور، وأبقِ المنفذ بعيدًا عن شبكة الإنترنت العامة.

## لقطات الشاشة

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## لماذا

الطريقة المدمجة في أندرويد للحصول على صدفة على هاتفك هي ADB (تصحيح أخطاء USB)، وتفعيلها أمرٌ
تطفّلي ويكشفك. فالإعدادان `adb_enabled` و`development_settings_enabled` قابلان للقراءة من أي تطبيق،
فأي تطبيق أو SDK أو مكتبة لمكافحة الاحتيال / RASP يستطيع قراءتهما، والاتصال يُسجَّل، ولا توجد طريقة
مدعومة لإخفاء أن ADB مُفعَّل، أو أنه كان مُفعَّلًا يومًا ما. هذا الكشف يلاحقك حتى على هاتف أصلي غير مروّت:
لكي تحصل على صدفة، عليك أن تُعلن عن ذلك.

‏VD Dropbear هو البديل الخاص. على جهاز مروّت يمنحك خادم SSH حقيقيًا: صدفة root، وSFTP وrsync عبر
الشبكة، دون أثر `adb_enabled`، ودون علم تصحيح أخطاء USB، وبلافتة تُخفي الإصدار، وببيانات اعتماد
تتحكم بها أنت. يبقى وصولك ملكًا لك، بدلًا من علم "أنا تحت التصحيح" المتاح للجميع والذي يستطيع
أي شيء على الجهاز قراءته.

## المميزات

- **خادم واحد، دائمًا.** يبدأ عند الإقلاع ومن زر **Action** في المدير، ويمكنك **تشغيله / إيقافه /
  إعادة تشغيله** من واجهة الويب في أي وقت؛ لا أكثر من نسخة واحدة أبدًا.
- **كل شيء قابل للتهيئة** من واجهة الويب (أو `/data/adb/vddropbear/config`):
  - المنفذ، والربط بـ loopback / الكل / IPv4 / IPv6 / عناوين محددة
  - **البدء قبل فتح القفل الأول (BFU) أو بعده فقط (AFU)**، مفتاح تبديل واحد
  - مصادقة بالمفتاح العام و/أو بكلمة المرور، والحد الأقصى لمحاولات المصادقة
  - صدفة تسجيل الدخول، و`HOME`، ومتغيرات بيئة إضافية
  - مهلة الخمول، وإبقاء الاتصال حيًا، ونافذة الاستقبال
  - إعادة توجيه المنافذ المحلية / البعيدة ومنافذ البوابة (كلها **معطّلة** افتراضيًا)
  - نوع مفتاح المضيف (ed25519 / ecdsa)
- **لافتة إصدار مخفية.** يتطلب بروتوكول SSH وجود لافتة *ما*، فلا يمكن إزالتها، لكن VD Dropbear
  يستبدلها بلافتة لا تذكر اسم الخادم ولا إصداره. ومع ذلك يظل تبادل المفاتيح يكشف أنه
  Dropbear، فهي تُخفي الإصدار لا البرنامج.
- **الأسرار مُخزَّنة بحكمة** (راجع [نموذج الأمان](#نموذج-الأمان)).
- **أحضر بيانات اعتمادك الخاصة.** أضف مفاتيح مُصرَّحًا بها وحسابات بكلمة مرور. يعمل تسجيل الدخول بصفة
  الحساب الذي تصادق به: **root** افتراضيًا، أو حساب أندرويد ذي صلاحيات أقل (`shell`، `system`) بكلمة مرور. الدخول بالمفتاح متاح لـ root فقط. تطلب واجهة
  الويب كلمة مرور من 12 حرفًا على الأقل ولا تخزّنها بنص صريح أبدًا.
- **نقل الملفات والمزامنة مدمجان.** تتضمن الحزمة `sftp-server` و`scp` و`rsync`، فيعمل SFTP
  وsshfs وعملاء الواجهة الرسومية والنسخ الاحتياطي جميعها عبر الاتصال نفسه.
- **‏SSH عبر USB، بدون ADB.** فعّل مشاركة الاتصال عبر USB واربط الخادم بعنوان USB: الجلسة نفسها عبر الكابل، أسرع وأكثر استقرارًا من اللاسلكي لعمليات النقل الكبيرة.
- **كل جهاز ومحاكٍ.** `arm64-v8a` و`armeabi-v7a` و`x86` و`x86_64`. الخادم مبني لأندرويد 7.0 وما بعده، وأدوات نقل الملفات لأندرويد 9.
- **واجهة ويب مترجَمة وقابلة للتنسيق.** تتحدث الواجهة 22 لغة (مع مراعاة الكتابة من اليمين إلى اليسار
  للعربية والفارسية)، مع سمات **النظام / داكن / فاتح** ومقياس واجهة قابل للضبط. يُحفَظ كل اختيار على
  الجهاز، وكله ضمن **الواجهة** في تبويب **الإعدادات**.

## وكلاء الذكاء الاصطناعي

نقطة وصول SSH دائمة تحوّل هاتفك إلى شيء يستطيع **وكيل ذكاء اصطناعي مستقل تشغيله مباشرة**. أي وكيل
يستطيع قيادة صدفة أو اتصال SSH (Claude Code أو aider أو سكربت يعمل بحلقة LLM أو أتمتتك الخاصة)
يحصل على جلسة root حقيقية على الجهاز، عبر الشبكة، دون وصلة USB ودون أي من أعلام التصحيح الكاشفة
الخاصة بـ ADB. يرى الوكيل صدفة عادية شبيهة بلينكس ويستطيع:

- قراءة الملفات وتحريرها، وتبديل الإعدادات، وإدارة الوحدات والحزم والخدمات؛
- فرز السجلات، وسحب المخرجات، وتشغيل التشخيصات أو التحليل الجنائي عند الطلب؛
- نقل الملفات ومزامنتها في الاتجاهين عبر `scp` / `sftp` / `rsync`، للنسخ الاحتياطي أو الترحيل أو التجهيز؛
- قيادة أسطول كامل من الأجهزة المروّتة من مكان واحد، كل جهاز يُوصَل إليه بمفتاحه الخاص.

ولأن المشروع مبني ليكون **صديقًا للذكاء الاصطناعي** (ملف تهيئة موثّق، و[عقد بيئة](patches/README.md)
صريح وقت التشغيل، ومسارات يمكن التنبؤ بها، وحالة بنص صريح)، يستطيع أي وكيل اكتشاف كيفية استخدامه
دون تخمين.

> **‏root افتراضيًا، فعامله كـ root.** يصل تسجيل الدخول الافتراضي كـ root، ويمكنك أيضًا تسجيل الدخول
> بحساب ذي صلاحيات أقل (`shell`، `system`)؛ راجع التحذير أدناه. عندما تمنح
> وصولًا لوكيل، أعطه بيانات اعتماد خاصة به (لا مفتاحك الشخصي)، واحصر الربط بالشبكات التي تثق بها
> (عنوان VPN، أو loopback عندما يعمل الوكيل على الجهاز نفسه، لا الإنترنت المفتوح أبدًا). وللحد من نطاق وصوله، وجّهه إلى حساب ذي صلاحيات أقل مثل
> `shell`، وهذا يتطلب الدخول بكلمة المرور، وإلا فأبقِ مصادقة كلمة المرور معطّلة.
> إزالة المفتاح تمنع عمليات الدخول الجديدة، أما **إيقاف** في واجهة الويب فيغلق أيضًا كل الجلسات المفتوحة.

## التثبيت

ثبّت ملف zip الخاص بالوحدة في مدير KernelSU أو APatch أو Magisk (أو من سطر الأوامر عبر
`ksud module install` / `apd module install`) ثم أعد الإقلاع، فعندها يفعّلها المدير. بعد ذلك افتح **واجهة الويب**
الخاصة بها، واضبط المنفذ وأضف مفاتيحك. لا يملك Magisk واجهة ويب خاصة به: افتح الصفحة بتطبيق يستضيف
واجهات الويب للوحدات، مثل KsuWebUIStandalone أو WebUI X.

## نموذج الأمان

### أين تعيش الأسرار: BFU مقابل AFU

‏`/data/adb` هو تخزين **مُشفَّر على مستوى الجهاز (DE)**: يُفكّ تشفيره *قبل* أن يفتح المستخدم قفل الهاتف
(قبل فتح القفل الأول)، فأي شيء هناك قابل للقراءة قبل فتح القفل. أما `/data/misc_ce` فهو **مُشفَّر على
مستوى بيانات الاعتماد (CE)**: يبقيه أندرويد مُشفَّرًا حتى يفتح المستخدم القفل (بعد فتح القفل الأول).

- **وضع AFU (افتراضي، `START_IN_BFU=0`):** ينتظر الخادم فتح القفل ثم يقرأ مفتاح المضيف الخاص به
  و`authorized_keys` وتجزئات كلمات المرور من تخزين CE. حماية قصوى؛ يعمل SSH فقط بعد فتح قفل الجهاز
  مرة واحدة منذ الإقلاع.
- **وضع BFU (`START_IN_BFU=1`):** يبدأ الخادم قبل فتح القفل لكي تتمكن من الاتصال بـ SSH مبكرًا (مثلًا،
  لفتح قفل الجهاز عن بُعد). عندها تعيش أسراره على تخزين DE وتصبح قابلة للقراءة قبل فتح القفل، وهي
  مقايضة متعمَّدة وموثَّقة. فعّله فقط إذا كنت بحاجة إلى SSH قبل فتح القفل.

تبديل الوضع من واجهة الويب ينقل المفاتيح وكلمات المرور ومفتاح المضيف إلى المخزن الآخر، فلا يبقى خلفه
شيء قابل للقراءة. أما إذا عدّلت ملف التهيئة يدويًا، فانقلها بنفسك.

نحن **لا** نضيف عمدًا تشفيرنا الخاص فوق CE: فهو مُشفَّر بالفعل ببيانات اعتماد المستخدم، وإضافة طبقة
تشفير أخرى ستحتاج مفتاحًا يجب أن يعيش في مكان ما (على DE سيكون مكشوفًا؛ واشتقاقه من بيانات اعتماد
المستخدم ما هو إلا إعادة تنفيذ لـ CE). ذلك يمنح شعورًا زائفًا بالأمان، لا حماية حقيقية.

### كلمات المرور

تسجيل الدخول بكلمة المرور **معطّل افتراضيًا**، لأن تسجيل الدخول هو root افتراضيًا والمفاتيح أكثر أمانًا بكثير.
وعندما تضبط كلمة مرور، تطلب واجهة الويب 12 حرفًا على الأقل وتخزّن تجزئة فقط، لا نصًا صريحًا أبدًا.

## البناء

يُبنى الملف الثنائي للخادم من **مصدر [mkj/dropbear](https://github.com/mkj/dropbear)** مع
مجموعة تعديلات صغيرة قابلة للتدقيق (راجع [`patches/`](patches/)): سلسلة هوية محايدة/قابلة للتهيئة،
ومسارات مدفوعة بالتهيئة لـ `authorized_keys` وملف كلمة المرور، وتصحيح للدليل الرئيسي للجلسة وصدفة
الدخول، وقبول `/system/bin/sh` صدفةَ دخول على أندرويد، وعلامة اقتباس مُهرَّبة داخل `command="..."` في
`authorized_keys` لم تعد تُنهي قائمة الخيارات. وكذلك: مجلد الأدوات المُضمَّنة، يُسلَّم كواصف مفتوح إلى جلسة ليست root ولا يمكنها دخول `/data/adb`. تُعاد بناء الملفات الثنائية محليًا باستخدام `scripts/build.sh` وتُودع (commit) مع قيم sha256 الخاصة بها في `module/bin/PROVENANCE.json`، ويتحقق منها CI قبل تجميع ملف zip. راجع
[`.github/workflows/`](.github/workflows/) و[`CONTRIBUTING.md`](CONTRIBUTING.md).

## التحديثات التزايدية (VDLU)

يتضمّن VD Dropbear محرّك **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (مُضمَّن في `module/vdlu/`): تحدّث الوحدة نفسها بجلب الملفات المتغيّرة فقط (كتل مُعنونة بالمحتوى + ملف `manifest.json` موقّع)، بدلاً من إعادة تنزيل ملف `.zip` بالكامل. ملف التعريف **Hardened**: توقيع ed25519 إلزامي والرجوع إلى إصدار أقدم محظور، ويبقى ملف `.zip` الكامل صالحاً كبديل احتياطي.

- **مُفعّل افتراضيًا:** يفحص الخلاصة الموقّعة ويثبّت ما تغيّر عند الإقلاع (في الخلفية، دون أن يعطّله أبدًا) وعند فتح WebUI. كلا المفتاحين في تبويب **التحديثات**.
- **LIVE** (بدون إعادة تشغيل): تُستبدَل الملفات في مكانها. ولا أثر للعملية عندما لا تتوفّر أي خلاصة.
- **الحالة** في `/data/adb/vddropbear/vdlu/`، خارج الوحدة: تبقى الإعدادات والتنزيلات بعد إعادة الفلاش، أما التحديث الجاري فلا.
- **WebUI:** لوحة **التحديثات** مع إشعار تقدّم وإلغاء، وسياسة شبكة، ووضع صامت.

## التوثيق

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/ar-Home)**: التوثيق الكامل، قابل للتصفح عبر الإنترنت.
- **[دليل المستخدم](https://github.com/VD171/VD-dropbear/wiki/ar-USER-GUIDE)**: التثبيت والمفاتيح وكلمات المرور والاتصال ونقل الملفات وBFU/AFU.
- **[الإعداد](https://github.com/VD171/VD-dropbear/wiki/ar-CONFIGURATION)**: كل إعداد، مع القيم الافتراضية.
- **[البنية](https://github.com/VD171/VD-dropbear/wiki/ar-ARCHITECTURE)** و**[بنية الملفات](https://github.com/VD171/VD-dropbear/wiki/ar-FILE-STRUCTURE)**: كيف تعمل الوحدة والخادم، وأين يوجد كل شيء.
- **[وكلاء الذكاء الاصطناعي](https://github.com/VD171/VD-dropbear/wiki/ar-AI-AGENTS)**: استخدام وكيل مستقل عبر SSH بأمان.
- **[البناء](https://github.com/VD171/VD-dropbear/wiki/ar-BUILDING)**: البناء، وقصة crypt()/الترجمة المتقاطعة على أندرويد.
- **[المساهمة](CONTRIBUTING.md)** و**[الأمان](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** و**[مدونة قواعد السلوك](CODE_OF_CONDUCT.md)**.

كل صفحة من الويكي مترجمة أيضًا إلى كل لغة في المبدّل أعلاه؛ المصادر نفسها موجودة تحت [`docs/`](docs/).
<!-- /vd-docs -->

## انظر أيضًا

- **‏[COPG-VD](https://github.com/VD171/COPG-VD)**: انتحال شامل لبصمة الجهاز، للجهاز بأكمله مع نطاق لكل تطبيق و WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: نسخ احتياطي واستعادة كاملان للتطبيقات والبيانات بصلاحية root، يُدار بالكامل من WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: خدمات Google الخاصة بك (RCS وWallet وشهادات Play Integrity)، تُقرأ على جهازك بصلاحية root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: مثبّت تثبيت جانبي سلس بصلاحية root لملفات APK المفردة والمجمّعة والمقسّمة، مع مفتاح لمدقّق Play Protect وانتحال مصدر التثبيت.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: مُنقّح لطرق الجهاز يقرأ كل عنصر من خلال كل طريقة قادرة على قراءته ويقارن بينها جنبًا إلى جنب.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: محرّك تحديث ذاتي تزايدي بلا فلاش، مدمج في وحدات KernelSU و APatch و Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: موطن وفهرس نظام VD171 البيئي لأندرويد.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: مجموعة بيانات من بصمات `build.prop` لأجهزة Pixel (مشتق من [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: استخدم Telegram كمخزن كائنات من خلال أداة Go CLI صغيرة.

## جهات الاتصال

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

## الترخيص

كود VD Dropbear الخاص هو **Apache-2.0**، راجع [LICENSE](LICENSE). تحزم الوحدة أيضًا ملفات ثنائية
من أطراف خارجية: [Dropbear](https://matt.ucc.asn.au/dropbear/) (بأسلوب MIT)، و`sftp-server`
و`scp` من OpenSSH (BSD)، و`rsync` (GPL-3.0)، كلٌّ تحت ترخيصه الخاص، راجع
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)، بما في ذلك كيفية امتثالنا لرخصة GPL الخاصة بـ rsync.
كودنا بترخيص Apache-2.0 غير متأثر (الملف الثنائي بترخيص GPL مُجمَّع فقط، وليس مرتبطًا).

## العلامات التجارية

‏VD Dropbear مشروع مستقل وغير رسمي، وغير مرتبط بأي طرف خارجي أو معتمد منه. "Android" علامة تجارية
لشركة Google LLC، و"SSH" علامة تجارية مسجّلة لشركة SSH Communications Security. يعمل VD Dropbear
بالكامل على جهازك.

## الوسوم

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **انضم إلى القناة للتحديثات:** @Priv8_VD https://t.me/Priv8_VD
