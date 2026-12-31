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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · 中文

---

# 用户指南

VD Dropbear 为你已 root 的设备提供一个私有的 SSH 服务器。本指南带你从安装走到一个可用的连接，包括文件传输和首次解锁前（BFU）模式。

> **登录默认就是一个完整的 root shell。** 请优先使用密钥而非密码，只绑定到你信任的网络，并且没有理由就绝不把端口暴露到开放的互联网。

## 1. 安装

在 **KernelSU**、**APatch** 或 **Magisk** 管理器中刷入模块的 zip（或在 shell 中用
`ksud module install` / `apd module install`），然后重启，管理器会在此时激活它。之后打开模块的 **WebUI**。
Magisk 没有自带的 WebUI：请用能够承载模块 WebUI 的应用打开该页面，例如 KsuWebUIStandalone 或 WebUI X。

## 2. 添加一个密钥（推荐）

在 WebUI 的 **已授权的密钥** 下，粘贴你的公钥（`ssh-ed25519 AAAA... you@host`）并按 **添加密钥**。密钥是默认方式，也是最安全的进入途径。

如果你还没有密钥，可在你的电脑上生成一个：

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # 把这个粘贴到 WebUI 中
```

## 3. 或者设置一个密码

密码登录默认关闭（登录默认就是 root，所以更推荐密钥）。要启用它，请在设置中打开 **密码登录**，然后在
**密码账户** 下为登录用户设置一个密码。哈希会在你的浏览器中用 PBKDF2 计算；密码本身从不离开页面。

## 4. 选择端口以及在哪里监听

在 **设置** 下，设置 **端口** 并选择各个绑定。默认情况下 VD Dropbear 只在 **loopback** 上监听，其他机器都无法访问。要用于你的 LAN
或 VPN，请把设备在该网络中的地址添加到 **额外绑定**。除非你了解其中的暴露风险，否则请避免 **在所有接口上监听**。

按 **保存并重启** 以应用。已打开的 SSH 会话在重启后会保留。如果守护进程无法使用新的端口或地址启动，它会恢复到上一次可用的端口和地址上监听，密码和转发选项则采用新旧两者中更严格的一方，WebUI 会对此给出提示。

## 5. 连接

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`、`scp` 和 `rsync` 均已随附打包，因此 SFTP、`sshfs`、GUI 客户端和备份都能通过同一个连接工作。

### 通过 USB 连接（无需 wifi，无需 ADB）

若要完全不经过网络、获得更快更稳定的传输，可用 **USB 网络共享（USB tethering）**通过数据线连接守护进程，无需 ADB 或 USB 调试：

1. 插上数据线，然后在手机上打开 **USB 网络共享**（设置 -> 网络 -> 热点与网络共享）。
2. 手机会加入一个仅限 USB 的小型网络。用 `ip addr` 查看它的地址：较旧的 Android 版本始终使用
   `192.168.42.129`，较新的版本每次都会选用不同的地址。
3. 保持网络共享开启，在上面的第 4 步中，把该地址加到**额外绑定**（`LISTEN_ADDRESSES`）里，并让**所有接口**保持关闭，这样守护进程只通过数据线响应。

然后连接 USB 地址，而不是无线地址：

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

请将 `192.168.42.129` 替换为你的设备显示的地址。


## 6. 首次解锁前（BFU）

默认情况下，守护进程只在你解锁设备一次**之后**（AFU）才启动，因为它的机密存放在凭据加密存储上。这种保护需要在锁屏上设置 PIN、图案或密码。如果你需要在首次解锁**之前**使用 SSH（例如在重启后远程解锁一台设备），请打开
**首次解锁前启动 (BFU)**。WebUI 随后会把密钥、密码和主机密钥移到设备加密存储上，在解锁前即可读取：这是一个有意的、有文档记录的权衡。将其关闭会把它们移回。参见 README 中的[安全模型](../../README.zh.md#安全模型)。

## 7. 控制守护进程

- **WebUI：** **启动**、**重启**（保留已打开的会话）、**停止**（同时关闭会话），以及实时状态（运行中、PID、端口、模式、主机密钥指纹）。
- **管理器 Action 按钮：** 启动守护进程，若已在运行则报告其状态。
- 它也会在开机时自动运行（除非你将其禁用）。

## 8. 个性化界面

位于 **设置** 顶部的 **界面** 部分可以把 WebUI 调整成适合你的样子，而不触碰守护进程：

- **语言。** 从 22 种语言中选择。布局会自动适配从右到左的文字（阿拉伯语、波斯语）。
- **主题。** 在 **跟随系统**（跟随设备）、**深色** 和 **浅色** 之间切换。
- **界面缩放。** 把整个界面放大或缩小，以适合你的屏幕。

每一项选择都会存储在设备上，并在你下次打开 WebUI 时应用。这些都不会改变 SSH 守护进程的运行方式。

## 9. 更新

模块会从已签名的订阅源自行更新，此功能**默认开启**：它会在开机时以及你打开 WebUI 时检查并安装。**更新**
标签页中有两个开关、手动检查、网络策略（任意、仅 Wi-Fi、仅移动数据）以及静默模式。所有键的说明参见
[配置](CONFIGURATION.md)。

## 故障排查

- **它无法启动。** 检查 `/data/adb/vddropbear/state/daemon.log`。确认 **启用** 已开启，并且主机密钥能够被生成。如果开机时它监听的地址还不存在，一旦其中一个出现，它就会自行启动。
- **密钥被拒绝。** 确认公钥那一行与你的客户端所提供的完全一致，并且用户名是 `root`：密钥登录仅适用于 root。
- **无法从另一台机器连接。** 你多半仍然只绑定到了 loopback，请将设备的地址添加到 **额外绑定**，然后按 **保存并重启**。
- **SFTP/scp 失败但 shell 正常。** 文件传输工具面向 Android 9 及更高版本构建。它们也适用于 `shell` 和 `system`：这样的会话从 `/` 开始，并使用完整路径。WebUI 状态会显示检测到的 ABI。

<!-- doc-footer -->

---

> _本文档由 Claude (Anthropic) 生成，并由 VD171 维护。欢迎修正和改进，请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。_
