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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · ไทย · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# การมีส่วนร่วมกับ VD Dropbear

ขอบคุณที่สนใจ นี่คือโครงการขนาดเล็กที่ไวต่อความปลอดภัย (มันแจกสิทธิ์ root) ดังนั้นการเปลี่ยนแปลงต่าง ๆ
จึงถูกตรวจทานโดยคำนึงถึงสิ่งนั้น

## โครงสร้างของที่เก็บโค้ด

```
module/     โมดูล KernelSU / APatch / Magisk ที่ติดตั้งได้ (สคริปต์, WebUI, การกำหนดค่า, ตัวติดตั้ง)
patches/    ชุดแพตช์ที่ใช้กับ upstream Dropbear (การเปลี่ยนแปลงเดียวที่ทำกับเซิร์ฟเวอร์ SSH)
build/      ที่ที่สคริปต์แตกซอร์สของ upstream เพื่อบิลด์ (ไม่ได้คอมมิต)
scripts/    ตัวช่วยสำหรับการบิลด์และการดูแลรักษา
tools/      การทดสอบและเครื่องมือสำหรับนักพัฒนา
.github/    เวิร์กโฟลว์ CI และเทมเพลต issue/PR
docs/       เอกสาร (มิเรอร์ไปยังวิกิ)
```

## การบิลด์

ไบนารีถูกบิลด์จาก **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** บวกกับแพตช์ใน `patches/`
โดยคอมมิตไว้ใน `module/bin/` และ CI เพียงตรวจสอบเทียบกับ `module/bin/PROVENANCE.json` หากต้องการบิลด์ในเครื่อง
คุณต้องมี Android NDK:

```sh
scripts/build.sh            # ดึง upstream ที่ติดตามอยู่ ใช้แพตช์ แล้วบิลด์ครบทั้งสี่ ABI
```

ชุดแพตช์ถูกออกแบบให้มีขนาดน้อยที่สุดและตรวจสอบได้โดยเจตนา: สตริงระบุตัวตนที่เป็นกลาง/กำหนดค่าได้
เส้นทางที่ขับเคลื่อนด้วยการกำหนดค่าสำหรับ `authorized_keys` และไฟล์รหัสผ่าน แพตช์สำหรับโฮมของเซสชันและ
เชลล์เข้าสู่ระบบ การยอมรับ `/system/bin/sh` เป็นเชลล์เข้าสู่ระบบ และเครื่องหมายคำพูดที่ถูก escape
ในรายการตัวเลือกของ `authorized_keys` โปรดทำให้แพตช์ใหม่มีขนาดเล็ก มีเอกสารประกอบ และมีเหตุผลรองรับใน PR

## Pull request

- หนึ่งการเปลี่ยนแปลงเชิงตรรกะต่อหนึ่ง PR, อธิบายแรงจูงใจและผลกระทบด้านความปลอดภัย
- ให้เข้ากับสไตล์เชลล์ที่มีอยู่ (POSIX `sh` / Android `mksh`, ห้ามใช้ bashism)
- ทุกไฟล์มีแบนเนอร์ของโครงการพร้อมบรรทัด SPDX ให้เก็บไว้และคัดลอกไปยังไฟล์ใหม่ด้วย
- หากคุณแก้ไข WebUI หรือตรรกะการเริ่มทำงาน ให้รัน `python3 tools/webui-test.py` และ `sh tools/rollback-test.sh` แล้วเพิ่มกรณีทดสอบสำหรับสิ่งที่คุณแก้ไข
- อัปเดต [`CHANGELOG.md`](../../CHANGELOG.md) ภายใต้ `[Unreleased]` สำหรับการเปลี่ยนแปลงจริงที่ผู้ใช้มองเห็นได้
- การส่ง PR ถือว่าคุณยอมรับที่จะอนุญาตให้ใช้สิทธิ์การมีส่วนร่วมของคุณภายใต้สัญญาอนุญาต [Apache-2.0](../../LICENSE) ของโครงการ

## การแปล

README และเอกสารต่าง ๆ ได้รับการดูแลในหลายภาษา (`README.<lang>.md`) ภาษาอังกฤษคือแหล่งความจริงหลัก;
การแปลเป็นไปตามนั้น หากคุณปรับปรุงการแปลหรือเพิ่มภาษา ให้คงโครงสร้างและ anchor ของแต่ละส่วน
ให้เหมือนกับเวอร์ชันภาษาอังกฤษ

## การรายงานบั๊กและปัญหาด้านความปลอดภัย

ใช้เทมเพลตประเด็นปัญหาสำหรับบั๊กและคำขอฟีเจอร์ สำหรับสิ่งใดก็ตามที่อาจทำให้อุปกรณ์ตกอยู่ในความเสี่ยง
ให้ทำตาม [`SECURITY.md`](SECURITY.md) และรายงานแบบส่วนตัวแทนที่จะเปิดประเด็นปัญหาสาธารณะ

<!-- doc-footer -->

---

> _เอกสารนี้สร้างขึ้นด้วย Claude (Anthropic) และดูแลโดย VD171 ยินดีรับการแก้ไขและการปรับปรุง ดู [CONTRIBUTING.md](CONTRIBUTING.md)_
