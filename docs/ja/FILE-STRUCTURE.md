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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · 日本語 · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# ファイル構成

## リポジトリ内

```
VD-dropbear/
├── module/                # インストール可能なモジュール
│   ├── module.prop        # id、名前、バージョン
│   ├── service.sh         # ブートエントリ (BFU/AFU の起動ポリシー)
│   ├── action.sh          # マネージャーの Action ボタン: デーモンを起動するか、その状態を報告する
│   ├── customize.sh       # インストール時のセットアップ
│   ├── uninstall.sh       # 削除時にデーモンを停止する
│   ├── sepolicy.rule      # SELinux ルール (必要なものはなし、ドキュメント化済み)
│   ├── update.json        # マネージャーの更新確認用のバージョン情報
│   ├── common/
│   │   ├── vddropbear.sh  # コアライブラリ (設定、シークレットストア、デーモン、argv)
│   │   ├── vddb-webui.sh  # WebUI バックエンド (ページが呼び出すコマンド)
│   │   └── config.default # 同梱のデフォルト設定 (ドキュメント化済み)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # ページのロジック
│   │   ├── styles.css     # ページのスタイル
│   │   ├── lang/          # インターフェースの文字列、言語ごとに 1 ファイル
│   │   ├── vdlu-i18n/     # アップデートパネルの文字列、言語ごとに 1 ファイル
│   │   └── assets/        # ロゴ
│   ├── bin/<abi>/         # コミット済みの SSH バイナリ (再現可能であることを証明するため CI が再ビルドする)
│   ├── vdlu/              # アップデーターのエンジン、検証ツール、信頼済みの鍵
│   ├── licenses/          # 同梱バイナリのライセンス
│   ├── .vd/               # zip をフラッシュするときに実行される整合性チェック
│   └── META-INF/          # Magisk/KSU インストーラースタブ
├── patches/               # upstream Dropbear に対する監査可能なパッチ + localoptions.h
├── scripts/
│   ├── build.sh           # すべての ABI 向けにデーモンをビルドする
│   ├── build-bundles.sh   # すべての ABI 向けに sftp-server, scp, rsync をビルドする
│   ├── preflight.sh       # リリース前に合格すべきチェック
│   └── repack-baseline.sh # アップデーターのマニフェストをまとめて署名する
├── tools/
│   ├── webui-test.py      # WebUI のブラウザテスト
│   ├── rollback-test.sh   # 設定ロールバックと起動時の再試行のテスト
│   └── screenshots/       # WebUI スクリーンショットの生成ツール
├── docs/                  # ドキュメント (このフォルダ) + 言語ごとのサブディレクトリ
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # CI が使うチェックと生成ツール
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # 固定された upstream Dropbear のタグ
```

## 実行時（デバイス上、リポジトリ内ではない）

```
/data/adb/vddropbear/
├── config              # あなた (または WebUI) が編集するライブ設定
├── config.good         # 最後に起動した設定
├── config.failed       # 最後に拒否された設定 (別に保管)
├── bin/                # この ABI 向け同梱ツールのコピー（起動のたびに確認）
├── state/daemon.log    # デーモンのログ
├── vdlu/               # アップデーターの設定と状態
└── secret/             # シークレット、START_IN_BFU=1 の場合のみ (デバイス暗号化)

/data/misc_ce/0/vddropbear/
└── secret/             # デフォルトのシークレット (認証情報で暗号化、AFU のみ)
    ├── hostkey_<type>  # ホスト鍵
    ├── authorized_keys # 公開鍵
    └── passwd          # パスワードハッシュ (PBKDF2)
```

ランタイムの設定とシークレットは、アンインストールしても意図的に保持されるため、再インストールしても設定と鍵はそのまま残ります。消去するには、それらのディレクトリを手で削除してください。デーモンのログとアップデーターの作業ファイル（ダウンロード、ロールバック用のコピー）は削除されます。アップデーター自体の設定は残ります。`bin/` にあるツールのコピーも削除されます。

<!-- doc-footer -->

---

> _このドキュメントは Claude (Anthropic) で生成され、VD171 によって保守されています。修正や改善を歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。_
