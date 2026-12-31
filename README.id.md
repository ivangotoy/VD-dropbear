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
  <a href="https://github.com/VD171/VD-dropbear/wiki/id-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/id-USER-GUIDE">Panduan pengguna</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/id-CONFIGURATION">Konfigurasi</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/id-ARCHITECTURE">Arsitektur</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/id-AI-AGENTS">Agen AI</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · Bahasa Indonesia · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

Sebuah **server SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) yang mandiri dan sepenuhnya dapat dikonfigurasi**,
dikemas sebagai modul KernelSU / APatch / Magisk. Ia berjalan sendiri dan tidak bergantung pada modul lain.

> ⚠️ **Sebuah login secara default memberikan shell ROOT penuh.** Perlakukan ini seperti
> kunci perangkat Anda: utamakan kunci publik daripada kata sandi, dan jauhkan port dari Internet publik.

## Tangkapan layar

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Mengapa

Cara bawaan Android untuk mendapatkan shell di ponsel Anda sendiri adalah ADB (USB debugging), dan
mengaktifkannya bersifat invasif serta membuka diri. `adb_enabled` dan `development_settings_enabled`
adalah pengaturan yang dapat dibaca oleh siapa saja: aplikasi, SDK, atau pustaka anti-penipuan / RASP
apa pun bisa membacanya, koneksinya tercatat, dan tidak ada cara resmi untuk menyembunyikan bahwa ADB
sedang, atau pernah, diaktifkan. Keterpaparan itu mengikuti Anda bahkan di ponsel stok yang tidak di-root:
untuk mendapatkan shell, Anda harus mengumumkannya.

VD Dropbear adalah alternatif yang privat. Pada perangkat yang di-root, ia memberi Anda server SSH yang
sesungguhnya: shell root, SFTP, dan rsync melalui jaringan, tanpa jejak `adb_enabled`, tanpa flag
USB-debugging, banner yang menyembunyikan versi, dan kredensial yang Anda kendalikan. Akses Anda
tetap milik Anda, bukan sebuah flag "saya sedang di-debug" yang dapat dibaca secara global oleh apa pun di perangkat.

## Fitur

- **Satu daemon, selalu.** Ia mulai saat boot dan dari tombol **Action** di manajer, dan Anda dapat
  **memulai / menghentikan / memulai ulang** daemon dari WebUI kapan saja, tidak pernah lebih dari satu instance.
- **Semuanya dapat dikonfigurasi** dari WebUI (atau `/data/adb/vddropbear/config`):
  - port, dan bind ke loopback / semua / IPv4 / IPv6 / alamat tertentu
  - **mulai sebelum buka kunci pertama (BFU) atau hanya setelahnya (AFU)**, satu sakelar saja
  - autentikasi dengan kunci publik dan/atau kata sandi, jumlah maksimal percobaan autentikasi
  - shell login, `HOME`, environment tambahan
  - batas waktu idle, keepalive, jendela terima
  - penerusan port lokal / jarak jauh dan port gateway (semua **nonaktif** secara default)
  - tipe host key (ed25519 / ecdsa)
- **Banner versi tersembunyi.** Protokol SSH mewajibkan adanya *sebuah* banner, jadi ia tidak bisa
  dihapus, tetapi VD Dropbear menggantinya dengan yang tidak menyebut nama server maupun versinya. Pertukaran
  kunci tetap dapat mengungkap bahwa ini Dropbear, jadi yang disembunyikan adalah versinya, bukan perangkat lunaknya.
