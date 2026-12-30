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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · 中文

---

# 安全策略

## 唯一需要理解的一点

VD Dropbear 会启动一个 SSH 服务器，而**登录默认就会进入 root shell**。因此，你设备的安全等同于这台服务器的配置和凭据的安全。请：

- **优先使用公钥而非密码。** 密码登录默认关闭。
- 如果你必须使用密码，请使用一个强密码，WebUI 要求至少 12 个字符，并且只存储一个哈希。
- **不要把端口暴露到公共互联网。** 绑定到可信的 LAN 或 VPN 地址。loopback 只能从设备自身访问，而设备上的每个应用都能访问它。
- 理解 **BFU 的权衡**：启用解锁前启动会把主机密钥和凭据放到设备加密存储上，在设备解锁之前即可读取。
  除非你需要解锁前的 SSH，否则请保持其关闭。
- 除非需要，否则保持转发关闭（它默认关闭）。

## VD Dropbear 为帮助你所做的

- 一个中性的横幅，既不透露服务器名称也不透露其版本。密钥交换仍能看出它是 Dropbear，所以隐藏的是版本，而不是软件本身。
- 凭据默认存放在凭据加密存储上（只有在你解锁后才解密）。
- SSH 守护进程不会发起自身的网络调用、没有遥测、没有分析统计。增量更新器（VDLU）**默认开启**：在开机时以及打开 WebUI 时，它会从 git.digtvbg.com 下载其已签名的订阅源，并安装发生变化的内容。要停止这一行为，请在 **更新** 标签页中关闭两个开关。

## 受支持的版本

安全修复会落在最新的发布版上。服务器二进制文件跟踪上游 Dropbear；上游的安全发布会由人工重新构建并提交，
然后在下一个发布版中发出。

## 报告漏洞

请私下报告安全问题，而不是在公开 issue 中：

- **E-mail：** vd.priv8@pm.me
- **Telegram：** [@VD_Priv8](https://t.me/VD_Priv8)

请附上版本、描述，以及（最好有）复现方式。你会收到一份确认，我们会与你协调修复和披露的时间线。对于 Dropbear
本身的漏洞，也请向上游报告：<https://matt.ucc.asn.au/dropbear/>。

<!-- doc-footer -->

---

> _本文档由 Claude (Anthropic) 生成，并由 VD171 维护。欢迎修正和改进，请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。_
