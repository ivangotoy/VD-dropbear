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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · 日本語 · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# 設定

設定は `/data/adb/vddropbear/config` に置かれます（インストール時に `module/common/config.default` から生成されます）。**WebUI** がこのファイルを編集してくれますが、手で編集することもできます。シェルとして読み込まれるため、`KEY=value` の形式で、`=` の前後にスペースを入れず、スペースや `;` を含む値は引用符で囲んでください。設定はシークレットではなく、デバイス暗号化ストレージに置かれます；シークレット（ホスト鍵、許可された鍵、パスワードハッシュ）はシークレットストアに置かれ、ここには決して置かれません。

変更はデーモンを再起動して適用します（WebUIの **保存して再起動** がこれを行います）。実際に起動した最後の設定は `config.good` に保存されます。新しい設定で起動できないときは、ポート、バインド、受信ウィンドウ、ホスト鍵の種類、`START_IN_BFU` がそこから復元されます。これらは新しい設定より範囲が広い場合があるため、そのときログインやフォワーディングの許可は、新旧両方の設定で許可されている場合にのみ有効なままになります。

## 全般

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `ENABLED` | `1` | デーモンの実行を許可します。`0` はすべての開始（起動時、Action、WebUI）をブロックし、適用すると動作中のデーモンとそのセッションを停止します。 |
| `START_IN_BFU` | `0` | `0`：最初のアンロック後（AFU）にのみ開始；シークレットは認証情報暗号化（CE）ストレージに留まります。`1`：最初のアンロック前（BFU）にも開始；シークレットはデバイス暗号化（DE）ストレージに置かれ、アンロック前に読み取れます。WebUIで変更するとシークレットも移されますが、手で編集した場合は移されません。 |
| `PORT` | `2222` | 既定のリッスンポート（`LISTEN_ADDRESSES` でバインドごとのポートが上書きできます）。 |

## リッスン / バインド（組み合わせ可能）

どの組み合わせも許可され、選択したバインドはマージされます。すべてをクリアした場合、VD Dropbearはすべてのインターフェースではなくループバックにバインドします。

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | `127.0.0.1` / `::1` でリッスンします。これだけを有効にすると、ほかのマシンからは接続できませんが、デバイス上のすべてのアプリは接続できます。 |
| `LISTEN_ALL` | `0` | すべてのインターフェース（`0.0.0.0` / `::`）でリッスンします；デバイスを露出させます。 |
| `LISTEN_IPV4` | `1` | IPv4のバインドを含めます。 |
| `LISTEN_IPV6` | `1` | IPv6のバインドを含めます。 |
| `LISTEN_ADDRESSES` | `""` | 追加の具体的なバインド、カンマ区切り：`addr`（`PORT` を使用）または `addr:port`、IPv4またはIPv6。 |

起動時にまだ存在しないアドレス（Wi-Fiがまだ接続中など）は、デーモンがそのアドレスを待って起動できずにいた場合でも、すでに他のアドレスで稼働していた場合でも、現れ次第デーモン自身がバインドします。手動で起動した後は、待ち受けできなかったアドレスがステータスに表示されます。アドレスが使えるようになったらデーモンを再起動してください。確認されるのは IPv4 アドレスだけです。デーモンが他のアドレスで稼働している間は、存在しない IPv6 アドレスは表示も再試行もされません。

> **USB 経由の SSH（wifi なし、ADB なし）。** スマートフォンの **USB テザリング**をオンにし、その USB アドレス（`ip addr` で確認できます。新しい Android バージョンでは変わります）を `LISTEN_ALL` をオフにしたまま `LISTEN_ADDRESSES` に追加します。するとデーモンはケーブル経由だけで到達でき、大きな転送では無線より速く安定するのが普通です。
> アドレスはデーモンの起動時にバインドされるため、先にテザリングをオンにしてから **保存して再起動** を押してください。

## 識別子

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | `IDENT_STRING` が有効な値ならそれを使います。それ以外の場合、バナーは常に中立（`SSH-2.0-ssh`）で、`0` でもバージョンが明かされることはありません。 |
| `IDENT_STRING` | `""` | カスタムの識別子：`SSH-2.0-` に名前を続けたもので、64文字未満、スペースや追加の `-` は使えません。空または無効な場合は中立な既定値を使います。 |

## 認証

ログインは認証に使ったアカウントで実行されます。既定では **root**、または権限の低いアカウント（`shell`）です。鍵が既定で、ログインできるのはrootだけです。`shell` にはパスワードが必要です。パスワードはオプトインです。

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | 公開鍵ログインを許可します（シークレットストア内の許可された鍵を読み込みます）。 |
| `PASSWORD_AUTH` | `0` | パスワードログインを許可します。無効の場合、デーモンはパスワード認証を無効にして起動されます。 |
| `MAX_AUTH_TRIES` | `3` | 接続ごとに許される失敗の回数。`0`、空、無効な値は `3` を意味します。 |

