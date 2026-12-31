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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · 日本語 · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# ユーザーガイド

VD Dropbearは、root化したデバイスにプライベートなSSHサーバーを提供します。このガイドは、インストールから、ファイル転送や最初のアンロック前（BFU）モードを含む、動作する接続までを案内します。

> **ログインは既定で完全なrootシェルになります。** パスワードより鍵を優先し、信頼できるネットワークにのみバインドし、理由なくポートをオープンなインターネットに露出させないでください。

## 1. インストール

**KernelSU**、**APatch**、または **Magisk** のマネージャーでモジュールのzipをフラッシュし（あるいはシェルから `ksud module install` / `apd module install` で）、再起動します。マネージャーがモジュールを有効にするのはこのときです。その後、モジュールの **WebUI** を開きます。Magiskには独自のWebUIがありません。KsuWebUIStandaloneやWebUI Xなど、モジュールのWebUIを表示できるアプリでページを開いてください。

## 2. 鍵を追加する（推奨）

WebUIの **許可された鍵** で、公開鍵（`ssh-ed25519 AAAA... you@host`）を貼り付け、**鍵を追加** を押します。鍵が既定で、最も安全な入り口です。

まだ鍵を持っていない場合、コンピュータ上で鍵を生成するには：

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # これを WebUI に貼り付ける
```

## 3. またはパスワードを設定する

パスワードログインは既定で無効です（ログインは既定でrootなので、鍵が推奨されます）。有効にするには、設定で **パスワードログイン** をオンにし、続いて **パスワードアカウント** でログインユーザーのパスワードを設定します。ハッシュはブラウザ内でPBKDF2を使って計算され、パスワードそのものがページを離れることはありません。

## 4. ポートとリッスン先を選ぶ

**設定** で **ポート** を設定し、バインドを選びます。既定ではVD Dropbearは **loopback** のみでリッスンし、ほかのマシンからは到達できません。LANやVPNで使うには、そこでのデバイスのアドレスを **追加のバインド** に加えます。露出を理解していない限り、**すべてのインターフェースで待ち受け** は避けてください。

適用するには **保存して再起動** を押します。開いているSSHセッションは再起動後も維持されます。新しいポートやアドレスでデーモンが起動できない場合は、最後に動作したものでの待ち受けに戻ります。その際、パスワードとフォワーディングの設定は新旧のうち厳しいほうが使われ、WebUIにその旨が表示されます。

## 5. 接続する

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`、`scp`、`rsync` が同梱されているため、SFTP、`sshfs`、GUIクライアント、バックアップがすべて同じ接続で動作します。

### USB で接続する（wifi なし、ADB なし）

ネットワークを一切介さず、より速く安定した転送を行うには、**USB テザリング**を使って USB ケーブル経由でデーモンに接続します。ADB も USB デバッグも不要です:

1. ケーブルを挿し、スマートフォン側で **USB テザリング**をオンにします（設定 -> ネットワーク -> アクセスポイントとテザリング）。
2. スマートフォンは USB だけの小さなネットワークに入ります。アドレスは `ip addr` で確認します。古い Android バージョンでは常に
   `192.168.42.129` ですが、新しいバージョンでは毎回別のアドレスが選ばれます。
3. テザリングをオンにしたまま、上の手順 4 で、そのアドレスを**追加のバインド**（`LISTEN_ADDRESSES`）に追加し、**すべてのインターフェース**はオフのままにします。こうするとデーモンはケーブル経由だけで応答します。

その後、無線のアドレスではなく USB のアドレスに接続します:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

`192.168.42.129` は、自分の端末に表示されるアドレスに置き換えてください。


## 6. 最初のアンロック前（BFU）

既定では、デーモンはデバイスを一度アンロックした **あと**（AFU）にのみ起動します。シークレットが認証情報暗号化ストレージに置かれているためです。この保護には、ロック画面にPIN、パターン、またはパスワードが必要です。最初のアンロック **前** にSSHが必要な場合（たとえば再起動後にデバイスをリモートでアンロックするため）には、**最初のアンロック前に起動（BFU）** をオンにします。するとWebUIが鍵、パスワード、ホスト鍵をデバイス暗号化ストレージへ移し、アンロック前に読み取れるようになります：意図的で、文書化されたトレードオフです。オフにすると元に戻されます。READMEの [セキュリティモデル](../../README.ja.md#セキュリティモデル) を参照してください。

## 7. デーモンの制御

- **WebUI：** **開始**、**再起動**（開いているセッションは維持）、**停止**（セッションも閉じる）、そしてライブステータス（動作状況、PID、ポート、モード、ホスト鍵のフィンガープリント）。
- **マネージャーのActionボタン：** デーモンを起動し、すでに動作中ならその状態を報告します。
- 起動時にも自動的に開始します（無効にしていない限り）。

## 8. インターフェースをカスタマイズする

**設定** の先頭にある **インターフェース** セクションは、デーモンに手を加えずに WebUI をあなた好みに合わせます：

- **言語。** 22 の言語から選べます。レイアウトは右から左への表記（アラビア語、ペルシア語）に自動で従います。
- **テーマ。** **システム**（端末に従う）、**ダーク**、**ライト** を切り替えます。
- **インターフェースの拡大率。** 画面に合わせて、インターフェース全体を大きくしたり小さくしたりします。

どの選択も端末に保存され、次に WebUI を開いたときに適用されます。これらはどれも SSH デーモンの動作を変えません。

## 9. アップデート

モジュールは署名付きフィードから自身を更新します。これは **既定で有効** で、起動時とWebUIを開いたときに確認とインストールを行います。**アップデート** タブには両方のスイッチ、手動の確認、ネットワークポリシー（すべて、Wi-Fiのみ、モバイルのみ）、サイレントモードがあります。すべてのキーについては [設定](CONFIGURATION.md) を参照してください。

## トラブルシューティング

- **起動しない。** `/data/adb/vddropbear/state/daemon.log` を確認してください。**有効** がオンで、ホスト鍵が生成できたことを確かめてください。待ち受けるアドレスが起動時にまだ存在しない場合は、いずれかが現れ次第、自動的に起動します。
- **鍵が拒否される。** 公開鍵の行がクライアントが提示するものと完全に一致していること、そしてユーザー名が `root` であることを確認してください。鍵でのログインはrootでのみ機能します。
- **別のマシンから接続できない。** おそらくまだループバックのみにバインドされています。デバイスのアドレスを **追加のバインド** に加え、**保存して再起動** を押してください。
- **SFTP/scpは失敗するがシェルは動く。** ファイル転送ツールはAndroid 9以降向けにビルドされています。`shell` と `system` でも動作します：そのセッションは `/` で始まり、フルパスを使います。WebUIのステータスに検出されたABIが表示されます。

<!-- doc-footer -->

---

> _このドキュメントは Claude (Anthropic) で生成され、VD171 によって保守されています。修正や改善を歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。_
