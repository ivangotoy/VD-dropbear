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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · Tiếng Việt · [中文](../zh/CONFIGURATION.md)

---

# Cấu hình

Các thiết lập nằm trong `/data/adb/vddropbear/config` (được tạo ban đầu từ `module/common/config.default`
khi cài đặt). **WebUI** chỉnh sửa tệp này giúp bạn, bạn cũng có thể chỉnh sửa nó bằng tay.
Nó được source như shell, nên hãy dùng `KEY=value` không có khoảng trắng quanh `=`, và đặt trong dấu nháy những
giá trị có khoảng trắng hoặc `;`. Các thiết lập không
phải là bí mật và nằm trên kho mã hóa theo thiết bị, các bí mật (host key, khóa được ủy quyền, các hash mật
khẩu) nằm trong kho bí mật, không bao giờ ở đây.

Áp dụng thay đổi bằng cách khởi động lại daemon (**Lưu và khởi động lại** của WebUI làm điều này). Cấu hình cuối cùng
thực sự khởi động được sẽ được giữ trong `config.good`: khi một cấu hình mới không khởi động được, cổng, các bind, cửa sổ nhận,
loại host key và `START_IN_BFU` được khôi phục từ đó. Chúng có thể rộng hơn
những giá trị mới, nên khi đó một quyền đăng nhập hoặc chuyển tiếp chỉ còn bật nếu cả hai cấu hình đều cho phép.

## Chung

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `ENABLED` | `1` | Cho phép daemon chạy. `0` chặn mọi lần khởi động (khi boot, Action, WebUI), và khi được áp dụng sẽ dừng daemon đang chạy cùng các phiên của nó. |
| `START_IN_BFU` | `0` | `0`: chỉ khởi động sau lần mở khóa đầu tiên (AFU), các bí mật vẫn ở kho mã hóa theo thông tin đăng nhập (CE). `1`: cũng khởi động trước lần mở khóa đầu tiên (BFU), các bí mật nằm trên kho mã hóa theo thiết bị (DE), đọc được trước khi mở khóa. Thay đổi trong WebUI sẽ di chuyển các bí mật, sửa bằng tay thì không. |
| `PORT` | `2222` | Cổng lắng nghe mặc định (các cổng theo từng bind có thể ghi đè nó trong `LISTEN_ADDRESSES`). |

## Lắng nghe / bind (kết hợp được)

Cho phép bất kỳ tổ hợp nào, các bind được chọn sẽ được gộp lại. Nếu bạn xóa hết, VD Dropbear bind vào loopback thay vì mọi giao diện.

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Lắng nghe trên `127.0.0.1` / `::1`. Nếu chỉ bật mục này, không máy nào khác kết nối được, nhưng mọi ứng dụng trên thiết bị vẫn kết nối được. |
| `LISTEN_ALL` | `0` | Lắng nghe trên mọi giao diện (`0.0.0.0` / `::`), phơi bày thiết bị. |
| `LISTEN_IPV4` | `1` | Bao gồm các bind IPv4. |
| `LISTEN_IPV6` | `1` | Bao gồm các bind IPv6. |
| `LISTEN_ADDRESSES` | `""` | Các bind cụ thể bổ sung, phân tách bằng dấu phẩy: `addr` (dùng `PORT`) hoặc `addr:port`, IPv4 hoặc IPv6. |

Khi khởi động, một địa chỉ chưa tồn tại (ví dụ Wi-Fi vẫn đang kết nối) sẽ được chính daemon gắn ngay khi nó xuất hiện, dù daemon đang chờ địa chỉ đó để khởi chạy hay đã chạy trên các địa chỉ khác. Sau khi khởi chạy bằng tay, trạng thái hiển thị những địa chỉ mà nó không lắng nghe được: hãy khởi động lại daemon khi các địa chỉ đó đã có. Chỉ địa chỉ IPv4 được kiểm tra: khi daemon đang chạy trên một địa chỉ khác, địa chỉ IPv6 còn thiếu không được hiển thị và cũng không được thử lại.

