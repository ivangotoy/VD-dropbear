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
  <a href="https://github.com/VD171/VD-dropbear/wiki/vi-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/vi-USER-GUIDE">Hướng dẫn sử dụng</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/vi-CONFIGURATION">Cấu hình</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/vi-ARCHITECTURE">Kiến trúc</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/vi-AI-AGENTS">Tác nhân AI</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · Tiếng Việt · [中文](README.zh.md)

**Một máy chủ SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) độc lập, có thể cấu hình hoàn toàn**,
được đóng gói thành một mô-đun KernelSU / APatch / Magisk. Nó tự khởi chạy và không phụ thuộc vào bất kỳ mô-đun nào khác.

> ⚠️ **Một lần đăng nhập mặc định cho một shell ROOT đầy đủ.** Hãy coi nó như chìa khóa của thiết bị:
> ưu tiên dùng khóa công khai thay vì mật khẩu, và giữ cổng tránh xa Internet công cộng.

## Ảnh chụp màn hình

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Tại sao

Cách tích hợp sẵn của Android để có được một shell trên chính điện thoại của bạn là ADB (gỡ lỗi
USB), và việc bật nó lên vừa xâm phạm vừa tự phơi bày bản thân. `adb_enabled` và
`development_settings_enabled` là những cài đặt mà ai cũng đọc được: bất kỳ ứng dụng, SDK hay thư
viện chống gian lận / RASP nào cũng đọc được chúng, kết nối thì bị ghi log, và không có cách nào được
hỗ trợ để che giấu việc ADB đang bật, hoặc từng được bật. Sự phơi bày này bám theo bạn ngay cả trên
một chiếc điện thoại nguyên gốc, chưa root: để có một shell, bạn buộc phải tuyên bố điều đó.

VD Dropbear là lựa chọn riêng tư. Trên một thiết bị đã root, nó cho bạn một máy chủ SSH thực thụ:
shell root, SFTP và rsync qua mạng, không có dấu vết `adb_enabled`, không có cờ gỡ lỗi USB, một banner ẩn phiên bản, và thông tin đăng nhập do bạn kiểm soát. Quyền truy cập của bạn vẫn
là của bạn, thay vì một lá cờ "tôi đang bị gỡ lỗi" mà bất cứ thứ gì trên thiết bị cũng đọc được.

## Tính năng

- **Luôn chỉ một daemon.** Nó khởi động lúc boot và từ nút **Action** của trình quản lý, và bạn có
  thể **khởi động / dừng / khởi động lại** nó từ WebUI bất cứ lúc nào, không bao giờ có quá một thực thể.
- **Mọi thứ đều có thể cấu hình** từ WebUI (hoặc `/data/adb/vddropbear/config`):
  - cổng, và bind vào loopback / tất cả / IPv4 / IPv6 / các địa chỉ cụ thể
  - **khởi động trước lần mở khóa đầu tiên (BFU) hoặc chỉ sau đó (AFU)**, chỉ một công tắc
  - xác thực bằng khóa công khai và/hoặc mật khẩu, số lần thử xác thực tối đa
  - shell đăng nhập, `HOME`, biến môi trường bổ sung
  - thời gian chờ khi nhàn rỗi, keepalive, cửa sổ nhận
  - chuyển tiếp cổng cục bộ / từ xa và cổng gateway (tất cả đều **tắt** theo mặc định)
  - loại host key (ed25519 / ecdsa)
- **Banner phiên bản được ẩn.** Giao thức SSH yêu cầu phải có *một* banner, nên không thể bỏ đi,
  nhưng VD Dropbear thay nó bằng một banner không nêu tên máy chủ lẫn phiên bản. Quá trình trao đổi khóa
  vẫn có thể cho biết đó là Dropbear, nên thứ được ẩn là phiên bản, không phải phần mềm.
