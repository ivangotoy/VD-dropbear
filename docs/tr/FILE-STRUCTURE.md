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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · Türkçe · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Dosya yapısı

## Depoda

```
VD-dropbear/
├── module/                # kurulabilir modül
│   ├── module.prop        # id, ad, sürüm
│   ├── service.sh         # önyükleme giriş noktası (BFU/AFU başlatma politikası)
│   ├── action.sh          # yönetici Action: daemon'u başlat ya da durumunu bildir
│   ├── customize.sh       # kurulum anı ayarı
│   ├── uninstall.sh       # kaldırma sırasında daemon'u durdur
│   ├── sepolicy.rule      # SELinux kuralları (hiçbiri gerekmez, belgelenmiş)
│   ├── update.json        # yöneticinin güncelleme denetimi için sürüm bilgisi
│   ├── common/
│   │   ├── vddropbear.sh  # çekirdek kütüphane (config, sır deposu, daemon, argv)
│   │   ├── vddb-webui.sh  # WebUI arka ucu (sayfanın yürüttüğü komutlar)
│   │   └── config.default # pakette gelen varsayılan yapılandırma (belgelenmiş)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # sayfa mantığı
│   │   ├── styles.css     # sayfa stilleri
│   │   ├── lang/          # arayüz metinleri, dil başına bir dosya
│   │   ├── vdlu-i18n/     # Güncellemeler panelinin metinleri, dil başına bir dosya
│   │   └── assets/        # logolar
│   ├── bin/<abi>/         # commit edilmiş SSH ikilileri (CI, yeniden üretilebilirliği kanıtlamak için yeniden derler)
│   ├── vdlu/              # güncelleyici motoru, doğrulayıcısı ve güvenilen anahtarı
│   ├── licenses/          # paketlenen ikili dosyaların lisansları
│   ├── .vd/               # zip flash'lanırken çalışan bütünlük denetimi
│   └── META-INF/          # Magisk/KSU yükleyici stub'ı
├── patches/               # upstream Dropbear'a karşı denetlenebilir yamalar + localoptions.h
├── scripts/
│   ├── build.sh           # daemon'u tüm ABI'ler için derle
│   ├── build-bundles.sh   # sftp-server, scp, rsync'i tüm ABI'ler için derle
│   ├── preflight.sh       # sürümden önce geçilmesi gereken denetimler
│   └── repack-baseline.sh # güncelleyici manifestini paketler ve imzalar
├── tools/
│   ├── webui-test.py      # WebUI'nin tarayıcı testleri
│   ├── rollback-test.sh   # ayarların geri alınması ve önyüklemede yeniden deneme testleri
│   └── screenshots/       # WebUI ekran görüntüsü üreticisi
├── docs/                  # belgeler (bu klasör) + dile göre alt dizinler
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # CI'nin kullandığı denetimler ve üreticiler
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # sabitlenmiş upstream Dropbear etiketi
```

## Çalışma zamanında (cihazda, depoda değil)

```
/data/adb/vddropbear/
├── config              # sizin (ya da WebUI'nin) düzenlediği canlı yapılandırma
├── config.good         # başlayan son yapılandırma
├── config.failed       # reddedilen son yapılandırma, kenara ayrılmış
├── bin/                # bu ABI için paketlenen araçların kopyaları (her başlatmada denetlenir)
├── state/daemon.log    # daemon günlüğü
├── vdlu/               # güncelleyicinin ayarları ve durumu
└── secret/             # sırlar, YALNIZCA START_IN_BFU=1 olduğunda (cihaz şifrelemeli)

/data/misc_ce/0/vddropbear/
└── secret/             # varsayılan olarak sırlar (kimlik bilgisi şifrelemeli, yalnızca AFU)
    ├── hostkey_<type>  # host key
    ├── authorized_keys # açık anahtarlar
    └── passwd          # parola özetleri (PBKDF2)
```

Çalışma zamanı yapılandırması ve sırlar, kaldırdığınızda bilinçli olarak korunur, böylece yeniden
kurulum ayarlarınızı ve anahtarlarınızı saklar. Bunları silmek için o dizinleri elle kaldırın. Daemon günlüğü ve güncelleyicinin çalışma dosyaları (indirilenler, geri alma kopyaları) kaldırılır. Güncelleyicinin kendi ayarları kalır. `bin/` içindeki araç kopyaları da kaldırılır.

<!-- doc-footer -->

---

> _Bu belgeler Claude (Anthropic) ile oluşturulmuş olup VD171 tarafından yürütülmektedir. Düzeltmeler ve iyileştirmeler memnuniyetle karşılanır, bkz. [CONTRIBUTING.md](CONTRIBUTING.md)._
