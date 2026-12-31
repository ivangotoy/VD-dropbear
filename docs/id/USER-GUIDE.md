<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · Bahasa Indonesia · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Panduan pengguna

VD Dropbear memberi perangkat ter-root Anda sebuah server SSH privat. Panduan ini membawa Anda dari
pemasangan hingga koneksi yang berfungsi, termasuk transfer berkas dan mode sebelum buka kunci pertama (BFU).

> **Sebuah login secara default adalah shell root penuh.** Utamakan kunci daripada kata sandi,
> lakukan bind hanya ke jaringan yang Anda percayai, dan jangan pernah memaparkan port ke Internet terbuka tanpa alasan.

## 1. Pasang

Flash zip modul di manajer **KernelSU**, **APatch** atau **Magisk** (atau dari shell dengan
`ksud module install` / `apd module install`) lalu reboot, karena saat itulah manajer mengaktifkan modul. Kemudian
buka **WebUI** modul tersebut. Magisk tidak punya WebUI sendiri: buka halamannya dengan aplikasi yang menampilkan
WebUI modul, seperti KsuWebUIStandalone atau WebUI X.

## 2. Tambahkan kunci (disarankan)

Di WebUI, pada **Kunci yang diizinkan**, tempel kunci publik Anda (`ssh-ed25519 AAAA... you@host`) dan tekan
**Tambah kunci**. Kunci adalah default dan cara masuk yang paling aman.

Untuk membuat kunci di komputer Anda, jika belum punya:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # tempelkan ini ke WebUI
```

## 3. Atau atur kata sandi

Login kata sandi mati secara default (login secara default adalah root, jadi kunci lebih diutamakan). Untuk
mengaktifkannya, nyalakan **Login kata sandi** di pengaturan, lalu pada **Akun kata sandi** atur kata
sandi untuk pengguna login. Hash dihitung di browser Anda dengan PBKDF2, kata sandinya sendiri tidak
pernah keluar dari halaman.

## 4. Pilih port dan tempat mendengarkan

Di tab **Pengaturan**, atur **Port** dan pilih bind-nya. Secara default VD Dropbear hanya mendengarkan di
**loopback**, yang tidak dapat dijangkau mesin lain. Untuk LAN atau VPN, tambahkan alamat perangkat di jaringan itu
ke **Ikatan tambahan**. Hindari
**Dengarkan di semua antarmuka** kecuali Anda memahami paparannya.

Tekan **Simpan & mulai ulang** untuk menerapkan. Sesi SSH yang terbuka tetap bertahan saat daemon dimulai ulang. Jika daemon tidak dapat
dimulai dengan port atau alamat baru, ia kembali mendengarkan di yang terakhir berfungsi, dengan opsi kata sandi dan penerusan yang lebih ketat
di antara yang lama dan yang baru, dan WebUI memberitahukannya.

## 5. Sambungkan

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` dan `rsync` disertakan, sehingga SFTP, `sshfs`, klien GUI, dan pencadangan semua
berfungsi lewat koneksi yang sama.

### Menghubungkan lewat USB (tanpa wifi, tanpa ADB)

Untuk transfer yang lebih cepat dan stabil tanpa jaringan sama sekali, jangkau daemon lewat kabel USB menggunakan **tethering USB**, tanpa ADB atau debugging USB:

1. Colok kabelnya, lalu di ponsel nyalakan **tethering USB** (Setelan -> Jaringan -> Hotspot dan tethering).
2. Ponsel masuk ke jaringan kecil khusus USB. Cari alamatnya dengan `ip addr`: versi Android lama selalu memakai
   `192.168.42.129`, versi yang lebih baru memilih alamat lain setiap kali.
3. Dengan tethering masih menyala, di langkah 4 di atas, tambahkan alamat itu ke kolom **Ikatan tambahan** (`LISTEN_ADDRESSES`) dan biarkan **semua antarmuka** mati, agar daemon hanya menjawab lewat kabel.

Lalu sambungkan ke alamat USB alih-alih yang nirkabel:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Ganti `192.168.42.129` dengan alamat yang ditampilkan perangkat Anda.


