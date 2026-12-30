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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · Bahasa Indonesia · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Kebijakan Keamanan

## Satu hal yang perlu dipahami

VD Dropbear menjalankan server SSH, dan **sebuah login secara default mendapat shell root**. Karena itu,
keamanan perangkat Anda setara dengan keamanan konfigurasi dan kredensial server ini. Mohon:

- **Utamakan kunci publik daripada kata sandi.** Login kata sandi mati secara default.
- Jika Anda harus memakai kata sandi, gunakan yang kuat. WebUI meminta minimal 12 karakter dan hanya menyimpan hash.
- **Jangan paparkan port ke Internet publik.** Lakukan bind ke alamat LAN atau VPN tepercaya. Loopback hanya
  dapat dijangkau dari perangkat itu sendiri, dan di sana oleh setiap aplikasi.
- Pahami **kompromi BFU**: mengaktifkan mulai sebelum buka kunci menempatkan host key dan kredensial di
  penyimpanan terenkripsi perangkat, yang dapat dibaca sebelum perangkat dibuka kuncinya. Biarkan mati
  kecuali Anda memang perlu SSH sebelum buka kunci.
- Biarkan penerusan port mati kecuali Anda memerlukannya (mati secara default).

## Apa yang dilakukan VD Dropbear untuk membantu

- Banner netral yang tidak menyebut nama server maupun versinya. Pertukaran kunci tetap dapat mengungkap bahwa
  ini Dropbear, jadi yang disembunyikan adalah versinya, bukan perangkat lunaknya.
- Kredensial di penyimpanan terenkripsi kredensial secara default (didekripsi hanya setelah Anda membuka kunci).
- Daemon SSH tidak melakukan panggilan jaringannya sendiri, tanpa telemetri, tanpa analitik. Pembaru
  inkremental (VDLU) **aktif secara default**: saat boot dan saat WebUI dibuka, ia mengunduh feed-nya yang
  ditandatangani dari git.digtvbg.com dan memasang yang berubah. Matikan kedua sakelar di tab **Pembaruan** untuk
  menghentikannya.

## Versi yang didukung

Perbaikan keamanan masuk ke rilis terbaru. Biner server mengikuti Dropbear upstream, dan sebuah rilis
keamanan upstream dibangun ulang dan di-commit secara manual, lalu dikirim pada rilis berikutnya.

## Melaporkan kerentanan

Mohon laporkan masalah keamanan secara pribadi, bukan di issue publik:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Sertakan versi, deskripsi, dan (idealnya) langkah reproduksi. Anda akan menerima tanda terima, dan kami
akan menyelaraskan jadwal perbaikan dan pengungkapan bersama Anda. Untuk kerentanan di Dropbear itu
sendiri, mohon laporkan juga ke upstream di <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Dokumentasi ini dibuat dengan Claude (Anthropic) dan dikelola oleh VD171. Koreksi dan perbaikan dipersilakan, lihat [CONTRIBUTING.md](CONTRIBUTING.md)._
