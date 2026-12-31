<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   File structure.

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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · 中文

---

# 文件结构

## 在仓库中

```
VD-dropbear/
├── module/                # 可安装的模块
│   ├── module.prop        # id、名称、版本
│   ├── service.sh         # 开机入口（BFU/AFU 启动策略）
│   ├── action.sh          # 管理器 Action 按钮：启动守护进程或报告其状态
│   ├── customize.sh       # 安装时的设置
│   ├── uninstall.sh       # 卸载时停止守护进程
│   ├── sepolicy.rule      # SELinux 规则（无需任何规则，已有文档）
│   ├── update.json        # 供管理器检查更新的版本信息
│   ├── common/
│   │   ├── vddropbear.sh  # 核心库（配置、机密存储、守护进程、argv）
│   │   ├── vddb-webui.sh  # WebUI 后端（页面调用的命令）
│   │   └── config.default # 随包提供的默认配置（已有文档）
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # 页面逻辑
│   │   ├── styles.css     # 页面样式
│   │   ├── lang/          # 界面文本，每种语言一个文件
│   │   ├── vdlu-i18n/     # 更新面板的文本，每种语言一个文件
│   │   └── assets/        # 徽标
│   ├── bin/<abi>/         # 已提交的 SSH 二进制文件（sha256 见 bin/PROVENANCE.json）
│   ├── vdlu/              # 更新程序引擎、其校验器和受信任的密钥
│   ├── licenses/          # 随附二进制文件的许可证
│   ├── .vd/               # 刷入 zip 时运行的完整性检查
│   └── META-INF/          # Magisk/KSU 安装器桩
├── patches/               # 相对于上游 Dropbear 的可审计补丁 + localoptions.h
├── scripts/
│   ├── build.sh           # 为所有 ABI 构建守护进程
│   ├── build-bundles.sh   # 为所有 ABI 构建 sftp-server、scp、rsync
│   ├── preflight.sh       # 发布前须通过的检查
│   └── repack-baseline.sh # 打包并签名更新程序清单
├── tools/
│   ├── webui-test.py      # WebUI 的浏览器测试
│   ├── rollback-test.sh   # 设置回滚和开机重试测试
│   └── screenshots/       # WebUI 截图生成器
├── docs/                  # 文档（本文件夹）+ 按语言划分的子目录
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # CI 使用的检查和生成器
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # 固定的上游 Dropbear 标签
```

## 运行时（在设备上，而非仓库中）

```
/data/adb/vddropbear/
├── config              # 你（或 WebUI）编辑的实时配置
├── config.good         # 最近一次启动成功的配置
├── config.failed       # 最近一次被拒绝的配置，另行保存
├── bin/                # 适用于此 ABI 的随附工具的副本（每次启动时检查）
├── state/daemon.log    # 守护进程日志
├── vdlu/               # 更新程序的设置和状态
└── secret/             # 机密，仅当 START_IN_BFU=1 时（设备加密）

/data/misc_ce/0/vddropbear/
└── secret/             # 默认存放机密的位置（凭据加密，仅 AFU）
    ├── hostkey_<type>  # 主机密钥
    ├── authorized_keys # 公钥
    └── passwd          # 密码哈希（PBKDF2）
```

运行时配置和机密在你卸载时会被有意保留，因此重新安装会保留你的设置和密钥。若要清除它们，请手动删除那些目录。守护进程日志和更新器的工作文件（下载内容、回滚副本）会被删除。更新器自身的设置会保留。`bin/` 中的工具副本也会被删除。

<!-- doc-footer -->

---

> _本文档由 Claude (Anthropic) 生成，并由 VD171 维护。欢迎修正和改进，请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)。_
