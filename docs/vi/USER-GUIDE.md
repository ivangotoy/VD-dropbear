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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · Tiếng Việt · [中文](../zh/USER-GUIDE.md)

---

# Hướng dẫn sử dụng

VD Dropbear mang lại cho thiết bị đã root của bạn một máy chủ SSH riêng tư. Hướng dẫn này đưa bạn từ cài
đặt đến một kết nối hoạt động, bao gồm cả truyền tệp và chế độ trước lần mở khóa đầu tiên (BFU).

> **Một lần đăng nhập mặc định cho một root shell đầy đủ.** Hãy ưu tiên khóa hơn mật khẩu, chỉ bind vào
> những mạng bạn tin cậy, và không bao giờ phơi bày cổng ra Internet mở mà không có lý do.

## 1. Cài đặt

Flash tệp zip của mô-đun trong trình quản lý **KernelSU**, **APatch** hoặc **Magisk** (hoặc từ một shell
bằng `ksud module install` / `apd module install`) rồi khởi động lại thiết bị, chỉ khi đó trình quản lý mới kích hoạt mô-đun. Sau đó
mở **WebUI** của mô-đun. Magisk không có WebUI riêng: hãy mở trang bằng một ứng dụng hiển thị được WebUI của
mô-đun, chẳng hạn KsuWebUIStandalone hoặc WebUI X.

## 2. Thêm một khóa (khuyến nghị)

Trong WebUI, dưới mục **Khóa được ủy quyền**, dán khóa công khai của bạn (`ssh-ed25519 AAAA... you@host`)
và nhấn **Thêm khóa**. Khóa là mặc định và là cách vào an toàn nhất.

Để tạo một khóa trên máy tính của bạn, nếu bạn chưa có:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # dán dòng này vào WebUI
```

## 3. Hoặc đặt một mật khẩu

Đăng nhập bằng mật khẩu tắt theo mặc định (một lần đăng nhập mặc định là root, nên khóa được ưu tiên). Để
bật nó, hãy bật **Đăng nhập bằng mật khẩu** trong thiết lập, rồi dưới mục **Tài khoản dùng mật khẩu** đặt một mật khẩu
cho người dùng đăng nhập. Hash được tính trong trình duyệt của bạn bằng PBKDF2, bản thân mật khẩu không
bao giờ rời khỏi trang.

## 4. Chọn một cổng và nơi lắng nghe

Trong thẻ **Cài đặt**, đặt **Cổng** và chọn các bind. Theo mặc định VD Dropbear chỉ lắng nghe trên
**loopback**, nơi không máy nào khác truy cập được. Với LAN hoặc VPN, hãy thêm địa chỉ của thiết bị trong mạng đó
vào **Bind bổ sung**. Tránh
**Lắng nghe trên mọi giao diện mạng** trừ khi bạn hiểu mức độ phơi bày.

Nhấn **Lưu và khởi động lại** để áp dụng. Các phiên SSH đang mở vẫn tồn tại qua lần khởi động lại. Nếu daemon không khởi động
được với cổng hoặc địa chỉ mới, nó quay lại lắng nghe trên những cái cuối cùng đã hoạt động, với các tùy chọn mật khẩu và chuyển tiếp chặt chẽ hơn
trong số cũ và mới, và WebUI sẽ báo điều đó.

## 5. Kết nối

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` và `rsync` được đóng gói kèm theo, nên SFTP, `sshfs`, các client GUI và sao lưu
đều hoạt động qua cùng một kết nối.

### Kết nối qua USB (không wifi, không ADB)

Để truyền nhanh và ổn định hơn mà không cần mạng nào, hãy truy cập daemon qua cáp USB bằng **chia sẻ kết nối USB (tethering)**, không cần ADB hay gỡ lỗi USB:

1. Cắm cáp, rồi trên điện thoại bật **chia sẻ kết nối USB** (Cài đặt -> Mạng -> Điểm phát sóng và chia sẻ kết nối).
2. Điện thoại vào một mạng nhỏ chỉ qua USB. Tìm địa chỉ của nó bằng `ip addr`: các phiên bản Android cũ luôn dùng
   `192.168.42.129`, các phiên bản mới mỗi lần chọn một địa chỉ khác.
3. Khi chia sẻ kết nối vẫn đang bật, ở bước 4 phía trên, thêm địa chỉ đó vào mục **Bind bổ sung** (`LISTEN_ADDRESSES`) và để **tất cả giao diện** tắt, để daemon chỉ trả lời qua cáp.

