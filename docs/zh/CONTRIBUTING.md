<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Contributing guide.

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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · 中文

---

# 为 VD Dropbear 做贡献

感谢你的关注。这是一个小而对安全敏感的项目（它会交出 root），因此改动会在这一前提下接受审阅。

## 仓库布局

```
module/     可安装的 KernelSU / APatch / Magisk 模块（脚本、WebUI、配置、安装程序）
patches/    应用在上游 Dropbear 之上的补丁集（对 SSH 服务器的全部改动）
build/      脚本解包上游源码以供构建的位置（不提交）
scripts/    构建和维护辅助脚本
tools/      测试和开发者工具
.github/    CI 工作流以及 issue/PR 模板
docs/       文档（同步到 wiki）
```

## 构建

二进制文件从 **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** 加上 `patches/` 中的补丁构建，提交在
`module/bin/` 下，CI 只按 `module/bin/PROVENANCE.json` 核对它们。要在本地构建，你需要 Android NDK：

```sh
scripts/build.sh            # 获取所跟踪的上游版本，应用补丁，构建全部四种 ABI
```

补丁集被有意保持最小且可审计：一个中性/可配置的身份字符串、用于 `authorized_keys` 和密码文件的由配置驱动的路
径、一个会话主目录和登录 shell 补丁、接受 `/system/bin/sh` 作为登录 shell，以及对 `authorized_keys` 选项列表中转义引号的处理。请保持新补丁短小、带文档，并在 PR 中给出理由。

## Pull request

- 每个 PR 一处逻辑改动；描述动机和安全影响。
- 匹配现有的 shell 风格（POSIX `sh` / Android `mksh`；不使用 bashisms）。
- 每个文件都带有包含 SPDX 行的项目横幅，请保留它，并将其复制到新文件中。
- 如果修改了 WebUI 或启动逻辑，请运行 `python3 tools/webui-test.py` 和 `sh tools/rollback-test.sh`，并为你修复的问题添加一个用例。
- 对任何真实、对用户可见的改动，在 [`CHANGELOG.md`](../../CHANGELOG.md) 的 `[Unreleased]` 下进行更新。
- 提交 PR 即表示你同意按项目的 [Apache-2.0](../../LICENSE) 许可证授权你的贡献。

## 翻译

README 和文档以多种语言维护（`README.<lang>.md`）。英文是事实来源；译文随之而动。如果你改进某份译文或新增一种语言，请保持结构和章节锚点与英文版本完全一致。

## 报告缺陷和安全问题

缺陷和功能请求请使用 issue 模板。对任何可能危及设备的问题，请遵循 [`SECURITY.md`](SECURITY.md)，私下报告，
而不是开一个公开 issue。

<!-- doc-footer -->

---

> _本文档由 Claude (Anthropic) 生成，并由 VD171 维护。欢迎修正和改进，请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。_