## セッション / 環境

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | ログインシェル（絶対パス）。空の場合はアカウントの既定を使います。 |
| `HOME_DIR` | `/data/adb` | セッションの `HOME` と開始ディレクトリ（絶対パス）。空の場合は root のホーム（`/`）を使います。既定のディレクトリに入れるのは root だけです。 |
| `PASS_ENV` | `1` | ログインセッションにデーモンのプラットフォーム環境変数（`BOOTCLASSPATH` など）を渡します。SSH 経由で実行され Android フレームワーク（`am`、`content`、`pm`）を呼び出す root-ops ツールに必要です。 |
| `EXTRA_ENV` | `""` | 追加の環境変数、`'K=V;K2=V2'`（`PASS_ENV` を有効にする必要があります）。`NAME=value` の形でない項目は無視されます。`DROPBEAR_` で始まる名前は無視されます。 |
| `IDLE_TIMEOUT` | `0` | N秒アイドルで切断します。`0` で無効。 |
| `KEEPALIVE` | `0` | N秒ごとにkeepaliveを送ります。`0` で無効。 |
| `RECEIVE_WINDOW` | `""` | Dropbearの受信ウィンドウサイズ。空の場合は既定を使います。 |

## フォワーディング（既定で無効）

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | ローカル（`-L`）ポートフォワーディングを許可します。 |
| `ALLOW_REMOTE_FORWARD` | `0` | リモート（`-R`）ポートフォワーディングを許可します。 |
| `GATEWAY_PORTS` | `0` | フォワーディングされたリモートポートがすべてのインターフェースにバインドできるようにします（`ALLOW_REMOTE_FORWARD` が必要）。 |

## ホスト鍵

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | ホスト鍵の種類：`ed25519` または `ecdsa`。初回起動時にシークレットストア内へ生成されます。 |

> **RSA はホスト鍵の種類から削除されました**：旧来の `ssh-rsa`（SHA-1）署名は安全でなく、`ed25519` と `ECDSA` は現代的で、はるかに強力かつ高速です。

> **v1.17 より前のバージョンで作成された `ecdsa` ホスト鍵**は、鍵の生成方法に欠陥のある Dropbear によるものです
> （CVE-2026-146431）。シークレットストアから `hostkey_ecdsa` を削除して再起動すると、新しい鍵が作られます。

## シークレットストア

ここでは設定しません。`START_IN_BFU` から解決されます：

- **AFU（既定）：** `/data/misc_ce/0/vddropbear/secret`：認証情報暗号化で、デバイスをアンロックしたあとにのみ利用できます。
- **BFU：** `/data/adb/vddropbear/secret`：デバイス暗号化で、最初のアンロック前に読み取れます。

ここにはホスト鍵、`authorized_keys`、`passwd` ハッシュファイルが入ります。パスワードハッシュの形式については [BUILDING.md](BUILDING.md) を参照してください。

## アップデーター

**アップデート** タブは独自の設定を `/data/adb/vddropbear/vdlu/config` に保持します：

| キー | 既定値 | 意味 |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | WebUIを開いたときに更新を確認し、インストールします。 |
| `auto_on_reboot` | `1` | 起動のたびに同じことを行います。デーモンが無効でも実行されます。`0` の場合でも、すでに再起動待ちの更新は完了します。 |
| `silent_update` | `0` | 再起動バーを表示しません。 |
| `boot_retry_interval` | `30` | 起動時にネットワークがない、`net_policy` が許可するものがない、または接続が切れたときの再試行の間隔（秒）。要求が失敗するたびに、ネットワークがある間は待ち時間が2倍になります（最大15分）。 |
| `boot_retry_minutes` | `1440` | 再試行を続ける時間（分）。`0` で再試行を無効にします。 |
| `net_policy` | `any` | ダウンロードに使えるネットワーク：`any`、`wifi`、`mobile`。新しいバージョンの有無を調べる小さな確認は、どのネットワークでも行われます。 |
| `source` | 公開フィード | 署名付きフィードの読み込み元。 |
| `channel` | `stable` | フィードのリリースチャンネル。`stable` だけが存在します。 |
| `profile` | `hardened` | 署名を必須とし、ダウングレードをブロックします。このままにしてください。 |

アップデーターが自身のファイル（モジュールの `vdlu/` フォルダ）を変更することはありません。新しいエンジンや署名鍵は、`.zip` をインストールしたときにのみ届きます。
新しいデーモンのバイナリは、次にデーモンを再起動したときに有効になります。

両方の `auto_` キーを `0` にすると、ボタンを押さない限り、モジュールはネットワークリクエストを一切行いません。

## インターフェースの設定

WebUI の言語、テーマ、インターフェースの拡大率は、この設定の一部では **ありません**。これらは個人的な表示設定で、WebUI が端末に保持し、**設定** タブの **インターフェース** で選びます。デーモンや設定ファイルには影響しません。[ユーザーガイド](USER-GUIDE.md)を参照してください。

<!-- doc-footer -->

---

> _このドキュメントは Claude (Anthropic) で生成され、VD171 によって保守されています。修正や改善を歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。_
