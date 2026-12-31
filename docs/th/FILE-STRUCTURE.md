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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · ไทย · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# โครงสร้างไฟล์

## ในที่เก็บโค้ด

```
VD-dropbear/
├── module/                # โมดูลที่ติดตั้งได้
│   ├── module.prop        # id, ชื่อ, เวอร์ชัน
│   ├── service.sh         # จุดเริ่มต้นตอนบูต (นโยบายการเริ่ม BFU/AFU)
│   ├── action.sh          # ปุ่ม Action ของตัวจัดการ: เริ่มเดมอนหรือรายงานสถานะ
│   ├── customize.sh       # การตั้งค่าตอนติดตั้ง
│   ├── uninstall.sh       # หยุดเดมอนเมื่อถอนการติดตั้ง
│   ├── sepolicy.rule      # กฎ SELinux (ไม่จำเป็นต้องมี, มีเอกสารกำกับ)
│   ├── update.json        # ข้อมูลเวอร์ชันสำหรับการตรวจหาอัปเดตของตัวจัดการ
│   ├── common/
│   │   ├── vddropbear.sh  # ไลบรารีหลัก (คอนฟิก, ที่เก็บความลับ, เดมอน, argv)
│   │   ├── vddb-webui.sh  # แบ็กเอนด์ WebUI (คำสั่งที่หน้าเว็บเรียกใช้)
│   │   └── config.default # คอนฟิกเริ่มต้นที่มาพร้อม (มีเอกสารกำกับ)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # ลอจิกของหน้าเว็บ
│   │   ├── styles.css     # สไตล์ของหน้าเว็บ
│   │   ├── lang/          # ข้อความของอินเทอร์เฟซ, หนึ่งไฟล์ต่อภาษา
│   │   ├── vdlu-i18n/     # ข้อความของแผงอัปเดต, หนึ่งไฟล์ต่อภาษา
│   │   └── assets/        # โลโก้
│   ├── bin/<abi>/         # ไบนารี SSH ที่คอมมิตไว้ (CI บิลด์ใหม่เพื่อพิสูจน์ว่าทำซ้ำได้)
│   ├── vdlu/              # เอนจินตัวอัปเดต, ตัวตรวจสอบ และคีย์ที่เชื่อถือได้
│   ├── licenses/          # สัญญาอนุญาตของไบนารีที่รวมมา
│   ├── .vd/               # การตรวจสอบความสมบูรณ์ที่รันเมื่อแฟลช zip
│   └── META-INF/          # สตับตัวติดตั้ง Magisk/KSU
├── patches/               # แพตช์ที่ตรวจสอบได้เทียบกับ upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # บิลด์เดมอนสำหรับทุก ABI
│   ├── build-bundles.sh   # บิลด์ sftp-server, scp, rsync สำหรับทุก ABI
│   ├── preflight.sh       # การตรวจสอบที่ต้องผ่านก่อนออกรีลีส
│   └── repack-baseline.sh # แพ็กและเซ็นไฟล์ manifest ของตัวอัปเดต
├── tools/
│   ├── webui-test.py      # การทดสอบ WebUI ในเบราว์เซอร์
│   ├── rollback-test.sh   # การทดสอบการย้อนกลับการตั้งค่าและการลองใหม่ตอนบูต
│   └── screenshots/       # ตัวสร้างภาพหน้าจอของ WebUI
├── docs/                  # เอกสาร (โฟลเดอร์นี้) + ไดเรกทอรีย่อยต่อภาษา
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # การตรวจสอบและตัวสร้างที่ CI ใช้
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # แท็ก upstream Dropbear ที่ปักหมุดไว้
```

## ขณะรันไทม์ (บนอุปกรณ์ ไม่ใช่ในที่เก็บโค้ด)

```
/data/adb/vddropbear/
├── config              # คอนฟิกที่ใช้งานจริงซึ่งคุณ (หรือ WebUI) แก้ไข
├── config.good         # การกำหนดค่าล่าสุดที่เริ่มได้
├── config.failed       # การกำหนดค่าล่าสุดที่ถูกปฏิเสธ แยกเก็บไว้
├── bin/                # สำเนาของเครื่องมือที่รวมมาสำหรับ ABI นี้ (ตรวจสอบทุกครั้งที่เริ่ม)
├── state/daemon.log    # ล็อกของเดมอน
├── vdlu/               # การตั้งค่าและสถานะของตัวอัปเดต
└── secret/             # ความลับ เฉพาะเมื่อ START_IN_BFU=1 เท่านั้น (เข้ารหัสระดับอุปกรณ์)

/data/misc_ce/0/vddropbear/
└── secret/             # ความลับโดยค่าเริ่มต้น (เข้ารหัสด้วยข้อมูลรับรอง, AFU เท่านั้น)
    ├── hostkey_<type>  # host key
    ├── authorized_keys # คีย์สาธารณะ
    └── passwd          # แฮชรหัสผ่าน (PBKDF2)
```

การกำหนดค่าขณะรันไทม์และความลับจะถูกเก็บไว้โดยเจตนาเมื่อคุณถอนการติดตั้ง ดังนั้นการติดตั้งใหม่
จะคงการตั้งค่าและคีย์ของคุณไว้ หากต้องการล้างมัน ให้ลบไดเรกทอรีเหล่านั้นด้วยมือ บันทึกของเดมอนและไฟล์ทำงานของตัวอัปเดต (ไฟล์ที่ดาวน์โหลด สำเนาสำหรับย้อนกลับ) จะถูกลบ ส่วนการตั้งค่าของตัวอัปเดตเองจะยังอยู่ สำเนาเครื่องมือใน `bin/` จะถูกลบด้วย

<!-- doc-footer -->

---

> _เอกสารนี้สร้างขึ้นด้วย Claude (Anthropic) และดูแลโดย VD171 ยินดีรับการแก้ไขและการปรับปรุง ดู [CONTRIBUTING.md](CONTRIBUTING.md)_
