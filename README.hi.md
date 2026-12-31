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
  <a href="https://github.com/VD171/VD-dropbear/wiki/hi-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/hi-USER-GUIDE">उपयोगकर्ता गाइड</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/hi-CONFIGURATION">कॉन्फ़िगरेशन</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/hi-ARCHITECTURE">आर्किटेक्चर</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/hi-AI-AGENTS">AI एजेंट</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · हिन्दी · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**एक स्वतंत्र, पूरी तरह कॉन्फ़िगर करने योग्य [Dropbear](https://matt.ucc.asn.au/dropbear/) SSH सर्वर**,
जो KernelSU / APatch / Magisk मॉड्यूल के रूप में पैक किया गया है। यह अपने आप शुरू होता है और किसी दूसरे मॉड्यूल पर निर्भर नहीं है।

> ⚠️ **लॉगिन डिफ़ॉल्ट रूप से एक पूर्ण ROOT शेल देता है।** इसे डिवाइस की चाबियों की तरह समझें:
> पासवर्ड के बजाय सार्वजनिक कुंजियों को प्राथमिकता दें, और पोर्ट को सार्वजनिक इंटरनेट से दूर रखें।

## स्क्रीनशॉट

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## क्यों

अपने ही फ़ोन पर शेल पाने का Android का अंतर्निहित तरीका ADB (USB डिबगिंग) है, और इसे चालू करना दखल देने वाला है
और खुद को उजागर कर देता है। `adb_enabled` और `development_settings_enabled` ऐसी सेटिंग्स हैं जिन्हें कोई भी पढ़
सकता है: कोई भी ऐप, SDK या एंटी-फ़्रॉड / RASP लाइब्रेरी इन्हें पढ़ सकती है, कनेक्शन लॉग होता है, और यह छिपाने का
कोई समर्थित तरीका नहीं है कि ADB चालू है, या कभी चालू था। यह उजागरपन फ़ैक्ट्री, बिना-रूट वाले फ़ोन पर भी आपका पीछा
करता है: शेल पाने के लिए, आपको इसकी घोषणा करनी ही पड़ती है।

VD Dropbear निजी विकल्प है। रूटेड डिवाइस पर यह आपको एक असली SSH सर्वर देता है: रूट शेल, SFTP और नेटवर्क पर
rsync, बिना किसी `adb_enabled` संकेत के, बिना USB-डिबगिंग फ़्लैग के, एक ऐसे बैनर के साथ जो वर्शन छिपाता है,
और उन क्रेडेंशियल्स के साथ जिन्हें आप नियंत्रित करते हैं। आपकी पहुँच आपकी ही रहती है, न कि हर किसी द्वारा पढ़ी जा सकने
वाली "मुझे डिबग किया जा रहा है" फ़्लैग, जिसे डिवाइस पर कुछ भी पढ़ सकता है।

## विशेषताएँ

- **एक डेमॉन, हमेशा।** यह बूट पर और मैनेजर के **Action** बटन से शुरू होता है, और आप इसे WebUI से कभी भी
  **शुरू / बंद / पुनः आरंभ** कर सकते हैं, कभी भी एक से ज़्यादा इंस्टेंस नहीं।
- **सब कुछ कॉन्फ़िगर करने योग्य है** WebUI से (या `/data/adb/vddropbear/config` से):
  - पोर्ट, और loopback / सभी / IPv4 / IPv6 / विशिष्ट पतों से बाइंड करना
  - **पहले अनलॉक से पहले शुरू करना (BFU) या केवल उसके बाद (AFU)**, एक ही टॉगल
  - सार्वजनिक-कुंजी और/या पासवर्ड प्रमाणीकरण, अधिकतम प्रमाणीकरण प्रयास
  - लॉगिन शेल, `HOME`, अतिरिक्त एनवायरनमेंट
  - निष्क्रियता टाइमआउट, keepalive, रिसीव विंडो
  - लोकल / रिमोट पोर्ट फ़ॉरवर्डिंग और गेटवे पोर्ट (सभी डिफ़ॉल्ट रूप से **बंद**)
  - होस्ट-कुंजी प्रकार (ed25519 / ecdsa)