> **SSH qua USB (không wifi, không ADB).** Bật **chia sẻ kết nối USB** trên điện thoại và thêm địa chỉ USB của nó (xem bằng `ip addr`, các phiên bản Android mới thay đổi địa chỉ này) vào `LISTEN_ADDRESSES`, với `LISTEN_ALL` tắt. Khi đó daemon chỉ truy cập được qua cáp, thường nhanh và ổn định hơn không dây cho các lần truyền lớn. Địa chỉ được bind khi daemon khởi động, nên hãy bật chia sẻ kết nối trước, rồi nhấn **Lưu và khởi động lại**.

## Nhận dạng

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Dùng `IDENT_STRING` khi giá trị đó hợp lệ. Trong mọi trường hợp khác banner là trung tính (`SSH-2.0-ssh`), `0` không bao giờ để lộ phiên bản. |
| `IDENT_STRING` | `""` | Danh tính tùy chỉnh: `SSH-2.0-` kèm một tên, dưới 64 ký tự, không có khoảng trắng hay thêm `-` nào. Để trống hoặc không hợp lệ thì dùng mặc định trung tính. |

## Xác thực

Một lần đăng nhập chạy dưới tài khoản mà bạn xác thực: mặc định là **root**, hoặc một tài khoản có đặc quyền thấp hơn (`shell`). Khóa là mặc định và chỉ đăng nhập với tư cách root, `shell` cần mật khẩu. Mật khẩu là tùy chọn bật thêm.

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Cho phép đăng nhập bằng khóa công khai (đọc các khóa được ủy quyền trong kho bí mật). |
| `PASSWORD_AUTH` | `0` | Cho phép đăng nhập bằng mật khẩu. Khi tắt, daemon được khởi động với xác thực mật khẩu bị vô hiệu hóa. |
| `MAX_AUTH_TRIES` | `3` | Số lần thử thất bại được phép trên mỗi kết nối. `0`, để trống hoặc không hợp lệ nghĩa là `3`. |

## Phiên / môi trường

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell đăng nhập (đường dẫn tuyệt đối). Để trống thì dùng mặc định của tài khoản. |
| `HOME_DIR` | `/data/adb` | `HOME` và thư mục khởi đầu của phiên (đường dẫn tuyệt đối). Để trống thì dùng home của root (`/`). Chỉ root mới vào được thư mục mặc định. |
| `PASS_ENV` | `1` | Truyền môi trường nền tảng của daemon (`BOOTCLASSPATH`, v.v.) cho các phiên đăng nhập, cần cho các công cụ thao tác root chạy qua SSH mà gọi đến framework Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Môi trường bổ sung, `'K=V;K2=V2'` (cần bật `PASS_ENV`). Mục nào không có dạng `NAME=value` sẽ bị bỏ qua. Các tên bắt đầu bằng `DROPBEAR_` bị bỏ qua. |
| `IDLE_TIMEOUT` | `0` | Ngắt kết nối sau N giây không hoạt động. `0` vô hiệu hóa. |
| `KEEPALIVE` | `0` | Gửi một keepalive mỗi N giây. `0` vô hiệu hóa. |
| `RECEIVE_WINDOW` | `""` | Kích thước cửa sổ nhận của Dropbear. Để trống thì dùng mặc định. |

