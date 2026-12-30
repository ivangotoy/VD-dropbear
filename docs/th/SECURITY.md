<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Security policy.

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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · ไทย · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# นโยบายความปลอดภัย

## สิ่งหนึ่งที่ต้องเข้าใจ

VD Dropbear เริ่มเซิร์ฟเวอร์ SSH และ **การเข้าสู่ระบบจะได้ root shell โดยค่าเริ่มต้น**
ความปลอดภัยของอุปกรณ์ของคุณจึงเท่ากับความปลอดภัยของการกำหนดค่าและข้อมูลรับรองของเซิร์ฟเวอร์นี้ โปรด:

- **เลือกใช้คีย์สาธารณะมากกว่ารหัสผ่าน** การเข้าสู่ระบบด้วยรหัสผ่านปิดอยู่โดยค่าเริ่มต้น
- หากคุณจำเป็นต้องใช้รหัสผ่าน ให้ใช้รหัสผ่านที่แข็งแรง WebUI ขออย่างน้อย 12 อักขระและเก็บเฉพาะแฮชเท่านั้น
- **อย่าเปิดเผยพอร์ตสู่อินเทอร์เน็ตสาธารณะ** ให้ผูกกับที่อยู่ LAN หรือ VPN ที่เชื่อถือได้ ส่วน loopback
  เข้าถึงได้จากตัวอุปกรณ์เองเท่านั้น และทุกแอปบนอุปกรณ์เข้าถึงได้
- ทำความเข้าใจ **การแลกเปลี่ยนของ BFU**: การเปิดใช้งานการเริ่มก่อนปลดล็อกจะวาง host key และข้อมูลรับรอง
  ไว้บนที่เก็บแบบเข้ารหัสระดับอุปกรณ์ ซึ่งอ่านได้ก่อนปลดล็อกอุปกรณ์ ให้ปิดไว้เว้นแต่คุณต้องการ SSH
  ก่อนปลดล็อก
- ปิดการส่งต่อไว้เว้นแต่คุณต้องการใช้ (มันปิดอยู่โดยค่าเริ่มต้น)

## สิ่งที่ VD Dropbear ทำเพื่อช่วย

- แบนเนอร์ที่เป็นกลางซึ่งไม่บอกทั้งชื่อและเวอร์ชันของเซิร์ฟเวอร์ การแลกเปลี่ยนคีย์ยังคงบอกได้ว่าเป็น Dropbear
  ดังนั้นสิ่งที่ถูกซ่อนคือเวอร์ชัน ไม่ใช่ตัวซอฟต์แวร์
- ข้อมูลรับรองอยู่บนที่เก็บแบบเข้ารหัสด้วยข้อมูลรับรองโดยค่าเริ่มต้น (ถอดรหัสหลังจากที่คุณปลดล็อกแล้วเท่านั้น)
- SSH daemon ไม่เชื่อมต่อเครือข่ายออกไปเองแต่อย่างใด ไม่มีการเก็บข้อมูลการใช้งาน ไม่มีการวิเคราะห์ ส่วนตัวอัปเดตแบบเพิ่มทีละส่วน (VDLU) **เปิดอยู่โดยค่าเริ่มต้น**: เมื่อบูตและเมื่อเปิด WebUI มันจะดาวน์โหลดฟีดที่เซ็นแล้วจาก git.digtvbg.com และติดตั้งสิ่งที่เปลี่ยนแปลง หากต้องการหยุด ให้ปิดสวิตช์ทั้งสองในแท็บ **อัปเดต**

## เวอร์ชันที่รองรับ

การแก้ไขด้านความปลอดภัยจะมาในรุ่นล่าสุด ไบนารีของเซิร์ฟเวอร์ติดตาม upstream Dropbear;
รุ่นแก้ไขความปลอดภัยของ upstream จะถูกบิลด์ใหม่และคอมมิตด้วยมือ แล้วส่งมอบในรีลีสถัดไป

## การรายงานช่องโหว่

โปรดรายงานปัญหาด้านความปลอดภัยแบบส่วนตัว ไม่ใช่ในประเด็นปัญหาสาธารณะ:

- **อีเมล:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

ระบุเวอร์ชัน คำอธิบาย และ (ถ้าเป็นไปได้) วิธีการทำให้เกิดซ้ำ คุณจะได้รับการตอบรับ และเราจะประสานงาน
กำหนดเวลาสำหรับการแก้ไขและการเปิดเผยกับคุณ สำหรับช่องโหว่ใน Dropbear เอง
โปรดรายงานไปยัง upstream ที่ <https://matt.ucc.asn.au/dropbear/> ด้วย

<!-- doc-footer -->

---

> _เอกสารนี้สร้างขึ้นด้วย Claude (Anthropic) และดูแลโดย VD171 ยินดีรับการแก้ไขและการปรับปรุง ดู [CONTRIBUTING.md](CONTRIBUTING.md)_
