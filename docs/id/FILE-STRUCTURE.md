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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · Bahasa Indonesia · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Struktur berkas

## Di dalam repositori

```
VD-dropbear/
├── module/                # modul yang dapat dipasang
│   ├── module.prop        # id, nama, versi
│   ├── service.sh         # titik masuk saat boot (kebijakan mulai BFU/AFU)
│   ├── action.sh          # Action manajer: memulai daemon atau melaporkan statusnya
│   ├── customize.sh       # penyiapan saat instalasi
│   ├── uninstall.sh       # menghentikan daemon saat dihapus
│   ├── sepolicy.rule      # aturan SELinux (tidak ada yang diperlukan, terdokumentasi)
│   ├── update.json        # informasi versi untuk pemeriksaan pembaruan oleh manajer
│   ├── common/
│   │   ├── vddropbear.sh  # pustaka inti (config, penyimpanan rahasia, daemon, argv)
│   │   ├── vddb-webui.sh  # backend WebUI (perintah yang dijalankan oleh halaman)
│   │   └── config.default # konfigurasi default bawaan (terdokumentasi)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # logika halaman
│   │   ├── styles.css     # gaya halaman
│   │   ├── lang/          # teks antarmuka, satu berkas per bahasa
│   │   ├── vdlu-i18n/     # teks panel Pembaruan, satu berkas per bahasa
│   │   └── assets/        # logo
│   ├── bin/<abi>/         # biner SSH yang di-commit (CI membangun ulang untuk membuktikan bahwa biner dapat direproduksi)
│   ├── vdlu/              # mesin pembaru, verifikator, dan kunci tepercayanya
│   ├── licenses/          # lisensi biner yang disertakan
│   ├── .vd/               # pemeriksaan integritas yang dijalankan saat zip di-flash
│   └── META-INF/          # stub pemasang Magisk/KSU
├── patches/               # patch yang dapat diaudit terhadap Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # membangun daemon untuk semua ABI
│   ├── build-bundles.sh   # membangun sftp-server, scp, rsync untuk semua ABI
│   ├── preflight.sh       # pemeriksaan yang harus lulus sebelum rilis
│   └── repack-baseline.sh # mengemas dan menandatangani manifes pembaru
├── tools/
│   ├── webui-test.py      # pengujian WebUI di browser
│   ├── rollback-test.sh   # pengujian pengembalian pengaturan dan percobaan ulang saat boot
│   └── screenshots/       # pembuat tangkapan layar WebUI
├── docs/                  # dokumentasi (folder ini) + subdirektori per bahasa
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # pemeriksaan dan generator yang dipakai CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # tag Dropbear upstream yang disematkan
```

## Saat runtime (di perangkat, bukan di repo)

```
/data/adb/vddropbear/
├── config              # konfigurasi aktif yang Anda (atau WebUI) edit
├── config.good         # konfigurasi terakhir yang berhasil dimulai
├── config.failed       # yang terakhir ditolak, disisihkan
├── bin/                # salinan alat yang disertakan untuk ABI ini (diperiksa setiap kali start)
├── state/daemon.log    # log daemon
├── vdlu/               # pengaturan dan status pembaru
└── secret/             # rahasia, HANYA saat START_IN_BFU=1 (terenkripsi perangkat)

/data/misc_ce/0/vddropbear/
└── secret/             # rahasia secara default (terenkripsi kredensial, hanya AFU)
    ├── hostkey_<type>  # host key
    ├── authorized_keys # kunci publik
    └── passwd          # hash kata sandi (PBKDF2)
```

Konfigurasi runtime dan rahasia sengaja dipertahankan ketika Anda meng-uninstall, sehingga pemasangan
ulang mempertahankan pengaturan dan kunci Anda. Untuk menghapusnya, singkirkan direktori-direktori itu
secara manual. Log daemon dan berkas kerja pembaru (unduhan, salinan pemulihan) dihapus. Pengaturan pembaru sendiri tetap ada. Salinan alat di `bin/` juga dihapus.

<!-- doc-footer -->

---

> _Dokumentasi ini dibuat dengan Claude (Anthropic) dan dikelola oleh VD171. Koreksi dan perbaikan dipersilakan, lihat [CONTRIBUTING.md](CONTRIBUTING.md)._