## Chuyển tiếp (tắt theo mặc định)

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Cho phép chuyển tiếp cổng cục bộ (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Cho phép chuyển tiếp cổng từ xa (`-R`). |
| `GATEWAY_PORTS` | `0` | Cho phép các cổng từ xa được chuyển tiếp bind vào mọi giao diện (cần `ALLOW_REMOTE_FORWARD`). |

## Host key

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Loại host key: `ed25519` hoặc `ecdsa`. Được tạo ở lần khởi động đầu tiên vào kho bí mật. |

> **RSA đã bị loại bỏ khỏi các loại host key**: chữ ký `ssh-rsa` (SHA-1) cũ không an toàn, và `ed25519` và `ECDSA` hiện đại, mạnh hơn và nhanh hơn nhiều.

> **Host key `ecdsa` do một phiên bản trước v1.17 tạo ra** đến từ một Dropbear có lỗi trong cách sinh loại khóa này
> (CVE-2026-146431). Hãy xóa `hostkey_ecdsa` khỏi kho bí mật và khởi động lại daemon để có khóa mới.

## Kho bí mật

Không được cấu hình ở đây, được xác định từ `START_IN_BFU`:

- **AFU (mặc định):** `/data/misc_ce/0/vddropbear/secret`: mã hóa theo thông tin đăng nhập, chỉ khả dụng sau khi
  bạn mở khóa thiết bị.
- **BFU:** `/data/adb/vddropbear/secret`: mã hóa theo thiết bị, đọc được trước lần mở khóa đầu tiên.

Nó chứa host key, `authorized_keys`, và tệp hash `passwd`. Xem [BUILDING.md](BUILDING.md) để biết
định dạng hash mật khẩu.

## Trình cập nhật

Thẻ **Cập nhật** giữ các thiết lập riêng trong `/data/adb/vddropbear/vdlu/config`:

| Khóa | Mặc định | Ý nghĩa |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Kiểm tra bản cập nhật và cài đặt chúng khi mở WebUI. |
| `auto_on_reboot` | `1` | Tương tự ở mỗi lần khởi động, kể cả khi daemon bị vô hiệu hóa. Với `0`, bản cập nhật đang chờ khởi động lại vẫn được hoàn tất. |
| `silent_update` | `0` | Không hiển thị thanh khởi động lại. |
| `boot_retry_interval` | `30` | Số giây giữa các lần thử khi khởi động lúc không có mạng, không có mạng nào `net_policy` cho phép, hoặc kết nối bị ngắt. Sau mỗi yêu cầu thất bại, thời gian chờ tăng gấp đôi, tối đa 15 phút, miễn là mạng vẫn còn. |
| `boot_retry_minutes` | `1440` | Thử lại trong bao lâu. `0` tắt việc thử lại. |
| `net_policy` | `any` | Mạng được phép dùng để tải xuống: `any`, `wifi` hoặc `mobile`. Lần kiểm tra nhỏ để tìm phiên bản mới chạy trên mọi mạng. |
| `source` | feed công khai | Nơi đọc feed đã ký. |
| `channel` | `stable` | Kênh phát hành của feed. Chỉ có `stable`. |
| `profile` | `hardened` | Bắt buộc có chữ ký và chặn hạ cấp. Hãy để nguyên. |

Trình cập nhật không bao giờ thay đổi các tệp của chính nó (thư mục `vdlu/` của mô-đun): engine hoặc khóa ký mới chỉ đến khi cài `.zip`.
Tệp nhị phân mới của daemon có hiệu lực ở lần khởi động lại daemon tiếp theo.

Đặt cả hai khóa `auto_` thành `0` thì mô-đun không thực hiện yêu cầu mạng nào trừ khi bạn nhấn một nút.

## Tùy chọn giao diện

Ngôn ngữ, giao diện và tỷ lệ giao diện của WebUI **không** phải là một phần của cấu hình này. Chúng là
các thiết lập hiển thị cá nhân, được WebUI giữ trên thiết bị và chọn trong mục **Hiển thị** ở thẻ **Cài đặt** của nó, không
ảnh hưởng đến daemon hay tệp cấu hình. Xem [hướng dẫn sử dụng](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Tài liệu này được tạo bằng Claude (Anthropic) và được duy trì bởi VD171. Chúng tôi hoan nghênh các chỉnh sửa và cải tiến, xem [CONTRIBUTING.md](CONTRIBUTING.md)._
