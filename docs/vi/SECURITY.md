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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · Tiếng Việt · [中文](../zh/SECURITY.md)

---

# Chính sách bảo mật

## Điều duy nhất cần hiểu

VD Dropbear khởi động một máy chủ SSH, và **theo mặc định một lần đăng nhập nhận được root shell**. Do đó, sự
an toàn của thiết bị bạn ngang bằng với sự an toàn của cấu hình và thông tin xác thực của máy chủ này. Vui lòng:

- **Ưu tiên khóa công khai hơn mật khẩu.** Đăng nhập bằng mật khẩu tắt theo mặc định.
- Nếu bạn buộc phải dùng mật khẩu, hãy dùng một mật khẩu mạnh. WebUI yêu cầu ít nhất 12 ký tự
  và chỉ lưu một hash.
- **Đừng phơi bày cổng ra Internet công cộng.** Bind vào một địa chỉ LAN hoặc VPN tin cậy. Loopback chỉ
  truy cập được từ chính thiết bị, và ở đó thì mọi ứng dụng đều truy cập được.
- Hiểu **sự đánh đổi BFU**: bật khởi động trước khi mở khóa đặt host key và thông tin xác thực lên kho
  mã hóa theo thiết bị, đọc được trước khi thiết bị được mở khóa. Hãy để nó tắt trừ khi bạn cần SSH trước
  khi mở khóa.
- Giữ chuyển tiếp tắt trừ khi bạn cần nó (nó tắt theo mặc định).

## VD Dropbear làm gì để hỗ trợ

- Một banner trung tính, không nêu tên máy chủ lẫn phiên bản. Quá trình trao đổi khóa vẫn có thể cho biết
  đó là Dropbear, nên thứ được ẩn là phiên bản, không phải phần mềm.
- Thông tin xác thực nằm trên kho mã hóa theo thông tin đăng nhập theo mặc định (chỉ được giải mã sau khi bạn mở
  khóa).
- Daemon SSH không thực hiện lời gọi mạng nào của riêng nó, không telemetry, không phân tích. Trình cập
  nhật tăng dần (VDLU) **được bật theo mặc định**: khi khởi động và khi WebUI được mở, nó tải feed đã ký của mình
  từ git.digtvbg.com và cài đặt những gì đã thay đổi. Để dừng việc đó, hãy tắt cả hai công tắc trong thẻ **Cập nhật**.

## Các phiên bản được hỗ trợ

Các bản sửa bảo mật đến với bản phát hành mới nhất. Tệp nhị phân máy chủ bám theo Dropbear upstream, một
bản phát hành bảo mật upstream được dựng lại và commit bằng tay, rồi phát hành trong bản kế tiếp.

## Báo cáo một lỗ hổng

Vui lòng báo cáo các vấn đề bảo mật một cách riêng tư, không trong một issue công khai:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Hãy bao gồm phiên bản, một mô tả, và (lý tưởng là) cách tái hiện. Bạn sẽ nhận được một xác nhận, và
chúng tôi sẽ phối hợp với bạn về bản sửa và mốc thời gian công bố. Với các lỗ hổng trong chính Dropbear,
vui lòng cũng báo cáo lên upstream tại <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Tài liệu này được tạo bằng Claude (Anthropic) và được duy trì bởi VD171. Chúng tôi hoan nghênh các chỉnh sửa và cải tiến, xem [CONTRIBUTING.md](CONTRIBUTING.md)._
