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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · Tiếng Việt · [中文](../zh/ARCHITECTURE.md)

---

# Kiến trúc

VD Dropbear là một mô-đun KernelSU / APatch / Magisk chạy đúng một daemon SSH Dropbear, được điều khiển
hoàn toàn bằng cấu hình. Không có gì về máy chủ SSH được mã hóa cứng cho một thiết bị duy nhất, mọi thứ
riêng biệt đều là cấu hình thời gian chạy hoặc một bí mật.

## Các thành phần

- `module/common/vddropbear.sh`: thư viện lõi: tải cấu hình (với các giá trị mặc định tích hợp an
  toàn), xác định kho bí mật, bảo đảm có host key, dựng vector đối số của Dropbear, và quản lý một thực
  thể daemon duy nhất (start / stop / status / restart).
- `module/service.sh`: điểm vào khi khởi động. Tuân theo chính sách khởi động BFU/AFU, ở chế độ AFU nó
  chờ kho mã hóa theo thông tin đăng nhập được mở khóa mà không làm nghẽn quá trình khởi động.
- `module/action.sh`: nút **Action** của trình quản lý: khởi động daemon, hoặc báo trạng thái của nó nếu đang chạy. Nó không bao giờ đọc
  stdin và tách daemon ra phiên riêng của nó, nên trình quản lý không bị treo.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: backend và trang của WebUI.
- `patches/`: các bản vá nhỏ, có thể kiểm tra, được áp dụng lên Dropbear upstream khi build.
- `scripts/build.sh`, `scripts/build-bundles.sh`: quá trình build. `.github/workflows/release.yml`: một
  lần kích hoạt thủ công (dispatch) để build lại các tệp nhị phân, chứng minh chúng khớp với bản đã commit, nén cây
  và công bố bản phát hành. Đó là bản phát hành của upstream; các bản phát hành của fork này được tạo bởi `.forgejo/module-ci.sh` và `.forgejo/module-ci.conf`, các workflow GitHub không chạy ở đây.

## Vòng đời của daemon (một thực thể duy nhất)

`vddb_start` tải cấu hình, bảo đảm host key tồn tại, dừng tiến trình lắng nghe đang chạy, sinh ra một daemon
rồi chờ nó sẵn sàng. Mỗi phiên đang mở là một fork của tiến trình lắng nghe với cùng tên tiến trình, nên tiến
trình lắng nghe được nhận diện qua tệp pid. Khởi động lại chỉ thay thế tiến trình lắng nghe và các phiên đang mở
vẫn tồn tại, còn `vddb_stop_all` (**Dừng** trong WebUI, hoặc `ENABLED=0`) đóng cả các phiên đó.
Một cấu hình chưa từng khởi động được và bị lỗi sẽ được khởi động lại với các thiết lập khởi chạy của cấu hình cuối cùng đã hoạt
động (`config.good`), như nhau khi boot, từ Action và từ WebUI. Tệp nhị phân được phát hành dưới tên `vddropbear`, nên tên tiến trình của nó khớp chính xác với
`pgrep -x` (Android `mksh` không có `exec -a`). Nó được khởi chạy bằng `setsid` để tách khỏi nhóm tiến
trình của bên gọi: đó là điều giữ cho nút Action của trình quản lý không bị chặn.

`setsid` chưa bao giờ bao phủ các cgroups, và lỗ hổng đó là một lỗi hồi quy thực sự: nút Action và
WebUI chạy bên trong ứng dụng trình quản lý, nên một daemon khởi động từ bất kỳ cái nào trong hai cái
đó đều kế thừa freezer cgroup của ứng dụng (`/apps/uid_<uid>/pid_<pid>`). `CachedAppOptimizer` của
Android đóng băng cgroup đó ngay khi nó cache ứng dụng, và daemon bị đóng băng theo trong khi vẫn đang
giữ listening socket của mình. Các kết nối TCP vẫn tiếp tục được thiết lập vì backlog nằm trong kernel, nhưng
không có gì gọi `accept()`, nên client treo tại "Connection established ... Local version string" mà
không có lỗi ở cả hai phía, và `/proc/<pid>/wchan` đọc ra `do_freezer_trap` thay vì `do_select`. Giờ
đây `vddb_escape_freezer` chuyển shell đang spawn sang cgroup gốc (thứ mà freezer không bao giờ chạm
tới) trước khi fork, để daemon kế thừa lối thoát này. Nó là no-op khi khởi động (đã ở `/` rồi) và trên
các nền tảng không có freezer, đừng "đơn giản hóa" việc spawn trở lại thành một `setsid` trần trụi.

