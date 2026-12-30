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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · 日本語 · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# VD Dropbearへの貢献

関心をお寄せいただきありがとうございます。これはrootを手渡す、小さくセキュリティに敏感なプロジェクトです。そのため変更はその点を念頭に置いてレビューされます。

## リポジトリの構成

```
module/     インストール可能な KernelSU / APatch / Magisk モジュール (スクリプト、WebUI、設定、インストーラー)
patches/    upstream の Dropbear に適用するパッチセット (SSH サーバーへの変更はこれだけ)
build/      スクリプトがビルド用に upstream のソースを展開する場所 (コミットされない)
scripts/    ビルドと保守の補助スクリプト
tools/      テストと開発者向けツール
.github/    CI ワークフローと issue/PR テンプレート
docs/       ドキュメント (wiki にもミラーされる)
```

## ビルド

バイナリは、**upstreamの [mkj/dropbear](https://github.com/mkj/dropbear)** に `patches/` 内のパッチを加えたものからビルドされ、`module/bin/` 以下にコミットされます。CIはそれらを `module/bin/PROVENANCE.json` と照合するだけです。ローカルでビルドするにはAndroid NDKが必要です：

```sh
scripts/build.sh            # 追跡中の upstream を取得し、パッチを適用し、4 つの ABI すべてをビルドする
```

パッチセットは意図的に最小限で監査可能に保たれています：中立／設定可能なアイデンティティ文字列、`authorized_keys` とパスワードファイルの設定駆動のパス、セッションのホームとログインシェルのパッチ、`/system/bin/sh` をログインシェルとして受け入れるパッチ、そして `authorized_keys` のオプションリスト内のエスケープされた引用符のパッチです。新しいパッチは小さく、文書化し、PRで正当化してください。

## プルリクエスト

- 1つのPRにつき論理的な変更は1つ；動機とセキュリティへの影響を説明してください。
- 既存のシェルスタイルに合わせてください（POSIX `sh` / Android `mksh`；bashism禁止）。
- どのファイルにもSPDX行を含むプロジェクトのバナーがあります。それを保ち、新しいファイルにもコピーしてください。
- WebUIや起動ロジックを変更した場合は、`python3 tools/webui-test.py` と `sh tools/rollback-test.sh` を実行し、修正した内容のケースを追加してください。
- 実際にユーザーから見える変更については、[`CHANGELOG.md`](../../CHANGELOG.md) の `[Unreleased]` を更新してください。
- PRを提出することで、あなたの貢献をプロジェクトの [Apache-2.0](../../LICENSE) ライセンスの下で提供することに同意したものとみなされます。

## 翻訳

READMEとドキュメントは多くの言語で維持されています（`README.<lang>.md`）。英語が真実の源であり、翻訳はそれに従います。翻訳を改善したり言語を追加したりする場合は、構造とセクションのアンカーを英語版と同一に保ってください。

## バグとセキュリティ問題の報告

バグと機能要望にはissueテンプレートを使ってください。デバイスを危険にさらしうるものについては、[`SECURITY.md`](SECURITY.md) に従い、公開のissueを開く代わりに非公開で報告してください。

<!-- doc-footer -->

---

> _このドキュメントは Claude (Anthropic) で生成され、VD171 によって保守されています。修正や改善を歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。_
