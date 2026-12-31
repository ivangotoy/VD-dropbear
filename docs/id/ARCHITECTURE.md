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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · Bahasa Indonesia · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Arsitektur

VD Dropbear adalah modul KernelSU / APatch / Magisk yang menjalankan tepat satu daemon SSH Dropbear,
yang sepenuhnya dikendalikan oleh konfigurasi. Tidak ada bagian dari server SSH yang di-hardcode untuk
satu perangkat, semua yang spesifik berupa konfigurasi runtime atau sebuah rahasia.

## Bagian-bagian

- `module/common/vddropbear.sh`, pustaka inti: memuat konfigurasi (dengan default bawaan yang aman),
  menentukan penyimpanan rahasia, memastikan ada host key, menyusun vektor argumen Dropbear, dan mengelola
  satu instance daemon tunggal (start / stop / status / restart).
- `module/service.sh`: titik masuk boot. Mematuhi kebijakan start BFU/AFU, dalam mode AFU ia menunggu
  penyimpanan terenkripsi kredensial terbuka tanpa menahan proses boot.
- `module/action.sh`, tombol **Action** pada manajer: memulai daemon, atau melaporkan statusnya jika sudah berjalan. Ia tidak pernah
  membaca stdin dan melepaskan daemon ke sesinya sendiri, sehingga manajer tidak menggantung.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: backend dan halaman WebUI.
- `patches/`: patch kecil yang dapat diaudit, diterapkan ke Dropbear upstream saat build.
- `scripts/build.sh`, `scripts/build-bundles.sh`: proses build. `.github/workflows/release.yml`: sebuah dispatch manual yang membangun ulang biner, membuktikan bahwa hasilnya cocok dengan yang di-commit, mem-zip tree, dan mempublikasikan rilis. Itu rilis upstream; rilis fork ini berasal dari `.forgejo/module-ci.sh` dan `.forgejo/module-ci.conf`, workflow GitHub tidak berjalan di sini.

## Siklus hidup daemon (instance tunggal)

`vddb_start` memuat konfigurasi, memastikan ada host key, menghentikan listener yang sedang berjalan,
menelurkan satu daemon, dan menunggu sampai siap. Setiap sesi yang terbuka adalah fork dari listener dengan nama
proses yang sama, jadi listener dikenali lewat berkas pid-nya. Mulai ulang hanya mengganti listener dan sesi yang
terbuka tetap bertahan, sedangkan `vddb_stop_all` (**Hentikan** di WebUI, atau `ENABLED=0`) menutupnya juga.
Konfigurasi yang belum pernah berhasil dimulai dan gagal akan dimulai lagi dengan pengaturan peluncuran dari konfigurasi terakhir
yang berfungsi (`config.good`), sama saja saat boot, dari Action, maupun dari WebUI. Biner dikirim sebagai `vddropbear`, sehingga nama prosesnya cocok persis
dengan `pgrep -x` (`mksh` Android tidak punya `exec -a`). Ia dijalankan dengan `setsid` agar terlepas
dari grup proses pemanggil: itulah yang membuat tombol Action manajer tidak terblokir.

`setsid` tidak pernah mencakup cgroups, dan celah itu adalah regresi yang nyata: tombol Action dan
WebUI berjalan di dalam aplikasi manajer, sehingga daemon yang dimulai dari salah satunya mewarisi
freezer cgroup milik aplikasi (`/apps/uid_<uid>/pid_<pid>`). `CachedAppOptimizer` Android membekukan
cgroup itu begitu aplikasi di-cache, dan daemon ikut membeku bersamanya padahal masih memegang
listening socket-nya. Koneksi TCP tetap terjalin karena backlog hidup di kernel, tetapi tidak ada yang
memanggil `accept()`, sehingga klien menggantung di "Connection established ... Local version string"
tanpa error di kedua sisi, dan `/proc/<pid>/wchan` menunjukkan `do_freezer_trap` alih-alih
`do_select`. Kini `vddb_escape_freezer` memindahkan shell yang melakukan spawn ke cgroup root (yang
tidak pernah disentuh freezer) sebelum fork, sehingga daemon mewarisi jalan keluar itu. Ini no-op saat boot
(sudah di `/`) dan pada platform tanpa freezer, jangan "sederhanakan" spawn kembali menjadi `setsid`
telanjang.

