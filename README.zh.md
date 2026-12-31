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
  <a href="https://github.com/VD171/VD-dropbear/wiki/zh-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/zh-USER-GUIDE">用户指南</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/zh-CONFIGURATION">配置</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/zh-ARCHITECTURE">架构</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/zh-AI-AGENTS">AI 智能体</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · 中文

**一个独立、完全可配置的 [Dropbear](https://matt.ucc.asn.au/dropbear/) SSH 服务器**，以 KernelSU /
APatch / Magisk 模块的形式打包。它独立启动，不依赖任何其他模块。

> ⚠️ **登录默认会得到一个完整的 ROOT shell。** 请把它当作设备的钥匙来对待：优先使用公钥而非密码，并让端口远离公网。

## 截图

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## 为什么

Android 内置的、在自己手机上获得 shell 的方式是 ADB（USB 调试），而开启它既具侵入性又会暴露自己。
`adb_enabled` 和 `development_settings_enabled` 是所有程序都可读取的设置：任何应用、SDK 或反欺诈 /
RASP 库都能读到它们，连接会被记录，而且没有受支持的办法可以隐藏 ADB 正在开启、或曾经开启过。即便在一台原厂、未 root 的手机上，这种暴露也如影随形：要想获得 shell，你就不得不昭告天下。

VD Dropbear 是私密的替代方案。在已 root 的设备上，它为你提供一个真正的 SSH 服务器：通过网络访问的 root
shell、SFTP 和 rsync，没有 `adb_enabled` 这一破绽，没有 USB 调试标志，横幅会隐藏版本，而且凭据由你掌控。你的访问权始终属于你自己，而不是一面全局可读、设备上任何东西都能读到的「我正在被调试」的旗帜。

## 功能

- **始终只有一个守护进程。** 它在开机时以及通过管理器的 **Action** 按钮启动，你随时都可以在 WebUI 中
  **启动 / 停止 / 重启**它；绝不会有超过一个实例。
- **一切皆可配置**，在 WebUI 中（或 `/data/adb/vddropbear/config`）：
  - 端口，以及绑定到 loopback / 全部 / IPv4 / IPv6 / 指定地址
  - **在首次解锁前启动（BFU）还是仅在其后启动（AFU）**，一个开关搞定
  - 公钥和/或密码身份验证，最大验证尝试次数
  - 登录 shell、`HOME`、额外的环境变量
  - 空闲超时、keepalive、接收窗口
  - 本地 / 远程端口转发和 网关端口（默认全部**关闭**）
  - 主机密钥类型（ed25519 / ecdsa）
- **隐藏的版本横幅。** SSH 协议要求必须有*一个*横幅，因此无法将其移除，但 VD Dropbear 将其替换为一条既不透露服务器名称也不透露其版本的横幅。密钥交换仍能看出它是 Dropbear，所以隐藏的是版本，而不是软件本身。
- **以合理方式存储机密**（见[安全模型](#安全模型)）。
- **自带你自己的凭据。** 添加已授权的密钥和密码账户。登录会以你用来认证的账户身份运行：默认是 **root**，也可以是权限更低的 Android 账户（`shell`、`system`），后者需使用密码。密钥登录仅适用于 root。WebUI 要求密码至少 12 个字符，并且绝不以明文存储密码。
- **内置文件传输与同步。** 该套件附带 `sftp-server`、`scp` 和 `rsync`，因此 SFTP、sshfs、图形界面客户端和备份都能在同一个连接上运行。
- **通过 USB 的 SSH，无需 ADB。** 打开 USB 网络共享并把守护进程绑定到 USB 地址：通过数据线的同一会话，对于大文件传输比无线更快更稳定。
- **兼容每一款设备和模拟器。** `arm64-v8a`、`armeabi-v7a`、`x86`、`x86_64`。守护进程面向 Android 7.0 及更高版本构建，文件传输工具面向 Android 9 构建。
- **本地化、可换主题的 WebUI。** 界面支持 22 种语言（对阿拉伯语和波斯语可感知从右到左的书写方向），提供 **跟随系统 / 深色 / 浅色** 主题以及可调节的界面缩放。每一项选择都会记在设备上，全部都在 **设置** 标签页的 **界面** 下。

## AI 智能体

一个常驻的 SSH 端点，会把你的手机变成**自主 AI 智能体可以直接操作**的东西。任何能够驱动 shell 或 SSH
连接的智能体（Claude Code、aider、循环中带有 LLM 的脚本、你自己的自动化）都能通过网络在设备上获得一个真正的 root 会话，无需 USB 连线，也没有 ADB 那些会暴露自己的调试标志。智能体看到的是一个普通的类 Linux
shell，并且可以：

- 读取和编辑文件、切换设置，以及管理模块、软件包和服务；
- 梳理日志、拉取产物，并按需运行诊断或取证；
- 通过 `scp` / `sftp` / `rsync` 双向移动和同步文件，用于备份、迁移或初始配置；
- 从同一个地方驱动整支已 root 的设备机群，每一台都可用各自的密钥访问。

由于本项目在构建时就力求**对 AI 友好**（一个有文档的配置文件、一份明确的运行时[环境契约](patches/README.md)、
可预测的路径以及纯文本的状态），智能体无需靠猜就能弄清如何使用它。

> **默认即 root，所以请把它当作 root 来对待。** 默认登录会以 root 身份落地，你也可以用权限更低的账户（`shell`、
> `system`）登录（见下方警告）。当你把访问权交给某个智能体时，为它配一份它自己的凭据（而非你的个人密钥），
> 并把绑定限制在你信任的网络内（VPN 地址，或者当智能体就在设备上运行时用 loopback，绝不要用开放的互联网）。如果想限制它的触及范围，就让它使用像 `shell`
> 这样权限更低的账户，这需要密码登录，否则请让密码验证保持关闭。移除密钥会阻止新的登录，而 WebUI 中的
> **停止** 还会关闭所有已打开的会话。

## 安装

在 KernelSU、APatch 或 Magisk 管理器中刷入模块 zip（或在命令行用 `ksud module install` /
`apd module install`），然后重启，管理器会在此时激活它。之后打开它的 **WebUI**，设置端口并添加你的密钥。
Magisk 没有自带的 WebUI：请用能够承载模块 WebUI 的应用打开该页面，例如 KsuWebUIStandalone 或 WebUI X。

## 安全模型

### 机密存放在哪里：BFU 对比 AFU

`/data/adb` 是**设备加密（DE）**存储：它在用户解锁手机*之前*就被解密（首次解锁前，Before First Unlock），
所以那里的任何东西在解锁前都是可读的。`/data/misc_ce` 则是**凭据加密（CE）**存储：Android 会一直保持其加密状态，直到用户解锁（首次解锁后，After First Unlock）。

- **AFU 模式（默认，`START_IN_BFU=0`）：** 守护进程等待解锁，然后从 CE 存储读取其主机密钥、`authorized_keys`
  和密码哈希。保护程度最高；SSH 仅在设备自开机以来至少解锁过一次之后才能工作。
- **BFU 模式（`START_IN_BFU=1`）：** 守护进程在解锁前就启动，以便你能提前通过 SSH 连入（例如远程解锁设备）。
  此时它的机密存放在 DE 存储上，在解锁前可读，这是一种有意为之且有文档记录的取舍。只有在你确实需要解锁前
  SSH 时才启用它。

在 WebUI 中切换模式会把密钥、密码和主机密钥移到另一个存储中，因此不会留下任何可读的内容。如果你手动编辑配置文件，
请自行移动它们。

我们有意**不**在 CE 之上叠加我们自己的加密：它已经用用户的凭据加密过了，而再套一层加密就需要一把必须存放在某处的密钥（放在 DE 上会被暴露；从用户凭据派生它则不过是在重新实现一遍 CE）。那只会带来虚假的安全感，而非真正的保护。

### 密码

密码登录**默认关闭**，因为登录默认即 root，而密钥要安全得多。当你确实要设置密码时，WebUI 要求至少 12 个字符，并且只存储一个哈希，绝不存明文。

## 构建

服务器二进制文件从**上游 [mkj/dropbear](https://github.com/mkj/dropbear)** 构建，带有一小套可审计的
补丁（见 [`patches/`](patches/)）：一个中性/可配置的身份字符串、为 `authorized_keys` 和密码文件提供的由
配置驱动的路径、一个会话主目录和登录 shell 补丁、在 Android 上接受 `/system/bin/sh` 作为登录 shell，以及让
`authorized_keys` 的 `command="..."` 中的转义引号不再结束选项列表。此外：将随附工具的文件夹作为已打开的描述符交给无法进入 `/data/adb` 的非 root 会话。二进制文件在本地用 `scripts/build.sh` 重新构建后提交，其 sha256 记录在
`module/bin/PROVENANCE.json` 中，CI 在打包 zip 之前会校验。见 [`.github/workflows/`](.github/workflows/) 和 [`CONTRIBUTING.md`](CONTRIBUTING.md)。

## 增量更新（VDLU）

VD Dropbear 内置 **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** 引擎（随附于 `module/vdlu/`）：模块只拉取发生变化的文件来更新自身（按内容寻址的 blob + 一个带签名的 `manifest.json`），而不是重新下载整个 `.zip`。**Hardened** 配置：ed25519 签名为强制项，降级被阻止，完整的 `.zip` 仍作为回退保持有效。

- **默认开启：** 它会在开机时（后台运行，绝不拖慢开机）以及你打开 WebUI 时检查已签名的订阅源，并安装发生变化的内容。两个开关都在 **更新** 标签页中。
- **LIVE**（无需重启）：文件就地替换。当没有任何订阅源可达时为 no-op。
- **状态**位于 `/data/adb/vddropbear/vdlu/`，在模块之外：设置和已下载的文件在重新刷入后仍会保留，进行中的更新不会保留。
- **WebUI：** 一个 **更新** 面板，带进度提示和取消、网络策略以及静默模式。

## 文档

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/zh-Home)**：完整文档，可在线浏览。
- **[用户指南](https://github.com/VD171/VD-dropbear/wiki/zh-USER-GUIDE)**：安装、密钥、密码、连接、文件传输、BFU/AFU。
- **[配置](https://github.com/VD171/VD-dropbear/wiki/zh-CONFIGURATION)**：每一项设置及其默认值。
- **[架构](https://github.com/VD171/VD-dropbear/wiki/zh-ARCHITECTURE)** 和 **[文件结构](https://github.com/VD171/VD-dropbear/wiki/zh-FILE-STRUCTURE)**：模块与守护进程如何工作，以及各文件的位置。
- **[AI 智能体](https://github.com/VD171/VD-dropbear/wiki/zh-AI-AGENTS)**：安全地通过 SSH 使用自主智能体。
- **[构建](https://github.com/VD171/VD-dropbear/wiki/zh-BUILDING)**：构建，以及 Android crypt()/交叉编译的故事。
- **[贡献](CONTRIBUTING.md)** 和 **[安全](SECURITY.md)**。
- **[Changelog](CHANGELOG.md)** 和 **[行为准则](CODE_OF_CONDUCT.md)**。

每个 wiki 页面也都翻译成了上方切换器中的每一种语言；相同的源文件位于 [`docs/`](docs/)。
<!-- /vd-docs -->

## 另见

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: 对整个设备进行全局设备指纹伪装，支持按应用范围和 WebUI。
- **[VDBackup](https://github.com/VD171/VD-Backup)**: 以 root 权限完整备份和恢复应用与数据，全部通过 WebUI 操作。
- **[VDGoogle](https://github.com/VD171/VD-Google)**: 你的 Google 服务（RCS、Wallet、Play Integrity 认证），在设备上通过 root 读取。
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: 一款顺畅的 root 侧载安装器，支持单个、批量和分割 APK，带 Play Protect 验证器开关和安装来源伪装。
- **[VDInfos](https://github.com/VD171/VD-Infos)**: 一款设备方法调试器，用每一种能读取某项数据的方法读取它，并将结果并排比较。
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: 一个嵌入 KernelSU、APatch 和 Magisk 模块、无需刷入的增量自更新引擎。
- **[VDModules](https://github.com/VD171/VD-Modules)**: VD171 的 Android 生态系统的家园与目录。
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: 一个 Pixel `build.prop` 指纹数据集（[@T3SL4](https://github.com/0x11DFE) 的分支）。
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: 通过一个小巧的 Go CLI 把 Telegram 用作对象存储。

## 联系方式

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

## 许可证

VD Dropbear 自身的代码采用 **Apache-2.0**，见 [LICENSE](LICENSE)。该模块还捆绑了第三方二进制文件：
[Dropbear](https://matt.ucc.asn.au/dropbear/)（MIT 风格）、OpenSSH 的 `sftp-server` 和 `scp`（BSD），
以及 `rsync`（GPL-3.0），各自遵循其自身的许可证，见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)，
其中包括我们如何为 rsync 遵守 GPL。我们的 Apache-2.0 代码不受影响（GPL 二进制文件只是聚合在一起，并未链接）。

## 商标

VD Dropbear 是一个独立的非官方项目，不隶属于任何第三方，也未获其背书。「Android」是 Google LLC 的商标。
「SSH」是 SSH Communications Security 的注册商标。VD Dropbear 完全在你的设备上运行。

## 标签

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **加入频道以获取更新：** @Priv8_VD https://t.me/Priv8_VD