- **Rahasia disimpan secara bijak** (lihat [Model keamanan](#model-keamanan)).
- **Bawa kredensial Anda sendiri.** Tambahkan kunci yang diizinkan dan akun berkata sandi. Sebuah
  login berjalan sebagai akun yang Anda gunakan untuk autentikasi: **root** secara default, atau, dengan kata sandi,
  akun Android dengan hak lebih rendah (`shell`, `system`). Login dengan kunci hanya berlaku untuk root. WebUI
  meminta kata sandi minimal 12 karakter dan tidak pernah menyimpannya dalam teks biasa.
- **Transfer dan sinkronisasi berkas bawaan.** Paket ini menyertakan `sftp-server`, `scp`, dan `rsync`,
  sehingga SFTP, sshfs, klien GUI, dan pencadangan semuanya bekerja melalui koneksi yang sama.
- **SSH lewat USB, tanpa ADB.** Nyalakan tethering USB dan ikat daemon ke alamat USB: sesi yang sama lewat kabel, lebih cepat dan stabil daripada wifi untuk transfer besar.
- **Setiap perangkat dan emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Daemon dibangun untuk Android 7.0 dan yang lebih baru, alat transfer berkas untuk Android 9.
- **WebUI yang dilokalkan dan dapat diubah temanya.** Antarmukanya berbicara 22 bahasa (mengenali
  aksara kanan-ke-kiri untuk bahasa Arab dan Persia), dengan tema **Sistem / Gelap / Terang** dan
  skala antarmuka yang dapat disesuaikan. Setiap pilihan diingat di perangkat, semuanya di bagian **Antarmuka** pada tab **Pengaturan**.

## Agen AI

Sebuah endpoint SSH yang selalu siap mengubah ponsel Anda menjadi sesuatu yang **dapat dioperasikan
langsung oleh agen AI otonom**. Agen apa pun yang bisa menjalankan shell atau koneksi SSH (Claude Code,
aider, skrip LLM-in-the-loop, otomasi buatan Anda sendiri) mendapatkan sesi root sungguhan di perangkat,
melalui jaringan, tanpa tether USB dan tanpa satu pun flag debug ADB yang membuka diri. Agen melihat
shell mirip Linux yang normal dan dapat:

- membaca dan menyunting berkas, mengubah pengaturan, serta mengelola modul, paket, dan layanan;
- menyaring log, mengambil artefak, dan menjalankan diagnostik atau forensik sesuai permintaan;
- memindahkan dan menyinkronkan berkas dua arah melalui `scp` / `sftp` / `rsync`, untuk pencadangan, migrasi, atau provisioning;
- menggerakkan seluruh armada perangkat yang di-root dari satu tempat, masing-masing dapat dijangkau dengan kuncinya sendiri.

Karena proyek ini dibangun agar **ramah AI** (berkas konfigurasi yang terdokumentasi, sebuah
[kontrak environment](patches/README.md) runtime yang eksplisit, jalur yang dapat diprediksi, dan status
teks-biasa), sebuah agen dapat menemukan cara memakainya tanpa menebak-nebak.

> **Root secara default, jadi perlakukan seperti root.** Sebuah login default masuk sebagai root, dan Anda
> juga bisa masuk sebagai akun dengan hak lebih rendah (`shell`, `system`), lihat peringatan di bawah.
> Ketika Anda menyerahkan akses kepada sebuah agen, berikan kredensialnya sendiri (bukan kunci pribadi
> Anda) dan batasi bind ke jaringan yang Anda percayai (alamat VPN, atau loopback jika
> agen berjalan di perangkat itu sendiri, jangan pernah internet terbuka).
> Untuk membatasi jangkauannya, arahkan ke akun dengan hak lebih rendah seperti `shell`, yang memerlukan
> login kata sandi, jika tidak, biarkan autentikasi kata sandi tetap nonaktif. Menghapus kunci memblokir
> login baru, dan **Hentikan** di WebUI juga menutup semua sesi yang terbuka.

## Instalasi

Flash zip modul di manajer KernelSU, APatch, atau Magisk (atau dari baris perintah dengan
`ksud module install` / `apd module install`) lalu reboot, karena saat itulah manajer mengaktifkan modul. Kemudian buka **WebUI**-nya,
atur port dan tambahkan kunci Anda. Magisk tidak punya WebUI sendiri: buka halamannya dengan aplikasi yang
menampilkan WebUI modul, seperti KsuWebUIStandalone atau WebUI X.

## Model keamanan

### Di mana rahasia berada: BFU vs AFU

`/data/adb` adalah penyimpanan **terenkripsi perangkat (DE)**: ia didekripsi *sebelum* pengguna membuka kunci
ponsel (Before First Unlock), jadi apa pun di sana dapat dibaca sebelum buka kunci. `/data/misc_ce` adalah
**terenkripsi kredensial (CE)**: Android menjaganya tetap terenkripsi sampai pengguna membuka kunci (After First Unlock).

- **Mode AFU (default, `START_IN_BFU=0`):** daemon menunggu perangkat dibuka kuncinya dan membaca host key-nya,
  `authorized_keys`, serta hash kata sandi dari penyimpanan CE. Perlindungan maksimal, SSH hanya bekerja
  setelah perangkat dibuka kuncinya sekali sejak boot.
- **Mode BFU (`START_IN_BFU=1`):** daemon mulai sebelum buka kunci sehingga Anda bisa SSH masuk lebih awal
  (misalnya, untuk membuka kunci perangkat dari jarak jauh). Rahasianya lalu berada di penyimpanan DE dan
  dapat dibaca sebelum buka kunci, sebuah kompromi yang disengaja dan terdokumentasi. Aktifkan hanya jika Anda
  butuh SSH sebelum buka kunci.

Mengganti mode di WebUI memindahkan kunci, kata sandi, dan host key ke penyimpanan yang lain, sehingga tidak ada yang tertinggal dalam keadaan terbaca. Jika Anda menyunting berkas konfigurasi secara manual, pindahkan sendiri semuanya.

Kami sengaja **tidak** menambahkan enkripsi kami sendiri di atas CE: ia sudah terenkripsi dengan
kredensial pengguna, dan melapisi cipher lain akan membutuhkan kunci yang harus disimpan di suatu tempat
(di DE ia akan terbuka, menurunkannya dari kredensial pengguna hanya mengimplementasikan ulang CE). Itu
hanya akan memberi rasa aman yang palsu, bukan perlindungan yang sebenarnya.

### Kata sandi

Login dengan kata sandi **nonaktif secara default**, karena sebuah login secara default adalah root dan kunci jauh lebih
aman. Ketika Anda memang mengatur kata sandi, WebUI meminta minimal 12 karakter dan hanya menyimpan hash,
tidak pernah teks biasa.

## Build

Biner server dibangun dari **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** dengan
seperangkat patch kecil yang dapat diaudit (lihat [`patches/`](patches/)): string identitas yang
netral/dapat dikonfigurasi, jalur yang digerakkan konfigurasi untuk `authorized_keys` dan berkas kata
sandi, sebuah patch home sesi dan shell login, `/system/bin/sh` yang diterima sebagai shell login di Android,
serta tanda kutip yang di-escape dalam `command="..."` di `authorized_keys` yang tidak lagi mengakhiri daftar
opsi. Selain itu: folder alat bawaan yang diserahkan sebagai deskriptor terbuka kepada sesi yang bukan root dan tidak bisa masuk ke `/data/adb`. Biner dibangun ulang secara lokal dengan `scripts/build.sh`
dan di-commit beserta sha256-nya di `module/bin/PROVENANCE.json`, yang diperiksa CI sebelum menyusun zip. Lihat [`.github/workflows/`](.github/workflows/) dan
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Pembaruan inkremental (VDLU)

VD Dropbear menyertakan mesin **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (tertanam di `module/vdlu/`): modul memperbarui dirinya sendiri dengan hanya mengambil berkas yang berubah (blob beralamat konten + `manifest.json` bertanda tangan), alih-alih mengunduh ulang seluruh `.zip`. Profil **Hardened**: tanda tangan ed25519 wajib dan downgrade diblokir, `.zip` penuh tetap valid sebagai cadangan.

- **Aktif secara default:** mesin ini memeriksa feed yang ditandatangani dan memasang yang berubah, saat boot (di latar, tidak pernah menghambatnya) dan saat Anda membuka WebUI. Kedua sakelarnya ada di tab **Pembaruan**.
- **LIVE** (tanpa reboot): berkas diganti di tempat. No-op bila tidak ada feed yang terjangkau.
- **Status** di `/data/adb/vddropbear/vdlu/`, di luar modul: pengaturan dan unduhan bertahan dari reflash, pembaruan yang sedang berjalan tidak.
- **WebUI:** panel **Pembaruan** dengan toast kemajuan dan batal, kebijakan jaringan, dan mode senyap.

## Dokumentasi

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/id-Home)**: dokumentasi lengkap, dapat dibaca online.
- **[Panduan pengguna](https://github.com/VD171/VD-dropbear/wiki/id-USER-GUIDE)**: instalasi, kunci, kata sandi, menghubungkan, transfer berkas, BFU/AFU.
- **[Konfigurasi](https://github.com/VD171/VD-dropbear/wiki/id-CONFIGURATION)**: setiap pengaturan, beserta nilai default-nya.
- **[Arsitektur](https://github.com/VD171/VD-dropbear/wiki/id-ARCHITECTURE)** dan **[Struktur berkas](https://github.com/VD171/VD-dropbear/wiki/id-FILE-STRUCTURE)**: cara kerja modul dan daemon, serta lokasi setiap berkas.
- **[Agen AI](https://github.com/VD171/VD-dropbear/wiki/id-AI-AGENTS)**: menggunakan agen otonom melalui SSH, dengan aman.
- **[Build](https://github.com/VD171/VD-dropbear/wiki/id-BUILDING)**: proses build, dan kisah crypt()/kompilasi silang di Android.
- **[Berkontribusi](CONTRIBUTING.md)** dan **[Keamanan](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** dan **[Pedoman Perilaku](CODE_OF_CONDUCT.md)**.

Setiap halaman wiki juga diterjemahkan ke setiap bahasa pada pengalih di atas, sumber yang sama berada di bawah [`docs/`](docs/).
<!-- /vd-docs -->

## Lihat juga

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: pemalsuan sidik jari perangkat global, seluruh perangkat dengan cakupan per-aplikasi dan sebuah WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: pencadangan dan pemulihan penuh aplikasi dan data sebagai root, dikendalikan sepenuhnya dari sebuah WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: layanan Google Anda (RCS, Wallet, atestasi Play Integrity), dibaca di perangkat melalui root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: penginstal sideload root yang mulus untuk APK tunggal, massal, dan split, dengan sakelar verifier Play Protect dan pemalsuan sumber pemasangan.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: debugger metode perangkat yang membaca setiap item melalui semua metode yang bisa membacanya lalu membandingkannya secara berdampingan.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: mesin pembaruan mandiri inkremental tanpa flash yang disematkan ke dalam modul KernelSU, APatch, dan Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: rumah dan katalog ekosistem Android VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: kumpulan data sidik jari `build.prop` Pixel (fork dari [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: gunakan Telegram sebagai penyimpanan objek dari sebuah Go CLI mungil.

## Kontak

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

## Lisensi

Kode milik VD Dropbear sendiri adalah **Apache-2.0**, lihat [LICENSE](LICENSE). Modul ini juga
menyertakan biner pihak ketiga: [Dropbear](https://matt.ucc.asn.au/dropbear/) (gaya MIT), `sftp-server`
dan `scp` dari OpenSSH (BSD), serta `rsync` (GPL-3.0), masing-masing di bawah lisensinya sendiri, lihat
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), termasuk bagaimana kami mematuhi GPL untuk rsync. Kode
Apache-2.0 kami tidak terpengaruh (biner GPL hanya diagregasi, bukan di-link).

## Merek dagang

VD Dropbear adalah proyek independen dan tidak resmi, tidak berafiliasi dengan atau didukung oleh pihak
ketiga mana pun. "Android" adalah merek dagang Google LLC. "SSH" adalah merek dagang terdaftar SSH
Communications Security. VD Dropbear berjalan sepenuhnya di perangkat Anda.

## Tag

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Gabung ke channel untuk pembaruan:** @Priv8_VD https://t.me/Priv8_VD
