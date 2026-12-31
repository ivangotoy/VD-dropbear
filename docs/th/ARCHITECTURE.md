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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · ไทย · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# สถาปัตยกรรม

VD Dropbear เป็นโมดูล KernelSU / APatch / Magisk ที่รันเดมอน SSH ของ Dropbear เพียงหนึ่งตัวเท่านั้น
โดยถูกขับเคลื่อนด้วยการกำหนดค่าทั้งหมด ไม่มีส่วนใดของเซิร์ฟเวอร์ SSH ที่ถูกฮาร์ดโค้ดไว้กับอุปกรณ์เครื่องใดเครื่องหนึ่ง
ทุกอย่างที่เฉพาะเจาะจงคือการกำหนดค่าขณะรันไทม์หรือเป็นความลับ

## ส่วนประกอบ

- `module/common/vddropbear.sh`: ไลบรารีแกนหลัก: โหลดการกำหนดค่า (พร้อมค่าเริ่มต้นในตัวที่ปลอดภัย)
  ระบุที่เก็บความลับ รับประกันว่ามี host key สร้าง argument vector ของ Dropbear
  และจัดการเดมอนเพียงอินสแตนซ์เดียว (start / stop / status / restart)
- `module/service.sh`: จุดเริ่มต้นเมื่อบูต ทำตามนโยบายการเริ่ม BFU/AFU, ในโหมด AFU
  มันจะรอให้ที่เก็บแบบเข้ารหัสด้วยข้อมูลรับรองปลดล็อกโดยไม่ทำให้การบูตค้าง
- `module/action.sh`: ปุ่ม **Action** ของตัวจัดการ: เริ่มเดมอนหรือรายงานสถานะหากมันทำงานอยู่แล้ว มันไม่อ่าน stdin เลย
  และแยกเดมอนออกไปเป็นเซสชันของตัวเอง ดังนั้นตัวจัดการจึงไม่ค้าง
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: แบ็กเอนด์และหน้าของ WebUI
- `patches/`: แพตช์ขนาดเล็กที่ตรวจสอบได้ ซึ่งนำไปใช้กับ upstream Dropbear ขณะบิลด์
- `scripts/build.sh`, `scripts/build-bundles.sh`: การบิลด์ ส่วน `.github/workflows/release.yml` คือเวิร์กโฟลว์ที่สั่งรันด้วยมือ ซึ่งบิลด์ไบนารีใหม่ พิสูจน์ว่าตรงกับที่คอมมิตไว้ ซิป tree และเผยแพร่รีลีส นั่นคือรีลีสของ upstream ส่วนรีลีสของ fork นี้มาจาก `.forgejo/module-ci.sh` และ `.forgejo/module-ci.conf` เวิร์กโฟลว์ GitHub ไม่ทำงานที่นี่

## วงจรชีวิตของเดมอน (อินสแตนซ์เดียว)

`vddb_start` โหลดการกำหนดค่า รับประกันว่ามี host key อยู่ หยุด listener ใดก็ตามที่กำลังรันอยู่
จากนั้นจึงเรียกเดมอนขึ้นมาหนึ่งตัวและรอจนกว่ามันจะพร้อม ทุกเซสชันที่เปิดอยู่คือ fork ของ listener ที่มีชื่อโปรเซสเดียวกัน
จึงระบุ listener ด้วยไฟล์ pid ของมัน การเริ่มใหม่จะแทนที่เฉพาะ listener และเซสชันที่เปิดอยู่ยังคงอยู่ต่อไป ขณะที่ `vddb_stop_all`
(**หยุด** ของ WebUI หรือ `ENABLED=0`) จะปิดเซสชันเหล่านั้นด้วย
การกำหนดค่าที่ไม่เคยเริ่มสำเร็จและล้มเหลวจะถูกเริ่มอีกครั้งด้วยการตั้งค่าการเรียกใช้ของชุดล่าสุดที่ใช้งานได้ (`config.good`) ไม่ว่าจะเป็นตอนบูต จาก Action หรือจาก WebUI ไบนารีถูกส่งมาในชื่อ `vddropbear` ดังนั้นชื่อโปรเซสของมันจึงตรงกับ
`pgrep -x` พอดี (`mksh` ของ Android ไม่มี `exec -a`) มันถูกเรียกใช้ด้วย `setsid` เพื่อให้แยกออกจากกลุ่มโปรเซสของผู้เรียก:
นั่นคือสิ่งที่ทำให้ Action ของตัวจัดการไม่ถูกบล็อก

`setsid` ไม่เคยครอบคลุม cgroups และช่องว่างนั้นเป็นการถดถอยที่เกิดขึ้นจริง: ปุ่ม Action และ WebUI ทำงานอยู่ภายในแอปตัวจัดการ
ดังนั้นเดมอนที่เริ่มจากอันใดอันหนึ่งจึงรับสืบทอด freezer cgroup ของแอป (`/apps/uid_<uid>/pid_<pid>`) มา
`CachedAppOptimizer` ของ Android จะแช่แข็ง cgroup นั้นทันทีที่แคชแอป และเดมอนก็ถูกแช่แข็งไปด้วยทั้งที่ยังถือ listening
socket ของมันอยู่ การเชื่อมต่อ TCP ยังคงสำเร็จต่อไปเพราะ backlog อยู่ในเคอร์เนล แต่ไม่มีอะไรเรียก `accept()`
ไคลเอนต์จึงค้างอยู่ที่ "Connection established ... Local version string" โดยไม่มีข้อผิดพลาดที่ฝั่งใดเลย และ
`/proc/<pid>/wchan` อ่านค่าได้เป็น `do_freezer_trap` แทนที่จะเป็น `do_select` ตอนนี้ `vddb_escape_freezer`
จะย้ายเชลล์ที่ทำการ spawn ไปยัง root cgroup (ที่ freezer ไม่เคยแตะต้อง) ก่อน fork เพื่อให้เดมอนรับสืบทอดการออกนี้
มันเป็น no-op ตอนบูต (อยู่ที่ `/` อยู่แล้ว) และบนแพลตฟอร์มที่ไม่มี freezer อย่า "ทำให้ง่ายขึ้น" โดยเปลี่ยนการ spawn
กลับไปเป็น `setsid` เปล่า ๆ

