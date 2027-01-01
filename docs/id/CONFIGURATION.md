<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Configuration reference.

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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · Bahasa Indonesia · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Konfigurasi

Pengaturan berada di `/data/adb/vddropbear/config` (awalnya disalin dari `module/common/config.default` saat
instalasi). **WebUI** menyunting berkas ini untuk Anda, Anda juga dapat menyuntingnya secara manual.
Berkas ini di-source sebagai shell, jadi gunakan `KEY=value` tanpa spasi di sekitar `=`, dan beri tanda kutip
pada nilai yang mengandung spasi atau `;`. Pengaturan
bukan rahasia dan berada di penyimpanan terenkripsi perangkat, rahasia (host key, kunci yang diizinkan, hash kata
sandi) berada di penyimpanan rahasia, tidak pernah di sini.

Terapkan perubahan dengan memulai ulang daemon (**Simpan & mulai ulang** di WebUI melakukan ini). Konfigurasi terakhir
yang benar-benar berhasil dimulai disimpan di `config.good`: ketika yang baru tidak dapat dimulai, port, bind, jendela terima,
tipe host key, dan `START_IN_BFU` dikembalikan dari sana. Nilai itu bisa lebih
luas daripada yang baru, jadi izin login atau penerusan saat itu tetap aktif hanya jika kedua konfigurasi memberikannya.

## Umum

| Kunci | Default | Makna |
|-----|---------|---------|
| `ENABLED` | `1` | Mengizinkan daemon berjalan. `0` memblokir setiap upaya memulai (boot, Action, WebUI), dan menerapkannya menghentikan daemon yang berjalan beserta sesinya. |
| `START_IN_BFU` | `0` | `0`: mulai hanya setelah buka kunci pertama (AFU), rahasia tetap di penyimpanan terenkripsi kredensial (CE). `1`: mulai juga sebelum buka kunci pertama (BFU), rahasia berada di penyimpanan terenkripsi perangkat (DE), dapat dibaca sebelum buka kunci. Mengubahnya di WebUI memindahkan rahasia, penyuntingan manual tidak. |
| `PORT` | `2222` | Port pendengaran default (port per-bind dapat menggantikannya di `LISTEN_ADDRESSES`). |

## Pendengaran / bind (dapat digabung)

Kombinasi apa pun diperbolehkan, bind yang dipilih digabungkan. Jika Anda mengosongkan semuanya, VD
Dropbear melakukan bind ke loopback alih-alih setiap antarmuka.

| Kunci | Default | Makna |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Dengarkan di `127.0.0.1` / `::1`. Jika hanya ini yang aktif, tidak ada mesin lain yang dapat terhubung, tetapi setiap aplikasi di perangkat tetap bisa. |
| `LISTEN_ALL` | `0` | Dengarkan di setiap antarmuka (`0.0.0.0` / `::`), memaparkan perangkat. |
| `LISTEN_IPV4` | `1` | Sertakan bind IPv4. |
| `LISTEN_IPV6` | `1` | Sertakan bind IPv6. |
| `LISTEN_ADDRESSES` | `""` | Bind spesifik tambahan, dipisah koma: `addr` (memakai `PORT`) atau `addr:port`, IPv4 atau IPv6. |

Saat boot, alamat yang belum ada (misalnya Wi-Fi masih menyambung) diikat oleh daemon sendiri begitu alamat itu muncul, baik daemon sedang menunggunya untuk mulai maupun sudah berjalan di alamat lainnya. Setelah dimulai secara manual, status menampilkan alamat yang tidak bisa didengarkannya: mulai ulang daemon setelah alamat itu ada. Hanya alamat IPv4 yang diperiksa: selama daemon berjalan di alamat lain, alamat IPv6 yang belum ada tidak ditampilkan dan tidak dicoba lagi.

> **SSH lewat USB (tanpa wifi, tanpa ADB).** Nyalakan **tethering USB** ponsel dan tambahkan alamat USB-nya (lihat dengan `ip addr`, versi Android yang lebih baru mengubahnya) ke `LISTEN_ADDRESSES`, dengan `LISTEN_ALL` mati. Daemon lalu hanya bisa dijangkau lewat kabel, yang biasanya lebih cepat dan stabil daripada nirkabel untuk transfer besar. Alamat itu di-bind saat daemon mulai, jadi nyalakan tethering lebih dulu, lalu tekan **Simpan & mulai ulang**.

## Identitas

| Kunci | Default | Makna |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Gunakan `IDENT_STRING` bila nilainya valid. Dalam semua kasus lain banner-nya netral (`SSH-2.0-ssh`), `0` tidak pernah mengungkap versi. |
| `IDENT_STRING` | `""` | Identitas khusus: `SSH-2.0-` ditambah sebuah nama, kurang dari 64 karakter, tanpa spasi atau `-` lagi. Kosong atau tidak valid berarti memakai default netral. |

## Autentikasi

Sebuah login berjalan sebagai akun yang Anda gunakan untuk autentikasi: **root** secara default, atau akun dengan privilese lebih rendah (`shell`). Kunci adalah default dan hanya bisa login sebagai root, `shell` memerlukan kata sandi. Kata sandi hanya berlaku jika Anda mengaktifkannya.

| Kunci | Default | Makna |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Izinkan login kunci publik (membaca kunci yang diizinkan di penyimpanan rahasia). |
| `PASSWORD_AUTH` | `0` | Izinkan login kata sandi. Saat mati, daemon dimulai dengan autentikasi kata sandi dinonaktifkan. |
| `MAX_AUTH_TRIES` | `3` | Jumlah percobaan gagal yang diizinkan per koneksi. `0`, kosong, atau tidak valid berarti `3`. |