- **Bí mật được lưu trữ một cách hợp lý** (xem [Mô hình bảo mật](#mô-hình-bảo-mật)).
- **Mang theo thông tin đăng nhập của riêng bạn.** Thêm các khóa được ủy quyền và tài khoản mật khẩu.
  Một lần đăng nhập chạy dưới danh nghĩa tài khoản bạn dùng để xác thực: mặc định là **root**, hoặc một
  tài khoản Android quyền thấp hơn (`shell`, `system`) nếu dùng mật khẩu. Đăng nhập bằng khóa chỉ hoạt động với root.
  WebUI yêu cầu mật khẩu dài ít nhất 12 ký tự và không bao giờ lưu nó ở dạng văn bản thuần.
- **Tích hợp sẵn truyền và đồng bộ tệp.** Gói đi kèm `sftp-server`, `scp` và `rsync`, nên SFTP,
  sshfs, các trình khách giao diện đồ họa và sao lưu đều hoạt động qua cùng một kết nối.
- **SSH qua USB, không ADB.** Bật chia sẻ kết nối USB và bind daemon vào địa chỉ USB: cùng phiên qua cáp, nhanh và ổn định hơn wifi cho các lần truyền lớn.
- **Mọi thiết bị và trình giả lập.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Daemon được build cho Android 7.0 trở lên, các công cụ truyền tệp cho Android 9.
- **WebUI đa ngôn ngữ, tùy biến giao diện.** Giao diện hỗ trợ 22 ngôn ngữ (nhận biết văn bản viết từ
  phải sang trái cho tiếng Ả Rập và tiếng Ba Tư), với các chủ đề **Hệ thống / Tối / Sáng** và tỷ lệ
  giao diện điều chỉnh được. Mỗi lựa chọn được ghi nhớ trên thiết bị, tất cả nằm trong mục **Hiển thị** của thẻ **Cài đặt**.

## Tác nhân AI

Một điểm cuối SSH luôn thường trực biến điện thoại của bạn thành thứ mà **một tác nhân AI tự động có
thể vận hành trực tiếp**. Bất kỳ tác nhân nào có thể điều khiển một shell hay một kết nối SSH
(Claude Code, aider, một script có LLM trong vòng lặp, hệ thống tự động hóa của riêng bạn) đều có được
một phiên root thực sự trên thiết bị, qua mạng, không cần dây USB và không có cờ gỡ lỗi tự phơi bày
nào của ADB. Tác nhân thấy một shell kiểu Linux bình thường và có thể:

- đọc và chỉnh sửa tệp, thay đổi cài đặt, và quản lý mô-đun, gói và dịch vụ;
- sàng lọc log, kéo về các artifact, và chạy chẩn đoán hoặc pháp y số theo yêu cầu;
- di chuyển và đồng bộ tệp theo cả hai chiều qua `scp` / `sftp` / `rsync`, để sao lưu, di chuyển hoặc thiết lập ban đầu;
- điều khiển cả một đội thiết bị đã root từ một nơi duy nhất, mỗi thiết bị truy cập được bằng khóa riêng của nó.

Vì dự án được xây dựng để **thân thiện với AI** (một tệp cấu hình có tài liệu, một
[hợp đồng biến môi trường](patches/README.md) lúc chạy rõ ràng, các đường dẫn dễ đoán và trạng thái
dạng văn bản thuần), một tác nhân có thể tự khám phá cách dùng mà không cần đoán mò.

> **Mặc định là root, nên hãy đối xử với nó như root.** Một lần đăng nhập mặc định vào với quyền root,
> và bạn cũng có thể đăng nhập bằng một tài khoản quyền thấp hơn (`shell`, `system`), xem cảnh báo bên
> dưới. Khi trao quyền truy cập cho một tác nhân, hãy cấp cho nó thông tin đăng nhập riêng (không phải
> khóa cá nhân của bạn) và giới hạn các bind vào những mạng bạn tin tưởng (một địa chỉ VPN, hoặc
> loopback khi tác nhân chạy ngay trên thiết bị, không bao giờ là internet mở). Để giới hạn phạm vi của nó, hãy trỏ nó tới một tài khoản quyền thấp hơn như
> `shell`, tài khoản này cần đăng nhập bằng mật khẩu, còn không thì hãy giữ xác thực bằng mật khẩu ở trạng
> thái tắt. Gỡ một khóa sẽ chặn các lần đăng nhập mới, còn **Dừng** trong WebUI đóng luôn mọi phiên đang mở.

## Cài đặt

Flash tệp zip của mô-đun trong trình quản lý KernelSU, APatch hoặc Magisk (hoặc từ dòng lệnh với
`ksud module install` / `apd module install`) rồi khởi động lại thiết bị, chỉ khi đó trình quản lý mới kích hoạt mô-đun. Sau đó mở **WebUI** của nó,
đặt cổng và thêm khóa của bạn. Magisk không có WebUI riêng: hãy mở trang bằng một ứng dụng hiển thị được
WebUI của mô-đun, chẳng hạn KsuWebUIStandalone hoặc WebUI X.

## Mô hình bảo mật

### Bí mật nằm ở đâu: BFU so với AFU

`/data/adb` là bộ nhớ **mã hóa theo thiết bị (DE)**: nó được giải mã *trước khi* người dùng mở khóa
điện thoại (Before First Unlock), nên mọi thứ ở đó đều đọc được trước khi mở khóa. `/data/misc_ce` là
**mã hóa theo thông tin đăng nhập (CE)**: Android giữ nó ở dạng mã hóa cho đến khi người dùng mở khóa
(After First Unlock).

- **Chế độ AFU (mặc định, `START_IN_BFU=0`):** daemon chờ mở khóa rồi đọc host key,
  `authorized_keys` và các hash mật khẩu từ bộ nhớ CE. Bảo vệ tối đa, SSH chỉ hoạt động sau khi thiết
  bị đã được mở khóa ít nhất một lần kể từ lúc boot.
- **Chế độ BFU (`START_IN_BFU=1`):** daemon khởi động trước khi mở khóa để bạn có thể SSH vào sớm (ví
  dụ, để mở khóa thiết bị từ xa). Khi đó các bí mật của nó nằm trên bộ nhớ DE và đọc được trước khi mở
  khóa, một sự đánh đổi có chủ đích và được ghi chép rõ. Chỉ bật nó nếu bạn cần SSH trước khi mở khóa.

Chuyển chế độ trong WebUI sẽ di chuyển các khóa, mật khẩu và host key sang kho còn lại, nên không để lại thứ gì
đọc được ở chỗ cũ. Nếu bạn sửa tệp cấu hình bằng tay, hãy tự di chuyển chúng.

Chúng tôi cố ý **không** thêm lớp mã hóa riêng lên trên CE: nó đã được mã hóa bằng thông tin đăng
nhập của người dùng, và việc chồng thêm một lớp mã hóa nữa sẽ cần một khóa phải nằm ở đâu đó (trên DE
thì nó bị phơi bày, còn dẫn xuất từ thông tin đăng nhập của người dùng thì chỉ là triển khai lại CE).
Điều đó chỉ mang lại cảm giác an toàn giả tạo, chứ không phải sự bảo vệ thực sự.

### Mật khẩu

Đăng nhập bằng mật khẩu **tắt theo mặc định**, bởi một lần đăng nhập mặc định là root và khóa thì an toàn
hơn nhiều. Khi bạn thực sự đặt một mật khẩu, WebUI yêu cầu ít nhất 12 ký tự và chỉ lưu một hash,
không bao giờ lưu văn bản thuần.

## Biên dịch

Tệp nhị phân của máy chủ được build từ **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
với một bộ bản vá nhỏ, có thể kiểm tra được (xem [`patches/`](patches/)): một chuỗi định danh
trung lập/có thể cấu hình, các đường dẫn do cấu hình điều khiển cho `authorized_keys` và tệp mật khẩu,
một bản vá home phiên và login shell, `/system/bin/sh` được chấp nhận làm login shell trên Android, cùng
dấu nháy kép được escape trong `command="..."` của `authorized_keys` không còn kết thúc danh sách tùy chọn. Ngoài ra: thư mục các công cụ đóng gói kèm, được trao dưới dạng descriptor đang mở cho phiên không phải root, vốn không vào được `/data/adb`. Các tệp nhị phân được build lại cục bộ bằng `scripts/build.sh`
và được commit cùng sha256 của chúng trong `module/bin/PROVENANCE.json`, được CI kiểm tra trước khi đóng gói zip. Xem [`.github/workflows/`](.github/workflows/) và
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Cập nhật tăng dần (VDLU)

VD Dropbear đi kèm engine **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (nhúng trong `module/vdlu/`): mô-đun tự cập nhật bằng cách chỉ tải về những tệp đã thay đổi (blob định địa chỉ theo nội dung + một `manifest.json` đã ký), thay vì tải lại toàn bộ `.zip`. Hồ sơ **Hardened**: chữ ký ed25519 là bắt buộc và việc hạ cấp bị chặn, bản `.zip` đầy đủ vẫn hợp lệ như phương án dự phòng.

- **Bật theo mặc định:** nó kiểm tra feed đã ký và cài đặt những gì đã thay đổi, khi khởi động (chạy nền, không bao giờ làm nghẽn khởi động) và khi bạn mở WebUI. Cả hai công tắc đều nằm trong thẻ **Cập nhật**.
- **LIVE** (không khởi động lại): các tệp được thay thế tại chỗ. Là no-op khi không có feed nào tiếp cận được.
- **Trạng thái** trong `/data/adb/vddropbear/vdlu/`, bên ngoài mô-đun: cài đặt và các tệp đã tải sống sót qua một lần reflash, bản cập nhật đang dở thì không.
- **WebUI:** một bảng **Cập nhật** với toast tiến trình và nút hủy, chính sách mạng và chế độ im lặng.

## Tài liệu

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/vi-Home)**: tài liệu đầy đủ, có thể xem trực tuyến.
- **[Hướng dẫn sử dụng](https://github.com/VD171/VD-dropbear/wiki/vi-USER-GUIDE)**: cài đặt, khóa, mật khẩu, kết nối, truyền tệp, BFU/AFU.
- **[Cấu hình](https://github.com/VD171/VD-dropbear/wiki/vi-CONFIGURATION)**: mọi thiết lập, kèm giá trị mặc định.
- **[Kiến trúc](https://github.com/VD171/VD-dropbear/wiki/vi-ARCHITECTURE)** và **[Cấu trúc tệp](https://github.com/VD171/VD-dropbear/wiki/vi-FILE-STRUCTURE)**: cách mô-đun và daemon hoạt động, và mọi thứ nằm ở đâu.
- **[Tác nhân AI](https://github.com/VD171/VD-dropbear/wiki/vi-AI-AGENTS)**: sử dụng một tác nhân tự động qua SSH, một cách an toàn.
- **[Biên dịch](https://github.com/VD171/VD-dropbear/wiki/vi-BUILDING)**: quá trình build, và câu chuyện crypt()/biên dịch chéo của Android.
- **[Đóng góp](CONTRIBUTING.md)** và **[Bảo mật](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** và **[Quy tắc ứng xử](CODE_OF_CONDUCT.md)**.

Mỗi trang wiki cũng được dịch sang mọi ngôn ngữ trong bộ chuyển ở trên, cùng các nguồn đó nằm trong [`docs/`](docs/).
<!-- /vd-docs -->

## Xem thêm

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: giả mạo dấu vân tay thiết bị toàn cục, trên toàn thiết bị với phạm vi theo từng ứng dụng và một WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: sao lưu và khôi phục toàn bộ ứng dụng và dữ liệu bằng quyền root, điều khiển hoàn toàn từ một WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: các dịch vụ Google của bạn (RCS, Wallet, chứng thực Play Integrity), đọc trên thiết bị qua root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: một trình cài đặt sideload bằng quyền root mượt mà cho APK đơn, hàng loạt và tách, kèm nút bật/tắt trình xác minh Play Protect và giả mạo nguồn cài đặt.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: trình gỡ lỗi phương thức trên thiết bị, đọc mỗi mục bằng mọi phương thức có thể đọc nó rồi so sánh cạnh nhau.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: một engine tự cập nhật tăng dần, không cần flash, được nhúng vào các mô-đun KernelSU, APatch và Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: ngôi nhà và danh mục của hệ sinh thái Android của VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: một tập dữ liệu dấu vân tay `build.prop` của Pixel (fork của [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: dùng Telegram như một kho lưu trữ đối tượng từ một Go CLI nhỏ gọn.

## Liên hệ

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

## Giấy phép

Mã của riêng VD Dropbear theo **Apache-2.0**, xem [LICENSE](LICENSE). Mô-đun cũng đóng gói các tệp
nhị phân của bên thứ ba: [Dropbear](https://matt.ucc.asn.au/dropbear/) (kiểu MIT), `sftp-server` và
`scp` của OpenSSH (BSD), và `rsync` (GPL-3.0), mỗi thứ theo giấy phép riêng của nó, xem
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), bao gồm cả cách chúng tôi tuân thủ GPL cho rsync. Mã
Apache-2.0 của chúng tôi không bị ảnh hưởng (tệp nhị phân GPL chỉ được gộp chung, chứ không liên kết).

## Nhãn hiệu

VD Dropbear là một dự án độc lập, không chính thức, không liên kết với hay được chứng thực bởi bất kỳ
bên thứ ba nào. "Android" là nhãn hiệu của Google LLC. "SSH" là nhãn hiệu đã đăng ký của SSH
Communications Security. VD Dropbear chạy hoàn toàn trên thiết bị của bạn.

## Thẻ

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Tham gia kênh để nhận cập nhật:** @Priv8_VD https://t.me/Priv8_VD