การเริ่มทำงานตอนบูตที่ล้มเหลว หรือที่ปล่อยให้ที่อยู่ใน `LISTEN_ADDRESSES` ยังไม่ถูกผูก จะถูกลองใหม่ในเบื้องหลังโดยเว้นช่วงนานขึ้นเรื่อย ๆ จนกว่าทุกที่อยู่จะถูกผูกหรือมีคนสั่งหยุดเดมอน ที่อยู่ IPv6 จะไม่ถูกตรวจสอบ การเริ่มและการหยุดจะไม่ทับซ้อนกัน ล็อกเดียวจัดคิวให้การลองใหม่ตอนบูต ปุ่ม Action และ WebUI บันทึกของเดมอนจะถูกตัดให้เหลือเฉพาะส่วนล่าสุดเมื่อมีขนาดเกิน 1 MiB

## ที่เก็บความลับ (CE กับ DE, BFU กับ AFU)

การตั้งค่าไม่ใช่ความลับและอยู่บนที่เก็บแบบเข้ารหัสระดับอุปกรณ์ (`/data/adb/vddropbear`) ซึ่งอ่านได้ตอนบูต
ความลับ (host key, `authorized_keys`, แฮชรหัสผ่าน) โดยค่าเริ่มต้นจะอยู่บนที่เก็บแบบ **เข้ารหัสด้วยข้อมูลรับรอง**
(`/data/misc_ce/0/vddropbear`) ซึ่งจะปลดล็อกหลังจากผู้ใช้ยืนยันตัวตนแล้วเท่านั้น การเปิด `START_IN_BFU`
จะย้ายความลับไปยังที่เก็บแบบเข้ารหัสระดับอุปกรณ์ เพื่อให้เดมอนสามารถรันก่อนการปลดล็อกครั้งแรกได้
โดยแลกกับการที่ความลับเหล่านั้นอ่านได้เร็วขึ้น เมื่อ WebUI เปลี่ยนการตั้งค่านี้ มันจะย้ายความลับไปยังที่เก็บใหม่และลบสำเนาเก่า

## ชุดแพตช์

เซิร์ฟเวอร์ SSH ยังคงเป็น upstream Dropbear, การเปลี่ยนแปลงของเราเป็นแพตช์ที่ตรวจทานได้ไม่กี่รายการ (ดู
[patches/README.md](../../patches/README.md)):

- แบนเนอร์ระบุตัวตนที่เป็นกลางและกำหนดค่าได้ขณะรันไทม์;
- `authorized_keys` ที่อ่านจากเส้นทางที่กำหนดผ่านสภาพแวดล้อม (เพื่อให้คีย์อยู่ในที่เก็บความลับ);
- การยืนยันตัวตนด้วยรหัสผ่านโดยเทียบกับไฟล์แฮช PBKDF2 แทนที่จะเป็น `crypt()`/shadow ของระบบ ซึ่ง Android
  ไม่มี (ดู [BUILDING.md](BUILDING.md));
- แพตช์สำหรับโฮมของเซสชันและเชลล์เข้าสู่ระบบ เพื่อให้ `HOME_DIR` และ `LOGIN_SHELL` มีผลใช้งานจริง (bionic
  ไม่มี `/etc/passwd` ดังนั้นหากไม่มีแพตช์นี้ โฮมและเชลล์ของ root จะถูกกำหนดตายตัว);
- ยอมรับ `/system/bin/sh` เป็นเชลล์เข้าสู่ระบบบน Android ซึ่งไม่มี `/etc/shells`;
- `\"` ที่ escape ไว้ภายใน `command="..."` ของ `authorized_keys` ไม่ทำให้รายการตัวเลือกจบลงอีกต่อไป;
- โฟลเดอร์ของเครื่องมือที่รวมมา ซึ่งส่งเป็น descriptor ที่เปิดอยู่ให้เซสชันที่ไม่ใช่ root และเข้า `/data/adb` ไม่ได้

## WebUI

หน้าแบบสแตติกใน WebUI ของตัวจัดการ (KernelSU / APatch / WebUI-X) มันขับเคลื่อน
`module/common/vddb-webui.sh` ผ่านบริดจ์ `ksu.exec`: สถานะ, start/stop/restart, การอ่าน/เขียนการกำหนดค่า
และการจัดการคีย์และบัญชีรหัสผ่าน ข้อมูลข้ามบริดจ์ในรูปแบบ base64 หรือใส่เครื่องหมายคำพูดสำหรับเชลล์
ดังนั้นเชลล์จึงไม่เคยตีความมัน, แฮชรหัสผ่านถูกคำนวณในเบราว์เซอร์ด้วย WebCrypto
ดังนั้นรหัสผ่านแบบข้อความธรรมดาจึงไม่เคยออกจากหน้านี้

<!-- doc-footer -->

---

> _เอกสารนี้สร้างขึ้นด้วย Claude (Anthropic) และดูแลโดย VD171 ยินดีรับการแก้ไขและการปรับปรุง ดู [CONTRIBUTING.md](CONTRIBUTING.md)_