Lần khởi chạy khi khởi động máy bị thất bại, hoặc để lại một địa chỉ trong `LISTEN_ADDRESSES` chưa được gắn, sẽ được thử lại ở chế độ nền, thưa dần, cho đến khi mọi địa chỉ đều được gắn hoặc có người dừng daemon. Địa chỉ IPv6 không được kiểm tra. Các lần khởi chạy và dừng không bao giờ chồng lên nhau: một khóa duy nhất xếp hàng việc thử lại khi khởi động, nút Action và WebUI. Nhật ký của daemon được cắt còn phần mới nhất khi vượt quá 1 MiB.

## Kho bí mật (CE so với DE, BFU so với AFU)

Các thiết lập không phải là bí mật và nằm trên kho mã hóa theo thiết bị (`/data/adb/vddropbear`), đọc được
khi khởi động. Các bí mật (host key, `authorized_keys`, các hash mật khẩu) mặc định nằm trên kho
**mã hóa theo thông tin đăng nhập** (`/data/misc_ce/0/vddropbear`), chỉ mở khóa sau khi người dùng xác thực. Bật
`START_IN_BFU` chuyển các bí mật sang kho mã hóa theo thiết bị để daemon có thể chạy trước lần mở khóa đầu
tiên, với cái giá là các bí mật đó đọc được sớm hơn. Khi WebUI thay đổi thiết lập này, nó chuyển các bí mật
sang kho mới và xóa bản sao cũ.

## Bộ bản vá

Máy chủ SSH vẫn là Dropbear upstream, các thay đổi của chúng tôi là vài bản vá có thể xem xét (xem
[patches/README.md](../../patches/README.md)):

- một banner nhận dạng trung tính, cấu hình được ở thời gian chạy;
- `authorized_keys` được đọc từ một đường dẫn đặt qua biến môi trường (nên khóa nằm trong kho bí mật);
- xác thực mật khẩu dựa trên một tệp hash PBKDF2 thay vì `crypt()`/shadow của hệ thống, thứ mà Android
  không có (xem [BUILDING.md](BUILDING.md));
- một bản vá cho thư mục home của phiên và shell đăng nhập để `HOME_DIR` và `LOGIN_SHELL` có hiệu lực (bionic không có
  `/etc/passwd`, nên nếu thiếu nó thì home và shell của root bị cố định);
- chấp nhận `/system/bin/sh` làm shell đăng nhập trên Android, vốn không có `/etc/shells`;
- dấu `\"` đã escape bên trong `command="..."` của `authorized_keys` không còn kết thúc danh sách tùy chọn;
- thư mục các công cụ đóng gói kèm, được trao dưới dạng descriptor đang mở cho phiên không phải root, vốn không vào được `/data/adb`.

## WebUI

Một trang tĩnh trong WebUI của trình quản lý (KernelSU / APatch / WebUI-X). Nó điều khiển
`module/common/vddb-webui.sh` qua cầu nối `ksu.exec`: trạng thái, start/stop/restart, đọc/ghi cấu hình,
và quản lý khóa cùng các tài khoản mật khẩu. Dữ liệu đi qua cầu nối được mã hóa base64 hoặc đặt trong dấu nháy shell, nên
shell không bao giờ diễn giải nó, các hash mật khẩu được tính trong trình duyệt bằng WebCrypto, nên mật
khẩu dạng văn bản rõ không bao giờ rời khỏi trang.

<!-- doc-footer -->

---

> _Tài liệu này được tạo bằng Claude (Anthropic) và được duy trì bởi VD171. Chúng tôi hoan nghênh các chỉnh sửa và cải tiến, xem [CONTRIBUTING.md](CONTRIBUTING.md)._
