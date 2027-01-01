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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · 中文

---

# 配置

设置存放在 `/data/adb/vddropbear/config` 中（安装时从 `module/common/config.default` 初始填充）。**WebUI**
会替你编辑这个文件；你也可以手动编辑它。它以 shell 方式被 source，因此请使用 `KEY=value`，`=` 两侧不留空格，包含空格或 `;` 的值要加引号。设置并非机密，存放在设备加密存储中；机密（主机密钥、已授权的密钥、密码哈希）存放在机密存储中，
绝不在此处。

通过重启守护进程来应用更改（WebUI 的 **保存并重启** 会执行此操作）。最近一次真正启动成功的配置保存在
`config.good` 中：当新配置无法启动时，端口、绑定、接收窗口、主机密钥类型和 `START_IN_BFU` 会从那里恢复。这些值的范围可能比新值更宽，
因此此时某项登录或转发权限只有在新旧两份配置都允许时才会保持开启。

## 常规

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `ENABLED` | `1` | 允许守护进程运行。`0` 会阻止一切启动（开机、Action、WebUI），应用后会停止正在运行的守护进程及其会话。 |
| `START_IN_BFU` | `0` | `0`：仅在首次解锁后启动（AFU）；机密保留在凭据加密（CE）存储中。`1`：也在首次解锁前启动（BFU）；机密存放在设备加密（DE）存储中，解锁前即可读取。在 WebUI 中更改会移动这些机密，手动编辑则不会。 |
| `PORT` | `2222` | 默认监听端口（各绑定的端口可在 `LISTEN_ADDRESSES` 中覆盖它）。 |

## 监听 / 绑定（可组合）

允许任意组合；所选的绑定会被合并。如果你把全部清空，VD Dropbear 会绑定 loopback，而不是每个接口。

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | 监听 `127.0.0.1` / `::1`。如果只开启这一项，其他机器都无法连接，但设备上的每个应用仍然可以。 |
| `LISTEN_ALL` | `0` | 在每个接口上监听（`0.0.0.0` / `::`）；会暴露设备。 |
| `LISTEN_IPV4` | `1` | 包含 IPv4 绑定。 |
| `LISTEN_IPV6` | `1` | 包含 IPv6 绑定。 |
| `LISTEN_ADDRESSES` | `""` | 额外的特定绑定，以逗号分隔：`addr`（使用 `PORT`）或 `addr:port`，IPv4 或 IPv6。 |

开机时，尚不存在的地址（例如 Wi-Fi 仍在连接）一旦出现，守护进程会自行绑定，无论它是在等这个地址才能启动，还是已经在其他地址上运行。手动启动后，状态会显示它未能监听的地址：地址出现后请重启守护进程。只检查 IPv4 地址：只要守护进程还在其他地址上运行，缺少的 IPv6 地址既不会显示，也不会重试。

> **通过 USB 的 SSH（无需 wifi，无需 ADB）。** 打开手机的 **USB 网络共享**，在 `LISTEN_ALL` 关闭的情况下，把它的 USB 地址（用 `ip addr` 查看，较新的 Android 版本会更改它）加入 `LISTEN_ADDRESSES`。这样守护进程只能通过数据线访问，对于大文件传输通常比无线更快更稳定。
> 地址在守护进程启动时绑定，因此请先打开网络共享，再按 **保存并重启**。

## 标识

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | 当 `IDENT_STRING` 有效时使用它。其他任何情况下横幅都是中性的（`SSH-2.0-ssh`），`0` 也绝不会透露版本。 |
| `IDENT_STRING` | `""` | 自定义标识：`SSH-2.0-` 加一个名称，少于 64 个字符，不含空格或更多的 `-`。留空或无效则使用中性的默认值。 |

## 认证

登录会以你用于认证的账户身份运行：默认为 **root**，也可以是权限更低的账户（`shell`）。密钥是默认方式，且只能以 root 身份登录，`shell` 需要密码。密码则需主动启用。

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | 允许公钥登录（读取机密存储中的已授权的密钥）。 |
| `PASSWORD_AUTH` | `0` | 允许密码登录。关闭时，守护进程将在禁用密码认证的情况下启动。 |
| `MAX_AUTH_TRIES` | `3` | 每个连接允许的失败尝试次数。`0`、留空或无效值均表示 `3`。 |