Start saat boot yang gagal, atau yang menyisakan satu alamat `LISTEN_ADDRESSES` belum terikat, dicoba lagi di latar belakang, makin lama makin jarang, sampai semua alamat terikat atau seseorang menghentikan daemon. Alamat IPv6 tidak diperiksa. Start dan stop tidak pernah tumpang tindih: satu kunci mengantrekan percobaan ulang saat boot, tombol Action, dan WebUI. Log daemon dipangkas menjadi bagian terbarunya begitu melewati 1 MiB.

## Penyimpanan rahasia (CE vs DE, BFU vs AFU)

Pengaturan bukanlah rahasia dan berada di penyimpanan terenkripsi perangkat (`/data/adb/vddropbear`), yang
dapat dibaca saat boot. Rahasia (host key, `authorized_keys`, hash kata sandi) secara default berada
di penyimpanan **terenkripsi kredensial** (`/data/misc_ce/0/vddropbear`), yang baru terbuka setelah
pengguna terautentikasi. Mengaktifkan `START_IN_BFU` memindahkan rahasia ke penyimpanan terenkripsi perangkat
agar daemon dapat berjalan sebelum buka kunci pertama, dengan konsekuensi rahasia tersebut dapat dibaca lebih
awal. Saat WebUI mengubah pengaturan ini, ia memindahkan rahasia ke penyimpanan baru dan menghapus salinan lama.

## Kumpulan patch

Server SSH tetap Dropbear upstream, perubahan kami hanya beberapa patch yang dapat ditinjau (lihat
[patches/README.md](../../patches/README.md)):

- banner identitas yang netral dan dapat dikonfigurasi saat runtime;
- `authorized_keys` dibaca dari jalur yang diatur lewat environment (agar kunci berada di penyimpanan rahasia);
- autentikasi kata sandi terhadap berkas hash PBKDF2, bukan `crypt()`/shadow sistem yang tidak ada di
  Android (lihat [BUILDING.md](BUILDING.md));
- sebuah patch home sesi dan shell login agar `HOME_DIR` dan `LOGIN_SHELL` berlaku (bionic tidak punya
  `/etc/passwd`, jadi tanpa itu home dan shell root terpaku);
- `/system/bin/sh` diterima sebagai shell login di Android, yang tidak punya `/etc/shells`;
- `\"` yang di-escape di dalam `command="..."` pada `authorized_keys` tidak lagi mengakhiri daftar opsi;
- folder alat bawaan yang diserahkan sebagai deskriptor terbuka kepada sesi yang bukan root dan tidak bisa masuk ke `/data/adb`.

## WebUI

Sebuah halaman statis di WebUI manajer (KernelSU / APatch / WebUI-X). Ia menggerakkan
`module/common/vddb-webui.sh` melalui jembatan `ksu.exec`: status, start/stop/restart, baca/tulis
konfigurasi, serta pengelolaan kunci dan akun kata sandi. Data menyeberangi jembatan dalam bentuk
base64 atau dalam kutipan shell, sehingga shell tidak pernah menafsirkannya, hash kata sandi dihitung di browser dengan
WebCrypto, sehingga kata sandi teks-jelas tidak pernah keluar dari halaman.

<!-- doc-footer -->

---

> _Dokumentasi ini dibuat dengan Claude (Anthropic) dan dikelola oleh VD171. Koreksi dan perbaikan dipersilakan, lihat [CONTRIBUTING.md](CONTRIBUTING.md)._
