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
  <a href="https://github.com/VD171/VD-dropbear/wiki/ja-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ja-USER-GUIDE">ユーザーガイド</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ja-CONFIGURATION">設定</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ja-ARCHITECTURE">アーキテクチャ</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ja-AI-AGENTS">AI エージェント</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · 日本語 · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

KernelSU / APatch / Magisk モジュールとしてパッケージされた、**単体で動作し、完全に設定可能な
[Dropbear](https://matt.ucc.asn.au/dropbear/) SSH サーバー**です。単独で起動し、他のどのモジュールにも依存しません。

> ⚠️ **ログインはデフォルトで完全な ROOT シェルになります。** これをデバイスの鍵そのものと考えてください。
> パスワードよりも公開鍵を優先し、ポートを公開インターネットに晒さないようにしてください。

## スクリーンショット

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## なぜ

Android が自分の端末上でシェルを得るための標準的な手段は ADB（USB デバッグ）ですが、それを有効にするのは侵襲的で、自分自身を晒すことになります。`adb_enabled` と `development_settings_enabled` は誰からでも読める設定であり、
どんなアプリ・SDK・不正対策 / RASP ライブラリでも読み取れます。接続はログに残り、ADB が有効である、あるいはかつて有効だったことを隠す正規の方法はありません。この露出は、root 化していない素の端末であってもついて回ります。シェルを得るには、それを宣言しなければならないのです。

VD Dropbear はそのプライベートな代替です。root 化した端末では、本物の SSH サーバー（root シェル、ネットワーク越しの
SFTP と rsync）を提供します。`adb_enabled` の痕跡も、USB デバッグのフラグもなく、バージョンを隠すバナーと、
あなたが管理する認証情報を備えています。あなたのアクセスはあなたのものであり続けます。端末上の何もかもが読める、
グローバルに公開された「私はデバッグされています」というフラグではありません。

## 機能

- **デーモンは常にひとつ。** 起動時とマネージャーの **Action** ボタンから開始され、WebUI からいつでも
  **開始 / 停止 / 再起動** できます。インスタンスが 2 つ以上になることは決してありません。
- **すべてが WebUI から設定可能**（または `/data/adb/vddropbear/config`）:
  - ポート、および loopback / すべて / IPv4 / IPv6 / 特定アドレスへのバインド
  - **最初のアンロック前（BFU）に起動するか、その後にのみ（AFU）起動するか**、単一のトグル
  - 公開鍵認証および／またはパスワード認証、最大認証試行回数
  - ログインシェル、`HOME`、追加の環境変数
  - アイドルタイムアウト、キープアライブ、受信ウィンドウ
  - ローカル／リモートのポートフォワーディングとゲートウェイポート（すべてデフォルトで **オフ**）
  - ホスト鍵の種類（ed25519 / ecdsa）
- **バージョンバナーの隠蔽。** SSH プロトコルは *何らかの* バナーを要求するため削除はできませんが、VD Dropbear はサーバーの名前もバージョンも示さないものに差し替えます。鍵交換からは Dropbear であることがなお分かるため、隠れるのはバージョンであってソフトウェアではありません。
- **シークレットは理にかなった形で保存**（[セキュリティモデル](#セキュリティモデル)を参照）。
- **自分の認証情報を持ち込む。** 許可された鍵とパスワードアカウントを追加できます。ログインは認証に使ったアカウントとして実行されます。デフォルトは **root** ですが、パスワードを使えば権限の低い Android アカウント（`shell`、`system`）でもログインできます。鍵でのログインは root でのみ機能します。WebUI は 12 文字以上のパスワードを求め、それを平文で保存することは決してありません。
- **ファイル転送と同期を内蔵。** バンドルには `sftp-server`、`scp`、`rsync` が同梱されており、SFTP、sshfs、GUI
  クライアント、バックアップがすべて同じ接続上で動作します。
- **USB 経由の SSH、ADB なし。** USB テザリングをオンにしてデーモンを USB アドレスにバインドします。ケーブル経由で同じセッションになり、大きな転送では wifi より速く安定します。
- **あらゆる端末とエミュレーター。** `arm64-v8a`、`armeabi-v7a`、`x86`、`x86_64`。デーモンは Android 7.0 以降向け、ファイル転送ツールは Android 9 向けにビルドされています。
- **ローカライズされ、テーマを変えられる WebUI。** インターフェースは 22 の言語を話し（アラビア語とペルシア語の右から左への表記にも対応）、**システム / ダーク / ライト** のテーマと調整できるインターフェースの拡大率を備えます。どの選択も端末に記憶され、すべて **設定** タブの **インターフェース** にあります。

## AI エージェント

常設の SSH エンドポイントは、あなたの端末を **自律型 AI エージェントが直接操作できる** ものに変えます。シェルや
SSH 接続を扱えるエージェント（Claude Code、aider、LLM を組み込んだスクリプト、あなた自身の自動化など）は、
ネットワーク越しに端末上の本物の root セッションを得ます。USB ケーブルも、ADB の自己露出するデバッグフラグも不要です。エージェントには通常の Linux ライクなシェルが見え、次のことができます:

- ファイルの読み書き、設定の変更、モジュール・パッケージ・サービスの管理;
- ログのトリアージ、アーティファクトの取得、オンデマンドの診断やフォレンジックの実行;
- `scp` / `sftp` / `rsync` でファイルを双方向に移動・同期し、バックアップ・移行・プロビジョニングに利用;
- root 化した端末群全体を一か所から操作し、それぞれを専用の鍵で到達可能にする。

このプロジェクトは **AI フレンドリー** に作られているため（ドキュメント化された設定ファイル、明示的なランタイム
[env 契約](patches/README.md)、予測可能なパス、平文のステータス）、エージェントは当て推量なしに使い方を見つけられます。

> **デフォルトで root なので、root として扱ってください。** デフォルトのログインは root として着地しますが、権限の低いアカウント（`shell`、`system`）でログインすることもできます（下の警告を参照）。エージェントにアクセスを渡すときは、
> （あなた個人の鍵ではなく）専用の認証情報を与え、バインドを信頼できるネットワーク（VPN のアドレス、またはエージェントが端末自体で動く場合は loopback。オープンなインターネットは決して使わない）に限定してください。到達範囲を絞りたい場合は `shell` のような権限の低いアカウントを指定します。これにはパスワードログインが必要です。そうでなければパスワード認証はオフのままにしてください。
> 鍵を削除すると新しいログインを防げます。WebUI の **停止** は、開いているセッションもすべて閉じます。

## インストール

KernelSU、APatch、または Magisk のマネージャーでモジュールの zip をフラッシュし（あるいはコマンドラインから
`ksud module install` / `apd module install`）、再起動してください。マネージャーがモジュールを有効にするのはこのときです。
その後 **WebUI** を開き、ポートを設定して鍵を追加します。Magisk には独自の WebUI がありません。KsuWebUIStandalone や
WebUI X など、モジュールの WebUI を表示できるアプリでページを開いてください。

## セキュリティモデル

### シークレットの置き場所: BFU と AFU

`/data/adb` は **デバイス暗号化（DE）** ストレージです。ユーザーが端末をアンロックする *前* に復号されるため
（Before First Unlock）、そこにあるものはアンロック前でも読み取れます。`/data/misc_ce` は
**認証情報暗号化（CE）** であり、Android はユーザーがアンロックするまで暗号化したままにします（After First Unlock）。

- **AFU モード（デフォルト、`START_IN_BFU=0`）:** デーモンはアンロックを待ってから、ホスト鍵、
  `authorized_keys`、パスワードハッシュを CE ストレージから読み取ります。最大限の保護であり、SSH は端末が起動後に一度アンロックされてから初めて機能します。
- **BFU モード（`START_IN_BFU=1`）:** デーモンはアンロック前に起動するため、早い段階で SSH でログインできます
  （たとえば端末をリモートでアンロックするため）。その場合、シークレットは DE ストレージに置かれアンロック前でも読み取れます。
  これは意図的で文書化されたトレードオフです。アンロック前の SSH が必要な場合にのみ有効にしてください。

WebUI でモードを切り替えると、鍵、パスワード、ホスト鍵がもう一方のストアへ移されるため、読み取れるものは残りません。設定ファイルを手で編集した場合は、自分で移してください。

私たちは CE の上に独自の暗号化を重ねることを **あえて行いません**。すでにユーザーの認証情報で暗号化されており、別の暗号を重ねればどこかに置かざるを得ない鍵が必要になります（DE に置けば晒され、ユーザーの認証情報から導出するのは
CE を再実装するだけです）。それは偽りの安心感を買うだけで、本当の保護にはなりません。

### パスワード

パスワードログインは **デフォルトでオフ** です。ログインがデフォルトで root であり、鍵のほうがはるかに安全だからです。
パスワードを設定する場合、WebUI は 12 文字以上を求め、保存するのはハッシュのみで、平文は決して保存しません。

## ビルド

サーバーバイナリは **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** からビルドされ、
小さく監査可能なパッチ群が当てられています（[`patches/`](patches/)を参照）: 中立／設定可能なアイデンティティ文字列、
`authorized_keys` とパスワードファイルの設定駆動のパス、セッションのホームとログインシェルのパッチ、Android で `/system/bin/sh` をログインシェルとして
受け入れるパッチ、そして `authorized_keys` の `command="..."` 内のエスケープされた引用符でオプションリストが終わらないようにするパッチです。さらに、`/data/adb` に入れない root 以外のセッションに、同梱ツールのフォルダーを開いたディスクリプターとして渡すパッチもあります。
バイナリは `scripts/build.sh` でローカルに再ビルドしてコミットされ、その sha256 は `module/bin/PROVENANCE.json` にあり、CI が zip を組み立てる前に検証します。
[`.github/workflows/`](.github/workflows/) と [`CONTRIBUTING.md`](CONTRIBUTING.md) を参照してください。

## 差分アップデート (VDLU)

VD Dropbear は **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** エンジンを同梱しています（`module/vdlu/` にベンダリング）: モジュールは変更されたファイルだけを取得して自身を更新します（内容アドレス指定の blob + 署名付きの `manifest.json`）。`.zip` 全体を再ダウンロードしません。**Hardened** プロファイル: ed25519 署名は必須でダウングレードはブロックされ、完全な `.zip` はフォールバックとして有効なまま残ります。

- **既定で有効:** 起動時（バックグラウンドで実行し、起動を決して止めません）と WebUI を開いたときに、署名付きフィードを確認し、変更分をインストールします。どちらのスイッチも **アップデート** タブにあります。
- **LIVE**（再起動なし）: ファイルはその場で置き換えられます。到達可能なフィードがないときは no-op です。
- **状態**は `/data/adb/vddropbear/vdlu/`、モジュールの外にあります。設定とダウンロードは再フラッシュ後も残りますが、途中の更新は残りません。
- **WebUI:** 進捗トーストとキャンセル、ネットワークポリシー、サイレントモードを備えた **アップデート** パネル。

## ドキュメント

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/ja-Home)**: 完全なドキュメント。オンラインで閲覧できます。
- **[ユーザーガイド](https://github.com/VD171/VD-dropbear/wiki/ja-USER-GUIDE)**: インストール、鍵、パスワード、接続、ファイル転送、BFU/AFU。
- **[設定](https://github.com/VD171/VD-dropbear/wiki/ja-CONFIGURATION)**: すべての設定項目とそのデフォルト値。
- **[アーキテクチャ](https://github.com/VD171/VD-dropbear/wiki/ja-ARCHITECTURE)** と **[ファイル構成](https://github.com/VD171/VD-dropbear/wiki/ja-FILE-STRUCTURE)**: モジュールとデーモンの仕組み、そして各ファイルの場所。
- **[AI エージェント](https://github.com/VD171/VD-dropbear/wiki/ja-AI-AGENTS)**: 自律型エージェントを SSH 越しに安全に使う方法。
- **[ビルド](https://github.com/VD171/VD-dropbear/wiki/ja-BUILDING)**: ビルドと、Android の crypt()／クロスコンパイルの経緯。
- **[コントリビュート](CONTRIBUTING.md)** と **[セキュリティ](SECURITY.md)**。
- **[Changelog](CHANGELOG.md)** と **[行動規範](CODE_OF_CONDUCT.md)**。

wiki の各ページは上の切り替えメニューにある各言語にも翻訳されており、同じソースは [`docs/`](docs/) の下にあります。
<!-- /vd-docs -->

## 関連プロジェクト

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: アプリごとのスコープと WebUI を備えた、端末全体のグローバルなデバイスフィンガープリントの偽装。
- **[VDBackup](https://github.com/VD171/VD-Backup)**: root でアプリとデータを丸ごとバックアップ・復元し、すべて WebUI から操作します。
- **[VDGoogle](https://github.com/VD171/VD-Google)**: あなたのGoogleサービス（RCS、Wallet、Play Integrity認証）を、root 経由で端末上で読み取ります。
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: Play Protect 検証の切り替えとインストール元の偽装を備えた、単体・一括・分割 APK 向けの摩擦のない root サイドロードインストーラー。
- **[VDInfos](https://github.com/VD171/VD-Infos)**: 各項目を、それを読み取れるあらゆる方法で読み取り、結果を並べて比較する端末メソッドのデバッガー。
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: KernelSU・APatch・Magisk モジュールに組み込む、フラッシュ不要の差分自己更新エンジン。
- **[VDModules](https://github.com/VD171/VD-Modules)**: VD171のAndroidエコシステムの拠点でありカタログ。
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: Pixel の `build.prop` フィンガープリントのデータセット（[@T3SL4](https://github.com/0x11DFE) のフォーク）。
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: 小さな Go CLI から Telegram をオブジェクトストアとして使えます。

## 連絡先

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

## ライセンス

VD Dropbear 自身のコードは **Apache-2.0** です。[LICENSE](LICENSE) を参照してください。モジュールはサードパーティのバイナリも同梱しています：[Dropbear](https://matt.ucc.asn.au/dropbear/)（MIT 系）、OpenSSH の `sftp-server` と
`scp`（BSD）、`rsync`（GPL-3.0）、それぞれが独自のライセンスの下にあります。[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)
を参照してください。rsync の GPL をどのように遵守しているかも含まれます。私たちの Apache-2.0 コードは影響を受けません
（GPL バイナリは単に集積されているだけで、リンクされてはいません）。

## 商標

VD Dropbear は独立した非公式のプロジェクトであり、いかなる第三者とも提携しておらず、その承認も受けていません。
「Android」は Google LLC の商標です。「SSH」は SSH Communications Security の登録商標です。VD Dropbear は完全にあなたの端末上で動作します。

## タグ

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **最新情報はチャンネルでご確認ください：** @Priv8_VD https://t.me/Priv8_VD