## 会话 / 环境

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | 登录 shell（绝对路径）。留空则使用账户默认值。 |
| `HOME_DIR` | `/data/adb` | 会话的 `HOME` 和起始目录（绝对路径）。留空则使用 root 的主目录（`/`）。只有 root 能进入默认目录。 |
| `PASS_ENV` | `1` | 会话会继承守护进程的平台环境（`BOOTCLASSPATH` 等）。通过 SSH 运行并调用 Android 框架（`am`、`content`、`pm`）的 root 操作工具需要它。 |
| `EXTRA_ENV` | `""` | 额外环境变量，`'K=V;K2=V2'`（需开启 `PASS_ENV`）。不符合 `NAME=value` 形式的条目会被跳过。以 `DROPBEAR_` 开头的名称会被忽略。 |
| `IDLE_TIMEOUT` | `0` | 空闲 N 秒后断开连接。`0` 表示禁用。 |
| `KEEPALIVE` | `0` | 每 N 秒发送一次 keepalive。`0` 表示禁用。 |
| `RECEIVE_WINDOW` | `""` | Dropbear 接收窗口大小。留空则使用默认值。 |

## 转发（默认关闭）

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | 允许本地（`-L`）端口转发。 |
| `ALLOW_REMOTE_FORWARD` | `0` | 允许远程（`-R`）端口转发。 |
| `GATEWAY_PORTS` | `0` | 允许被转发的远程端口绑定到所有接口（需开启 `ALLOW_REMOTE_FORWARD`）。 |

## 主机密钥

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | 主机密钥类型：`ed25519` 或 `ecdsa`。首次启动时生成到机密存储中。 |

> **RSA 已不再作为主机密钥类型**：其旧式 `ssh-rsa`（SHA-1）签名不安全，而 `ed25519` 和 `ECDSA` 更现代，强度和速度都高得多。

> **由 v1.17 之前的版本生成的 `ecdsa` 主机密钥**来自一个密钥生成方式存在缺陷的 Dropbear
> （CVE-2026-146431）。请从机密存储中删除 `hostkey_ecdsa` 并重启守护进程，以获得新的密钥。

## 机密存储

此处不作配置，由 `START_IN_BFU` 决定：

- **AFU（默认）：** `/data/misc_ce/0/vddropbear/secret`：凭据加密，仅在你解锁设备后才可用。
- **BFU：** `/data/adb/vddropbear/secret`：设备加密，首次解锁前即可读取。

它保存主机密钥、`authorized_keys` 以及 `passwd` 哈希文件。密码哈希格式见
[BUILDING.md](BUILDING.md)。

## 更新程序

**更新** 标签页将自己的设置保存在 `/data/adb/vddropbear/vdlu/config` 中：

| 键 | 默认值 | 含义 |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | 打开 WebUI 时检查并安装更新。 |
| `auto_on_reboot` | `1` | 每次开机时执行同样的操作，即使守护进程已禁用。设为 `0` 时，已在等待重启的更新仍会完成。 |
| `silent_update` | `0` | 不显示重启栏。 |
| `boot_retry_interval` | `30` | 开机时没有网络、没有 `net_policy` 允许的网络或连接中断时，两次尝试之间的秒数。只要网络仍在，每次请求失败后等待时间加倍，最长 15 分钟。 |
| `boot_retry_minutes` | `1440` | 持续尝试的时长（分钟）。`0` 表示禁用重试。 |
| `net_policy` | `any` | 允许用于下载的网络：`any`、`wifi` 或 `mobile`。对新版本的小型检查可在任何网络上运行。 |
| `source` | 公共订阅源 | 从何处读取已签名的订阅源。 |
| `channel` | `stable` | 订阅源的发布渠道。只有 `stable`。 |
| `profile` | `hardened` | 必须有签名，并阻止降级。请保持原样。 |

更新器绝不会更改它自己的文件（模块的 `vdlu/` 文件夹）：新的引擎或签名密钥只能通过安装 `.zip` 获得。
新的守护进程二进制文件会在守护进程下次重启时生效。

将两个 `auto_` 键都设为 `0`，除非你按下按钮，否则模块不会发出任何网络请求。

## 界面首选项

WebUI 的语言、主题和界面缩放**不**属于本配置的一部分。它们是个人显示设置，由 WebUI 保存在设备上，并在其 **设置** 标签页的 **界面** 下选择，不会影响守护进程或配置文件。参见[用户指南](USER-GUIDE.md)。

<!-- doc-footer -->

---

> _本文档由 Claude (Anthropic) 生成，并由 VD171 维护。欢迎修正和改进，请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。_