Sau đó kết nối tới địa chỉ USB thay vì địa chỉ không dây:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Thay `192.168.42.129` bằng địa chỉ mà thiết bị của bạn hiển thị.


## 6. Trước lần mở khóa đầu tiên (BFU)

Theo mặc định, daemon chỉ khởi động **sau** khi bạn mở khóa thiết bị một lần (AFU), vì các bí mật của
nó nằm trên kho mã hóa theo thông tin đăng nhập. Lớp bảo vệ đó cần có mã PIN, hình mở khóa hoặc mật khẩu
trên màn hình khóa. Nếu bạn cần SSH **trước** lần mở khóa đầu tiên (ví dụ để mở khóa
một thiết bị từ xa sau khi khởi động lại), hãy bật **Khởi động trước lần mở khóa đầu tiên (BFU)**. WebUI khi
đó chuyển các khóa, mật khẩu và host key sang kho mã hóa theo thiết bị, vốn đọc được trước khi mở khóa: một sự đánh
đổi có chủ đích, có tài liệu. Tắt đi thì chúng được chuyển trở lại. Xem [Mô hình bảo mật](../../README.vi.md#mô-hình-bảo-mật) trong README.

## 7. Điều khiển daemon

- **WebUI:** **Khởi động**, **Khởi động lại** (các phiên đang mở vẫn tồn tại), **Dừng** (đóng cả các phiên đó), và trạng
  thái trực tiếp (đang chạy, PID, cổng, chế độ, dấu vân tay của host key).
- **Nút Action của trình quản lý:** khởi động daemon, hoặc báo trạng thái của nó nếu đang chạy.
- Nó cũng tự động khởi động khi boot (trừ khi bạn vô hiệu hóa nó).

## 8. Cá nhân hóa giao diện

Mục **Hiển thị**, ở đầu thẻ **Cài đặt**, điều chỉnh WebUI theo ý bạn mà không đụng đến daemon:

- **Ngôn ngữ.** Chọn từ 22 ngôn ngữ. Bố cục tự động theo các chữ viết từ phải sang trái (Ả Rập, Ba
  Tư).
- **Giao diện.** Chuyển giữa **Hệ thống** (theo thiết bị), **Tối** và **Sáng**.
- **Tỷ lệ giao diện.** Làm toàn bộ giao diện lớn hơn hoặc nhỏ hơn cho vừa với màn hình của bạn.

Mỗi lựa chọn được lưu trên thiết bị và áp dụng vào lần tiếp theo bạn mở WebUI. Không điều gì trong số
đó thay đổi cách daemon SSH chạy.

## 9. Cập nhật

Mô-đun tự cập nhật từ một feed đã ký, và việc này **được bật theo mặc định**: nó kiểm tra và cài đặt khi khởi động
và khi bạn mở WebUI. Thẻ **Cập nhật** có cả hai công tắc, nút kiểm tra thủ công, chính sách mạng (bất kỳ, chỉ
Wi-Fi, chỉ di động) và chế độ im lặng. Xem [Cấu hình](CONFIGURATION.md) để biết mọi khóa.

## Xử lý sự cố

- **Nó không khởi động.** Kiểm tra `/data/adb/vddropbear/state/daemon.log`. Hãy chắc chắn mục **Đã bật**
  đang bật và một host key có thể được tạo. Nếu các địa chỉ mà nó lắng nghe chưa tồn tại khi khởi động, nó sẽ tự khởi chạy ngay khi một địa chỉ xuất hiện.
- **Khóa bị từ chối.** Xác nhận dòng khóa công khai đúng y như client của bạn cung cấp, và rằng tên người dùng
  là `root`: đăng nhập bằng khóa chỉ hoạt động với root.
- **Không thể kết nối từ máy khác.** Có lẽ bạn vẫn chỉ đang bind vào loopback. Hãy thêm địa chỉ
  của thiết bị vào **Bind bổ sung** rồi nhấn **Lưu và khởi động lại**.
- **SFTP/scp thất bại nhưng shell hoạt động.** Các công cụ truyền tệp được build cho Android 9 trở lên. Chúng cũng dùng được với `shell` và `system`: một phiên như vậy bắt đầu ở `/` và dùng đường dẫn đầy đủ. Trạng thái WebUI hiển thị ABI được phát hiện.

<!-- doc-footer -->

---

> _Tài liệu này được tạo bằng Claude (Anthropic) và được duy trì bởi VD171. Chúng tôi hoan nghênh các chỉnh sửa và cải tiến, xem [CONTRIBUTING.md](CONTRIBUTING.md)._
