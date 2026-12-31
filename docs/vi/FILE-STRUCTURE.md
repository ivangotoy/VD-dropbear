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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · Tiếng Việt · [中文](../zh/FILE-STRUCTURE.md)

---

# Cấu trúc tệp

## Trong kho mã

```
VD-dropbear/
├── module/                # mô-đun có thể cài đặt
│   ├── module.prop        # id, tên, phiên bản
│   ├── service.sh         # điểm vào khi khởi động (chính sách khởi động BFU/AFU)
│   ├── action.sh          # Action của trình quản lý: khởi động daemon hoặc báo trạng thái của nó
│   ├── customize.sh       # thiết lập lúc cài đặt
│   ├── uninstall.sh       # dừng daemon khi gỡ bỏ
│   ├── sepolicy.rule      # quy tắc SELinux (không cần quy tắc nào, có tài liệu)
│   ├── update.json        # thông tin phiên bản cho việc kiểm tra cập nhật của trình quản lý
│   ├── common/
│   │   ├── vddropbear.sh  # thư viện lõi (config, kho bí mật, daemon, argv)
│   │   ├── vddb-webui.sh  # backend WebUI (các lệnh mà trang gọi)
│   │   └── config.default # cấu hình mặc định đi kèm (có tài liệu)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # logic của trang
│   │   ├── styles.css     # kiểu dáng của trang
│   │   ├── lang/          # chuỗi giao diện, mỗi ngôn ngữ một tệp
│   │   ├── vdlu-i18n/     # chuỗi của bảng Cập nhật, mỗi ngôn ngữ một tệp
│   │   └── assets/        # logo
│   ├── bin/<abi>/         # tệp nhị phân SSH đã commit (CI dựng lại để chứng minh khả năng tái tạo)
│   ├── vdlu/              # engine cập nhật, bộ xác minh và khóa tin cậy của nó
│   ├── licenses/          # giấy phép của các tệp nhị phân đóng gói kèm
│   ├── .vd/               # kiểm tra tính toàn vẹn chạy khi flash tệp zip
│   └── META-INF/          # stub trình cài đặt Magisk/KSU
├── patches/               # các bản vá có thể kiểm tra so với upstream Dropbear + localoptions.h
├── scripts/
│   ├── build.sh           # build daemon cho mọi ABI
│   ├── build-bundles.sh   # build sftp-server, scp, rsync cho mọi ABI
│   ├── preflight.sh       # các kiểm tra phải đạt trước khi phát hành
│   └── repack-baseline.sh # đóng gói và ký manifest của trình cập nhật
├── tools/
│   ├── webui-test.py      # kiểm thử WebUI trong trình duyệt
│   ├── rollback-test.sh   # kiểm thử việc khôi phục cài đặt và việc thử lại khi khởi động
│   └── screenshots/       # trình tạo ảnh chụp màn hình WebUI
├── docs/                  # tài liệu (thư mục này) + thư mục con theo từng ngôn ngữ
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # các kiểm tra và trình tạo mà CI dùng
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # tag upstream Dropbear đã ghim
```

## Khi chạy (trên thiết bị, không phải trong kho mã)

```
/data/adb/vddropbear/
├── config              # cấu hình đang hoạt động mà bạn (hoặc WebUI) chỉnh sửa
├── config.good         # cấu hình cuối cùng đã khởi động được
├── config.failed       # cấu hình cuối cùng bị từ chối, được để riêng
├── bin/                # bản sao các công cụ đóng gói kèm cho ABI này (được kiểm tra mỗi lần khởi động)
├── state/daemon.log    # nhật ký daemon
├── vdlu/               # cài đặt và trạng thái của trình cập nhật
└── secret/             # bí mật, CHỈ khi START_IN_BFU=1 (mã hóa theo thiết bị)

/data/misc_ce/0/vddropbear/
└── secret/             # bí mật theo mặc định (mã hóa theo thông tin đăng nhập, chỉ AFU)
    ├── hostkey_<type>  # host key
    ├── authorized_keys # khóa công khai
    └── passwd          # hash mật khẩu (PBKDF2)
```

Cấu hình thời gian chạy và các bí mật được giữ lại một cách có chủ đích khi bạn gỡ cài đặt, nên việc
cài lại giữ nguyên các thiết lập và khóa của bạn. Để xóa sạch chúng, hãy tự tay gỡ bỏ những thư mục
đó. Nhật ký của daemon và các tệp làm việc của trình cập nhật (tệp tải về, bản sao khôi phục) sẽ bị xóa. Cài đặt riêng của trình cập nhật được giữ lại. Các bản sao công cụ trong `bin/` cũng bị xóa.

<!-- doc-footer -->

---

> _Tài liệu này được tạo bằng Claude (Anthropic) và được duy trì bởi VD171. Chúng tôi hoan nghênh các chỉnh sửa và cải tiến, xem [CONTRIBUTING.md](CONTRIBUTING.md)._
