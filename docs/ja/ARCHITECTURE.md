<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · 日本語 · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# アーキテクチャ

VD Dropbearは、ちょうど1つのDropbear SSHデーモンを実行するKernelSU / APatch / Magiskモジュールで、動作はすべて設定によって制御されます。SSHサーバーに関して特定のデバイスへハードコードされたものは何もなく、固有の要素はすべてランタイムの設定かシークレットです。

## 構成要素

- `module/common/vddropbear.sh`：中核となるライブラリ。設定の読み込み（安全な組み込みの既定値付き）、シークレットストアの解決、ホスト鍵の確保、Dropbearの引数ベクタの構築、そして単一のデーモンインスタンスの管理（start / stop / status / restart）。
- `module/service.sh`：起動エントリ。BFU/AFUの起動ポリシーを尊重し、AFUモードでは起動を止めることなく、認証情報で暗号化されたストレージのアンロックを待ちます。
- `module/action.sh`：マネージャーの **Action** ボタン。デーモンを起動し、すでに動作中ならその状態を報告します。stdinを一切読まず、デーモンを自身のセッションへ切り離すため、マネージャーがハングしません。
- `module/common/vddb-webui.sh` + `module/webroot/index.html`：WebUIのバックエンドとページ。
- `patches/`：ビルド時にupstreamのDropbearへ適用される、小さく監査可能なパッチ。
- `scripts/build.sh`、`scripts/build-bundles.sh`：ビルド。`.github/workflows/release.yml`：バイナリを再ビルドし、コミット済みのものと一致することを証明し、ツリーを zip にまとめてリリースを公開する手動実行のワークフロー。これはupstreamのリリースです。このforkのリリースは `.forgejo/module-ci.sh` と `.forgejo/module-ci.conf` から作られ、GitHubワークフローはここでは動きません。

## デーモンのライフサイクル（単一インスタンス）

`vddb_start` は設定を読み込み、ホスト鍵の存在を確保し、実行中のリスナーがあれば停止したうえで、1つのデーモンを起動し、立ち上がるまで待ちます。開いているセッションはどれも同じプロセス名を持つリスナーのforkなので、リスナーはpidファイルで識別されます。再起動はリスナーだけを置き換え、開いているセッションは維持されます。一方 `vddb_stop_all`（WebUIの **停止**、または `ENABLED=0`）はセッションも閉じます。一度も起動したことのない設定が失敗した場合は、最後に動作した設定（`config.good`）の起動設定を使って起動し直します。これは起動時、Action、WebUIのいずれからでも同じです。バイナリは `vddropbear` として配布されるため、そのプロセス名は `pgrep -x` と完全に一致します（Androidの `mksh` には `exec -a` がありません）。`setsid` で起動され、呼び出し元のプロセスグループから切り離されます。これがマネージャーのActionをブロックさせない仕組みです。

`setsid` は cgroups を一度もカバーしておらず、その隙間は実際のリグレッションでした。Actionボタンと WebUI はマネージャーアプリ内で動くため、どちらから起動したデーモンもアプリの freezer cgroup（`/apps/uid_<uid>/pid_<pid>`）を継承していました。Androidの `CachedAppOptimizer` はアプリをキャッシュするとその cgroup をフリーズし、デーモンはリッスン中のソケットを保持したまま一緒にフリーズされます。バックログはカーネルに存在するため TCP の接続は完了し続けますが、`accept()` を呼ぶものがないため、クライアントは "Connection established ... Local version string" でハングし、どちらの側にもエラーが出ず、`/proc/<pid>/wchan` は `do_select` ではなく `do_freezer_trap` を示します。いまや `vddb_escape_freezer` は fork の前に、起動を行うシェルをルート cgroup（freezer が決して触れない）へ移し、デーモンがこの退出を継承するようにします。これはブート時には no-op であり（すでに `/` にいる）、freezer のないプラットフォームでも同様です。起動を素の `setsid` へ「単純化」してはいけません。

端末の起動時の起動が失敗した場合、または `LISTEN_ADDRESSES` のアドレスがバインドされないまま残った場合は、すべてのアドレスがバインドされるか誰かがデーモンを停止するまで、間隔を広げながらバックグラウンドで再試行されます。IPv6 アドレスは確認されません。起動と停止が重なることはありません。1つのロックが、起動時の再試行、Actionボタン、WebUIを順番に並べます。デーモンのログは1 MiBを超えると最新の部分だけに切り詰められます。

## シークレットストア（CE対DE、BFU対AFU）

設定はシークレットではなく、デバイス暗号化ストレージ（`/data/adb/vddropbear`）に置かれ、起動時に読み取れます。シークレット（ホスト鍵、`authorized_keys`、パスワードハッシュ）は既定で **認証情報暗号化（credential-encrypted）** ストレージ（`/data/misc_ce/0/vddropbear`）に置かれ、これはユーザーが認証したあとにのみアンロックされます。`START_IN_BFU` を有効にするとシークレットはデバイス暗号化ストレージへ移り、デーモンは最初のアンロック前に実行できるようになりますが、その代わりにシークレットがより早い段階で読み取れるようになります。WebUIでこの設定を変更すると、シークレットは新しいストアへ移され、古いコピーは削除されます。

## パッチセット

SSHサーバーはupstreamのDropbearのままで、私たちの変更はレビュー可能ないくつかのパッチにとどめています（[patches/README.md](../../patches/README.md) を参照）：

- 中立で、ランタイムに設定可能な識別子バナー；
- 環境変数で設定したパスから読み込む `authorized_keys`（これにより鍵はシークレットストアに置かれる）；
- Androidにはないシステムの `crypt()`/shadow の代わりに、PBKDF2ハッシュファイルに対して行うパスワード認証（[BUILDING.md](BUILDING.md) を参照）；
- セッションのホームとログインシェルのパッチ。これにより `HOME_DIR` と `LOGIN_SHELL` が有効になります（bionic には `/etc/passwd` がないため、これがなければ root のホームとシェルは固定されていました）；
- `/etc/shells` のないAndroidで `/system/bin/sh` をログインシェルとして受け入れる；
- `authorized_keys` の `command="..."` 内のエスケープされた `\"` がオプション一覧を終わらせない；
- `/data/adb` に入れない root 以外のセッションに、同梱ツールのフォルダーを開いたディスクリプターとして渡すパッチ。

## WebUI

マネージャーのWebUI（KernelSU / APatch / WebUI-X）内の静的なページです。`ksu.exec` ブリッジを通じて `module/common/vddb-webui.sh` を駆動します：ステータス、start/stop/restart、設定の読み書き、鍵とパスワードアカウントの管理。データはbase64エンコードまたはシェル用にクォートされてブリッジを渡るため、シェルがそれを解釈することはありません；パスワードハッシュはブラウザ内でWebCryptoを使って計算されるため、平文のパスワードがページを離れることはありません。

<!-- doc-footer -->

---

> _このドキュメントは Claude (Anthropic) で生成され、VD171 によって保守されています。修正や改善を歓迎します。[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。_