- **छिपा हुआ वर्शन बैनर।** SSH प्रोटोकॉल को *कोई न कोई* बैनर चाहिए ही, इसलिए इसे हटाया नहीं जा सकता, पर VD
  Dropbear इसे एक ऐसे बैनर से बदल देता है जो न सर्वर का नाम बताता है, न उसका वर्शन। कुंजी विनिमय से अब भी पता चल सकता है
  कि यह एक Dropbear है, इसलिए यह वर्शन को छिपाता है, सॉफ़्टवेयर को नहीं।
- **सीक्रेट समझदारी से संग्रहीत** (देखें [सुरक्षा मॉडल](#सुरक्षा-मॉडल))।
- **अपने क्रेडेंशियल्स खुद लाएँ।** अधिकृत कुंजियाँ और पासवर्ड वाले खाते जोड़ें। लॉगिन उसी खाते के रूप में चलता है जिससे
  आप प्रमाणित होते हैं: डिफ़ॉल्ट रूप से **root**, या पासवर्ड के साथ कम-विशेषाधिकार वाला कोई Android खाता (`shell`, `system`)। कुंजी से लॉगिन केवल root के लिए काम करता है। WebUI कम से कम
  12 वर्णों का पासवर्ड माँगता है और उसे कभी भी सादे टेक्स्ट में संग्रहीत नहीं करता।
- **फ़ाइल ट्रांसफ़र और सिंक अंतर्निहित।** बंडल में `sftp-server`, `scp` और `rsync` आते हैं, इसलिए SFTP,
  sshfs, GUI क्लाइंट और बैकअप सब एक ही कनेक्शन पर काम करते हैं।
- **USB से SSH, बिना ADB।** USB टेदरिंग चालू करें और डेमॉन को USB पते से बाइंड करें: केबल से वही सत्र, बड़े ट्रांसफर के लिए wifi से तेज़ और स्थिर।
- **हर डिवाइस और एमुलेटर।** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`। डेमॉन Android 7.0 और उससे नए के लिए बिल्ड किया गया है, फ़ाइल-ट्रांसफ़र टूल Android 9 के लिए।
- **स्थानीयकृत, थीम-योग्य WebUI।** इंटरफ़ेस 22 भाषाएँ बोलता है (अरबी और फ़ारसी के लिए दाएँ-से-बाएँ सचेत),
  **सिस्टम / डार्क / लाइट** थीम और समायोज्य इंटरफ़ेस स्केल के साथ। हर चुनाव डिवाइस पर याद रखा जाता है, सब कुछ
  **सेटिंग्स** टैब में **इंटरफ़ेस** के अंतर्गत।

## AI एजेंट

एक स्थायी SSH एंडपॉइंट आपके फ़ोन को ऐसी चीज़ बना देता है जिसे **एक स्वायत्त AI एजेंट सीधे चला सकता है**। कोई भी
एजेंट जो शेल या SSH कनेक्शन चला सके (Claude Code, aider, लूप में LLM वाली कोई स्क्रिप्ट, आपका अपना
ऑटोमेशन) नेटवर्क पर, बिना USB केबल के और ADB के किसी भी खुद को उजागर करने वाले डिबग फ़्लैग के बिना, डिवाइस पर
एक असली रूट सत्र पा लेता है। एजेंट को एक सामान्य, Linux जैसा शेल दिखता है और वह कर सकता है:

- फ़ाइलें पढ़ना और संपादित करना, सेटिंग्स बदलना, और मॉड्यूल, पैकेज तथा सेवाएँ प्रबंधित करना;
- लॉग छाँटना, आर्टिफ़ैक्ट निकालना, और माँग पर डायग्नॉस्टिक्स या फ़ॉरेंसिक चलाना;
- `scp` / `sftp` / `rsync` के ज़रिए फ़ाइलें दोनों दिशाओं में ले जाना और सिंक करना, बैकअप, माइग्रेशन या प्रोविज़निंग के लिए;
- एक ही जगह से रूटेड डिवाइसों के पूरे बेड़े को चलाना, हर एक अपनी ही कुंजी से पहुँच योग्य।

चूँकि यह परियोजना **AI-अनुकूल** बनाई गई है (एक प्रलेखित कॉन्फ़िगरेशन फ़ाइल, रनटाइम में एक स्पष्ट
[env अनुबंध](patches/README.md), पूर्वानुमेय पथ और सादे-टेक्स्ट स्थिति), एक एजेंट बिना अनुमान लगाए पता लगा सकता है
कि इसका उपयोग कैसे करना है।

> **डिफ़ॉल्ट रूप से रूट, तो इसे रूट की तरह ही बरतें।** डिफ़ॉल्ट लॉगिन रूट के रूप में उतरता है, और आप कम-विशेषाधिकार वाले
> किसी खाते (`shell`, `system`) से भी लॉगिन कर सकते हैं (नीचे दी चेतावनी देखें)।
> जब आप किसी एजेंट को पहुँच सौंपें, तो उसे उसके अपने क्रेडेंशियल दें (आपकी निजी कुंजी नहीं) और बाइंड को उन्हीं नेटवर्कों तक
> सीमित रखें जिन पर आप भरोसा करते हैं (कोई VPN पता, या जब एजेंट डिवाइस पर ही चलता हो तो loopback, खुला इंटरनेट कभी नहीं)। उसकी पहुँच सीमित करनी हो तो उसे
> `shell` जैसे कम-विशेषाधिकार वाले खाते की ओर इंगित करें, जिसके लिए पासवर्ड लॉगिन चाहिए, अन्यथा पासवर्ड प्रमाणीकरण बंद रखें।
> कुंजी हटाने से नए लॉगिन रुक जाते हैं, और WebUI का **रोकें** हर खुला सत्र भी बंद कर देता है।

## इंस्टॉल

मॉड्यूल की zip को KernelSU, APatch या Magisk मैनेजर में फ़्लैश करें (या कमांड लाइन से
`ksud module install` / `apd module install` के साथ) और रीबूट करें, क्योंकि मैनेजर उसे तभी सक्रिय करता है। फिर उसका
**WebUI** खोलें, पोर्ट सेट करें और अपनी कुंजियाँ जोड़ें। Magisk का अपना कोई WebUI नहीं है: पेज को किसी ऐसे ऐप से खोलें
जो मॉड्यूल के WebUI होस्ट करता हो, जैसे KsuWebUIStandalone या WebUI X।

## सुरक्षा मॉडल

### सीक्रेट कहाँ रहते हैं: BFU बनाम AFU

`/data/adb` **डिवाइस-एन्क्रिप्टेड (DE)** स्टोरेज है: यह उपयोगकर्ता द्वारा फ़ोन अनलॉक करने से *पहले* डिक्रिप्ट हो
जाता है (Before First Unlock), इसलिए वहाँ जो कुछ भी है वह अनलॉक से पहले पढ़ा जा सकता है। `/data/misc_ce`
**क्रेडेंशियल-एन्क्रिप्टेड (CE)** है: Android इसे तब तक एन्क्रिप्टेड रखता है जब तक उपयोगकर्ता अनलॉक न कर दे
(After First Unlock)।

- **AFU मोड (डिफ़ॉल्ट, `START_IN_BFU=0`):** डेमॉन अनलॉक का इंतज़ार करता है और अपनी होस्ट कुंजी,
  `authorized_keys` तथा पासवर्ड हैश CE स्टोरेज से पढ़ता है। अधिकतम सुरक्षा, SSH तभी काम करता है जब डिवाइस बूट
  के बाद एक बार अनलॉक हो चुका हो।
- **BFU मोड (`START_IN_BFU=1`):** डेमॉन अनलॉक से पहले शुरू होता है ताकि आप जल्दी SSH कर सकें (उदाहरण के लिए,
  डिवाइस को दूर से अनलॉक करने के लिए)। तब उसके सीक्रेट DE स्टोरेज पर रहते हैं और अनलॉक से पहले पढ़े जा सकते
  हैं, यह एक सोच-समझकर लिया गया और प्रलेखित समझौता है। इसे तभी चालू करें जब आपको अनलॉक-पूर्व SSH चाहिए।

WebUI में मोड बदलने पर कुंजियाँ, पासवर्ड और होस्ट कुंजी दूसरे स्टोर में चले जाते हैं, इसलिए पीछे कुछ भी पठनीय नहीं छूटता।
यदि आप कॉन्फ़िग फ़ाइल हाथ से संपादित करते हैं, तो उन्हें स्वयं ले जाएँ।

हम जानबूझकर CE के ऊपर अपना एन्क्रिप्शन **नहीं** जोड़ते: यह पहले से ही उपयोगकर्ता के क्रेडेंशियल से एन्क्रिप्टेड है,
और ऊपर एक और सिफर की परत चढ़ाने के लिए एक कुंजी चाहिए होगी जिसे कहीं न कहीं रहना होगा (DE पर वह उजागर हो
जाएगी, उपयोगकर्ता के क्रेडेंशियल से उसे प्राप्त करना तो बस CE को दोबारा लागू करना है)। इससे सुरक्षा का झूठा एहसास
मिलेगा, असली सुरक्षा नहीं।

### पासवर्ड

पासवर्ड से लॉगिन **डिफ़ॉल्ट रूप से बंद** है, क्योंकि लॉगिन डिफ़ॉल्ट रूप से रूट होता है और कुंजियाँ कहीं ज़्यादा सुरक्षित हैं। जब आप
पासवर्ड सेट करते ही हैं, तो WebUI कम से कम 12 वर्ण माँगता है और केवल एक हैश संग्रहीत करता है, कभी भी सादा
टेक्स्ट नहीं।

## बिल्ड

सर्वर बाइनरी को **अपस्ट्रीम [mkj/dropbear](https://github.com/mkj/dropbear)** से एक छोटे, ऑडिट
करने योग्य पैच सेट के साथ बनाया जाता है (देखें [`patches/`](patches/)): एक तटस्थ/कॉन्फ़िगर करने योग्य पहचान
स्ट्रिंग, `authorized_keys` और पासवर्ड फ़ाइल के लिए कॉन्फ़िग-संचालित पथ, एक सत्र होम तथा लॉगिन-शेल
पैच, Android पर लॉगिन शेल के रूप में स्वीकृत `/system/bin/sh`, और `authorized_keys` के `command="..."` में
एस्केप किया गया उद्धरण-चिह्न, जो अब विकल्प-सूची को समाप्त नहीं करता। साथ ही: बंडल किए गए टूल का फ़ोल्डर, जो खुले डिस्क्रिप्टर के रूप में ऐसे सत्र को दिया जाता है जो root नहीं है और `/data/adb` में नहीं जा सकता। बाइनरी `scripts/build.sh` से स्थानीय रूप से दोबारा बिल्ड करके कमिट की जाती हैं, उनके sha256 के साथ
`module/bin/PROVENANCE.json` में, जिन्हें CI zip बनाने से पहले जाँचता है। देखें [`.github/workflows/`](.github/workflows/) और [`CONTRIBUTING.md`](CONTRIBUTING.md).

## वृद्धिशील अपडेट (VDLU)

VD Dropbear में **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** इंजन शामिल है (`module/vdlu/` में वेंडर किया गया): मॉड्यूल केवल बदली हुई फ़ाइलें लाकर खुद को अपडेट करता है (सामग्री-पते वाले ब्लॉब + एक हस्ताक्षरित `manifest.json`), पूरे `.zip` को दोबारा डाउनलोड करने के बजाय। **Hardened** प्रोफ़ाइल: ed25519 हस्ताक्षर अनिवार्य है और डाउनग्रेड अवरुद्ध हैं, पूरा `.zip` फ़ॉलबैक के रूप में मान्य रहता है।

- **डिफ़ॉल्ट रूप से चालू:** यह हस्ताक्षरित फ़ीड जाँचता है और जो बदला है उसे इंस्टॉल करता है, बूट पर (पृष्ठभूमि में, उसे कभी रोके बिना) और जब आप WebUI खोलते हैं। दोनों स्विच **अपडेट** टैब में हैं।
- **LIVE** (कोई रिबूट नहीं): फ़ाइलें अपनी जगह पर ही बदल दी जाती हैं। कोई फ़ीड पहुँच में न हो तो यह एक no-op है।
- **स्थिति** `/data/adb/vddropbear/vdlu/` में, मॉड्यूल के बाहर: सेटिंग्स और डाउनलोड रीफ़्लैश के बाद बने रहते हैं, अधूरा अपडेट नहीं।
- **WebUI:** प्रगति टोस्ट और रद्द करने की सुविधा वाला एक **अपडेट** पैनल, नेटवर्क नीति और मौन मोड के साथ।

## प्रलेखन

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/hi-Home)**: पूरा प्रलेखन, ऑनलाइन देखने योग्य।
- **[उपयोगकर्ता गाइड](https://github.com/VD171/VD-dropbear/wiki/hi-USER-GUIDE)**: इंस्टॉल, कुंजियाँ, पासवर्ड, कनेक्ट करना, फ़ाइल ट्रांसफ़र, BFU/AFU।
- **[कॉन्फ़िगरेशन](https://github.com/VD171/VD-dropbear/wiki/hi-CONFIGURATION)**: हर सेटिंग, डिफ़ॉल्ट मानों के साथ।
- **[आर्किटेक्चर](https://github.com/VD171/VD-dropbear/wiki/hi-ARCHITECTURE)** और **[फ़ाइल संरचना](https://github.com/VD171/VD-dropbear/wiki/hi-FILE-STRUCTURE)**: मॉड्यूल और डेमॉन कैसे काम करते हैं, और हर चीज़ कहाँ रहती है।
- **[AI एजेंट](https://github.com/VD171/VD-dropbear/wiki/hi-AI-AGENTS)**: SSH पर एक स्वायत्त एजेंट का सुरक्षित उपयोग।
- **[बिल्ड](https://github.com/VD171/VD-dropbear/wiki/hi-BUILDING)**: बिल्ड, और Android के crypt()/क्रॉस-कंपाइल की कहानी।
- **[योगदान](CONTRIBUTING.md)** और **[सुरक्षा](SECURITY.md)**।
- **[Changelog](CHANGELOG.md)** और **[आचार संहिता](CODE_OF_CONDUCT.md)**।

विकी का हर पेज ऊपर दिए स्विचर की हर भाषा में भी अनूदित है, वही स्रोत [`docs/`](docs/) के अंतर्गत रहते हैं।
<!-- /vd-docs -->

## यह भी देखें

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: वैश्विक डिवाइस फ़िंगरप्रिंट स्पूफिंग, प्रति-ऐप स्कोप और एक WebUI के साथ पूरे डिवाइस पर।
- **[VDBackup](https://github.com/VD171/VD-Backup)**: root के रूप में पूरा ऐप और डेटा बैकअप और रिस्टोर, पूरी तरह एक WebUI से संचालित।
- **[VDGoogle](https://github.com/VD171/VD-Google)**: आपकी Google सेवाएँ (RCS, Wallet, Play Integrity प्रमाणन), आपके डिवाइस पर root के ज़रिए पढ़ी जाती हैं।
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: सिंगल, बैच और स्प्लिट APKs के लिए एक सहज root साइडलोड इंस्टॉलर, जिसमें Play Protect वेरिफायर टॉगल और इंस्टॉल-सोर्स स्पूफिंग है।
- **[VDInfos](https://github.com/VD171/VD-Infos)**: एक डिवाइस मेथड डिबगर जो हर आइटम को उसे पढ़ सकने वाले हर मेथड से पढ़ता है और नतीजों को आमने-सामने रखकर उनकी तुलना करता है।
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: KernelSU, APatch और Magisk मॉड्यूल में एम्बेडेड एक फ्लैशलेस, वृद्धिशील सेल्फ-अपडेट इंजन।
- **[VDModules](https://github.com/VD171/VD-Modules)**: VD171 के Android इकोसिस्टम का घर और कैटलॉग।
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: Pixel `build.prop` फ़िंगरप्रिंट का एक डेटासेट ([@T3SL4](https://github.com/0x11DFE) का फ़ोर्क)।
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: एक छोटे Go CLI से Telegram को ऑब्जेक्ट स्टोर के रूप में उपयोग करें।

## संपर्क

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

## लाइसेंस

VD Dropbear का अपना कोड **Apache-2.0** है, देखें [LICENSE](LICENSE)। मॉड्यूल तीसरे पक्ष की बाइनरियाँ भी
बंडल करता है: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT-शैली), OpenSSH की `sftp-server` और
`scp` (BSD), और `rsync` (GPL-3.0), हर एक अपने स्वयं के लाइसेंस के अंतर्गत, देखें
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), जिसमें यह भी शामिल है कि हम rsync के लिए GPL का पालन कैसे
करते हैं। हमारा Apache-2.0 कोड अप्रभावित रहता है (GPL बाइनरी केवल समेकित है, लिंक नहीं)।

## ट्रेडमार्क

VD Dropbear एक स्वतंत्र, अनौपचारिक परियोजना है, जो किसी तीसरे पक्ष से संबद्ध या उसके द्वारा अनुमोदित नहीं है।
"Android", Google LLC का ट्रेडमार्क है। "SSH", SSH Communications Security का पंजीकृत ट्रेडमार्क है।
VD Dropbear पूरी तरह आपके डिवाइस पर चलता है।

## टैग

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **अपडेट के लिए चैनल से जुड़ें:** @Priv8_VD https://t.me/Priv8_VD