## 6. Sebelum buka kunci pertama (BFU)

Secara default daemon hanya mulai **setelah** Anda membuka kunci perangkat sekali (AFU), karena
rahasianya berada di penyimpanan terenkripsi kredensial. Perlindungan itu memerlukan PIN, pola, atau kata sandi
di layar kunci. Jika Anda butuh SSH **sebelum** buka kunci pertama
(misalnya untuk membuka kunci perangkat dari jarak jauh setelah reboot), nyalakan **Mulai sebelum buka kunci pertama (BFU)**. WebUI kemudian memindahkan kunci, kata sandi, dan host key ke penyimpanan terenkripsi perangkat, yang
dapat dibaca sebelum buka kunci: sebuah kompromi yang disengaja dan terdokumentasi. Mematikannya memindahkan semuanya kembali. Lihat [Model keamanan](../../README.id.md#model-keamanan) di README.

## 7. Mengendalikan daemon

- **WebUI:** **Mulai**, **Mulai ulang** (sesi yang terbuka tetap bertahan), **Hentikan** (menutupnya juga), dan status langsung (berjalan, PID, port, mode, fingerprint host key).
- **Tombol Action manajer:** memulai daemon, atau melaporkan statusnya jika sudah berjalan.
- Ia juga mulai otomatis saat boot (kecuali Anda menonaktifkannya).

## 8. Personalisasi antarmuka

Bagian **Antarmuka**, di bagian atas tab **Pengaturan**, menyesuaikan WebUI dengan Anda tanpa menyentuh daemon:

- **Bahasa.** Pilih dari 22 bahasa. Tata letak mengikuti aksara kanan-ke-kiri (Arab, Persia) secara
  otomatis.
- **Tema.** Beralih antara **Sistem** (mengikuti perangkat), **Gelap**, dan **Terang**.
- **Skala antarmuka.** Perbesar atau perkecil seluruh antarmuka agar sesuai dengan layar Anda.

Setiap pilihan disimpan di perangkat dan diterapkan saat Anda membuka WebUI berikutnya. Tidak ada satu
pun di antaranya yang mengubah cara daemon SSH berjalan.

## 9. Pembaruan

Modul memperbarui dirinya dari feed yang ditandatangani, dan ini **aktif secara default**: ia memeriksa dan memasang
saat boot dan saat Anda membuka WebUI. Tab **Pembaruan** memuat kedua sakelar, pemeriksaan manual, kebijakan
jaringan (apa saja, hanya Wi-Fi, hanya seluler), dan mode senyap. Lihat
[Konfigurasi](CONFIGURATION.md) untuk semua kunci.

## Pemecahan masalah

- **Tidak mau mulai.** Periksa `/data/adb/vddropbear/state/daemon.log`. Pastikan opsi **Aktif** menyala
  dan sebuah host key dapat dibuat. Jika alamat tempat ia mendengarkan belum ada saat boot, ia akan mulai sendiri begitu salah satunya muncul.
- **Kunci ditolak.** Pastikan baris kunci publik persis seperti yang ditawarkan klien Anda, dan bahwa
  nama penggunanya adalah `root`: login dengan kunci hanya berlaku untuk root.
- **Tidak bisa tersambung dari mesin lain.** Anda mungkin masih melakukan bind hanya ke loopback.
  Tambahkan alamat perangkat ke **Ikatan tambahan** lalu tekan **Simpan & mulai ulang**.
- **SFTP/scp gagal tetapi shell berfungsi.** Alat transfer berkas dibangun untuk Android 9 dan yang lebih baru. Alat ini juga berfungsi untuk `shell` dan `system`: sesi seperti itu dimulai di `/` dan memakai jalur lengkap. Status WebUI menampilkan ABI yang terdeteksi.

<!-- doc-footer -->

---

> _Dokumentasi ini dibuat dengan Claude (Anthropic) dan dikelola oleh VD171. Koreksi dan perbaikan dipersilakan, lihat [CONTRIBUTING.md](CONTRIBUTING.md)._
