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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · हिन्दी · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# फ़ाइल संरचना

## रिपॉज़िटरी में

```
VD-dropbear/
├── module/                # इंस्टॉल करने योग्य मॉड्यूल
│   ├── module.prop        # id, नाम, संस्करण
│   ├── service.sh         # बूट एंट्री (BFU/AFU स्टार्ट नीति)
│   ├── action.sh          # मैनेजर का Action बटन: डेमॉन शुरू करता है या उसकी स्थिति बताता है
│   ├── customize.sh       # इंस्टॉल के समय का सेटअप
│   ├── uninstall.sh       # हटाने पर डेमॉन को रोकता है
│   ├── sepolicy.rule      # SELinux नियम (किसी की ज़रूरत नहीं, प्रलेखित)
│   ├── update.json        # मैनेजर की अपडेट जाँच के लिए संस्करण जानकारी
│   ├── common/
│   │   ├── vddropbear.sh  # कोर लाइब्रेरी (कॉन्फ़िग, सीक्रेट स्टोर, डेमॉन, argv)
│   │   ├── vddb-webui.sh  # WebUI बैकएंड (वे कमांड जिन्हें पेज चलाता है)
│   │   └── config.default # शिप की गई डिफ़ॉल्ट कॉन्फ़िगरेशन (प्रलेखित)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # पेज का लॉजिक
│   │   ├── styles.css     # पेज की स्टाइल
│   │   ├── lang/          # इंटरफ़ेस के टेक्स्ट, हर भाषा की एक फ़ाइल
│   │   ├── vdlu-i18n/     # अपडेट पैनल के टेक्स्ट, हर भाषा की एक फ़ाइल
│   │   └── assets/        # लोगो
│   ├── bin/<abi>/         # कमिट की गई SSH बाइनरियाँ (CI पुनरुत्पादनीयता साबित करने के लिए दोबारा बिल्ड करता है)
│   ├── vdlu/              # अपडेटर इंजन, उसका सत्यापनकर्ता और विश्वसनीय कुंजी
│   ├── licenses/          # बंडल की गई बाइनरियों के लाइसेंस
│   ├── .vd/               # zip फ़्लैश करते समय चलने वाली अखंडता जाँच
│   └── META-INF/          # Magisk/KSU इंस्टॉलर स्टब
├── patches/               # अपस्ट्रीम Dropbear की तुलना में ऑडिट-योग्य पैच + localoptions.h
├── scripts/
│   ├── build.sh           # सभी ABIs के लिए डेमॉन बिल्ड करें
│   ├── build-bundles.sh   # सभी ABIs के लिए sftp-server, scp, rsync बिल्ड करें
│   ├── preflight.sh       # रिलीज़ से पहले पास होने वाली जाँचें
│   └── repack-baseline.sh # अपडेटर मैनिफ़ेस्ट को पैक और हस्ताक्षरित करता है
├── tools/
│   ├── webui-test.py      # WebUI के ब्राउज़र टेस्ट
│   ├── rollback-test.sh   # सेटिंग्स रोलबैक और बूट पर पुनः प्रयास के टेस्ट
│   └── screenshots/       # WebUI स्क्रीनशॉट जनरेटर
├── docs/                  # दस्तावेज़ीकरण (यह फ़ोल्डर) + प्रति-भाषा उपनिर्देशिकाएँ
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # CI द्वारा उपयोग की जाने वाली जाँचें और जनरेटर
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # पिन किया गया अपस्ट्रीम Dropbear टैग
```

## रनटाइम पर (डिवाइस पर, रिपॉज़िटरी में नहीं)

```
/data/adb/vddropbear/
├── config              # लाइव कॉन्फ़िगरेशन जिसे आप (या WebUI) संपादित करते हैं
├── config.good         # आखिरी कॉन्फ़िगरेशन जो शुरू हुआ
├── config.failed       # आखिरी कॉन्फ़िगरेशन जो अस्वीकृत हुआ, अलग रखा गया
├── bin/                # इस ABI के बंडल किए गए टूल की प्रतियाँ (हर शुरुआत पर जाँची जाती हैं)
├── state/daemon.log    # डेमॉन लॉग
├── vdlu/               # अपडेटर की सेटिंग्स और स्थिति
└── secret/             # सीक्रेट्स, केवल तभी जब START_IN_BFU=1 (डिवाइस-एन्क्रिप्टेड)

/data/misc_ce/0/vddropbear/
└── secret/             # डिफ़ॉल्ट रूप से सीक्रेट्स (क्रेडेंशियल-एन्क्रिप्टेड, केवल AFU)
    ├── hostkey_<type>  # होस्ट कुंजी
    ├── authorized_keys # सार्वजनिक कुंजियाँ
    └── passwd          # पासवर्ड हैश (PBKDF2)
```

रनटाइम कॉन्फ़िग और सीक्रेट को जानबूझकर तब भी रखा जाता है जब आप अनइंस्टॉल करते हैं, ताकि पुनः इंस्टॉल करने
पर आपकी सेटिंग्स और कुंजियाँ बनी रहें। इन्हें मिटाने के लिए, उन डायरेक्टरियों को हाथ से हटाएँ। डेमॉन का लॉग और अपडेटर की कार्य फ़ाइलें (डाउनलोड, रोलबैक की प्रतियाँ) हटा दी जाती हैं। अपडेटर की अपनी सेटिंग्स बनी रहती हैं। `bin/` में टूल की प्रतियाँ भी हटा दी जाती हैं।

<!-- doc-footer -->

---

> _यह दस्तावेज़ Claude (Anthropic) से तैयार किया गया है और इसे VD171 द्वारा अनुरक्षित किया जाता है। सुधार और संशोधन का स्वागत है, देखें [CONTRIBUTING.md](CONTRIBUTING.md)।_