## Sesi / environment

| Kunci | Default | Makna |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell login (jalur absolut). Kosong berarti memakai default akun. |
| `HOME_DIR` | `/data/adb` | `HOME` dan direktori awal sesi (jalur absolut). Kosong berarti memakai home root (`/`). Hanya root yang dapat masuk ke direktori default. |
| `PASS_ENV` | `1` | Teruskan environment platform milik daemon (`BOOTCLASSPATH` dll.) ke sesi login, diperlukan oleh alat root-ops yang dijalankan lewat SSH yang memanggil kerangka kerja Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Environment tambahan, `'K=V;K2=V2'` (perlu `PASS_ENV` aktif). Entri yang bukan `NAME=value` dilewati. Nama yang diawali `DROPBEAR_` diabaikan. |
| `IDLE_TIMEOUT` | `0` | Putuskan setelah N detik tidak aktif. `0` menonaktifkan. |
| `KEEPALIVE` | `0` | Kirim keepalive setiap N detik. `0` menonaktifkan. |
| `RECEIVE_WINDOW` | `""` | Ukuran jendela terima Dropbear. Kosong berarti memakai default. |

## Penerusan (mati secara default)

| Kunci | Default | Makna |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Izinkan penerusan port lokal (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Izinkan penerusan port jarak jauh (`-R`). |
| `GATEWAY_PORTS` | `0` | Biarkan port jarak jauh yang diteruskan melakukan bind ke semua antarmuka (perlu `ALLOW_REMOTE_FORWARD`). |

## Host key

| Kunci | Default | Makna |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Tipe host key: `ed25519` atau `ecdsa`. Dibuat saat start pertama ke dalam penyimpanan rahasia. |

> **RSA dihapus sebagai tipe host key**: tanda tangan `ssh-rsa` (SHA-1) lama tidak aman, dan `ed25519` serta `ECDSA` modern, jauh lebih kuat dan cepat.

> **Host key `ecdsa` yang dibuat oleh versi sebelum v1.17** berasal dari Dropbear yang cacat dalam cara membuat kunci itu
> (CVE-2026-146431). Hapus `hostkey_ecdsa` dari penyimpanan rahasia dan mulai ulang daemon untuk mendapatkan yang baru.

## Penyimpanan rahasia

Tidak dikonfigurasi di sini, ditentukan dari `START_IN_BFU`:

- **AFU (default):** `/data/misc_ce/0/vddropbear/secret`: terenkripsi kredensial, hanya tersedia setelah
  Anda membuka kunci perangkat.
- **BFU:** `/data/adb/vddropbear/secret`: terenkripsi perangkat, dapat dibaca sebelum buka kunci pertama.

Penyimpanan ini menyimpan host key, `authorized_keys`, dan berkas hash `passwd`. Lihat
[BUILDING.md](BUILDING.md) untuk format hash kata sandi.

## Pembaru

Tab **Pembaruan** menyimpan pengaturannya sendiri di `/data/adb/vddropbear/vdlu/config`:

| Kunci | Default | Makna |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Periksa pembaruan, dan pasang, saat WebUI dibuka. |
| `auto_on_reboot` | `1` | Sama, pada setiap boot, bahkan ketika daemon dinonaktifkan. Dengan `0`, pembaruan yang sudah menunggu reboot tetap diselesaikan. |
| `silent_update` | `0` | Jangan tampilkan bilah mulai ulang. |
| `boot_retry_interval` | `30` | Jeda detik antarpercobaan saat boot bila tidak ada jaringan, tidak ada yang diizinkan `net_policy`, atau koneksi terputus. Setelah setiap permintaan yang gagal, jeda menjadi dua kali lipat, hingga 15 menit, selama jaringan tetap ada. |
| `boot_retry_minutes` | `1440` | Berapa lama terus mencoba. `0` menonaktifkan percobaan ulang. |
| `net_policy` | `any` | Jaringan yang diizinkan untuk unduhan: `any`, `wifi`, atau `mobile`. Pemeriksaan kecil untuk versi baru berjalan di jaringan apa pun. |
| `source` | feed publik | Tempat feed yang ditandatangani dibaca. |
| `channel` | `stable` | Kanal rilis feed. Hanya ada `stable`. |
| `profile` | `hardened` | Tanda tangan wajib dan downgrade diblokir. Biarkan apa adanya. |

Pembaru tidak pernah mengubah berkasnya sendiri (folder `vdlu/` milik modul): mesin atau kunci penandatanganan baru hanya datang lewat pemasangan `.zip`.
Biner daemon yang baru berlaku saat daemon dimulai ulang berikutnya.

Setel kedua kunci `auto_` ke `0` dan modul tidak melakukan permintaan jaringan apa pun kecuali Anda menekan tombol.

## Preferensi antarmuka

Bahasa, tema, dan skala antarmuka WebUI **bukan** bagian dari konfigurasi ini. Semuanya adalah
pengaturan tampilan pribadi, disimpan oleh WebUI di perangkat dan dipilih di bagian **Antarmuka** pada tab **Pengaturan**-nya,
tanpa efek pada daemon atau berkas konfigurasi. Lihat [panduan pengguna](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Dokumentasi ini dibuat dengan Claude (Anthropic) dan dikelola oleh VD171. Koreksi dan perbaikan dipersilakan, lihat [CONTRIBUTING.md](CONTRIBUTING.md)._
