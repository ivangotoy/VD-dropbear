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

> **Languages:** English · [العربية](ar/FILE-STRUCTURE.md) · [Čeština](cs/FILE-STRUCTURE.md) · [Deutsch](de/FILE-STRUCTURE.md) · [Español](es/FILE-STRUCTURE.md) · [فارسی](fa/FILE-STRUCTURE.md) · [Français](fr/FILE-STRUCTURE.md) · [हिन्दी](hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](id/FILE-STRUCTURE.md) · [Italiano](it/FILE-STRUCTURE.md) · [日本語](ja/FILE-STRUCTURE.md) · [한국어](ko/FILE-STRUCTURE.md) · [Nederlands](nl/FILE-STRUCTURE.md) · [Polski](pl/FILE-STRUCTURE.md) · [Português](pt/FILE-STRUCTURE.md) · [Русский](ru/FILE-STRUCTURE.md) · [Svenska](sv/FILE-STRUCTURE.md) · [ไทย](th/FILE-STRUCTURE.md) · [Türkçe](tr/FILE-STRUCTURE.md) · [Українська](uk/FILE-STRUCTURE.md) · [Tiếng Việt](vi/FILE-STRUCTURE.md) · [中文](zh/FILE-STRUCTURE.md)

---

# File structure

## In the repository

```
module/                     the installable module
  module.prop               id, name, version
  service.sh                boot entry (BFU/AFU start policy)
  action.sh                 manager Action: start the daemon if stopped
  customize.sh              install-time setup
  uninstall.sh              stop the daemon on removal
  sepolicy.rule             SELinux rules (none needed, comments only)
  update.json               update metadata for the module manager (upstream's releases)
  .vd/sha256-gate.sh        flash-time check of every file against its .sha256 companion
  common/
    vddropbear.sh           core library (config, secret store, daemon, argv)
    vddb-webui.sh           WebUI backend (the verbs the page drives)
    config.default          shipped default configuration (documented)
  webroot/
    index.html              the WebUI
    scripts.js, styles.css  the page's logic and style
    boot.js, ns.js, shell.js, theme.css, cs-dropdown.js, cs-dropdown.css
                            shared WebUI shell: theme, scale, dropdowns
    config.json, icon.png   WebUI settings for the manager, and the icon
    assets/                 logos
    i18n.js, lang/          the page's translations: en.js (base strings), <lang>.json
    fonts.css, fonts/       Poppins and Roboto Mono, with their licence (OFL.txt)
    vdlu.js, vdlu.css       the Updates panel (VDLU updater)
    vdlu-i18n/              translations of the Updates panel
  bin/<abi>/                committed binaries (sha256 in bin/PROVENANCE.json)
  vdlu/                     VDLU flashless updater: update.sh (engine), vdlu-verify and verify/<abi>/
                            (signature check), keyring/ (trusted key), config.default (feed),
                            baseline.json (signed manifest of the shipped files), RELEASE.md (release steps)
  licenses/                 licence texts of the bundled third-party binaries
  META-INF/                 Magisk/KSU installer stub
patches/                    auditable patches vs upstream Dropbear + localoptions.h
scripts/
  build.sh                  build the daemon for all ABIs
  build-bundles.sh          build sftp-server, scp, rsync for all ABIs
  preflight.sh              checks before a release (versions, baseline, links, shell and JS syntax)
  repack-baseline.sh        re-pack and sign vdlu/baseline.json (upstream's release)
docs/                       documentation (this folder) + per-language subdirs
.github/workflows/         ci.yml (lint+preflight), release.yml (manual dispatch -> tag + publish),
                           reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
.github/scripts/            helpers for CI and releases: checks (provenance, zip, translations, workflow, feed),
                            version bump, .sha256 companions, doc navigation, wiki
.github/ISSUE_TEMPLATE/, PULL_REQUEST_TEMPLATE.md
                            issue and pull request templates
.forgejo/                   this fork's release: module-ci.sh + module-ci.conf (build, release, update.json)
  workflows/                module-release.yml (manual dispatch -> build + release)
  vdlu/                     VDLU tools (pack, sign, verify), public key, curl per ABI, installer addition
  vdlu-feed/                the published VDLU feed: manifest.json + blobs/
tests/run.sh                this fork's test suite (POSIX sh)
tools/                      gen-update-json.sh (writes module/update.json), screenshots/shoot.py, webui-test.py
                            (browser tests of the WebUI), rollback-test.sh (tests of the start logic)
screenshots/                WebUI screenshots
module.yaml                 module metadata for module catalogues
README.md, README.<lang>.md, CHANGELOG.md, CONTRIBUTING.md, CODE_OF_CONDUCT.md, SECURITY.md
                            project documents
LICENSE, NOTICE, THIRD-PARTY-NOTICES.md
                            licence and notices (copied into the zip)
UPSTREAM_VERSION            the pinned upstream Dropbear tag
```

## At runtime (on the device, not in the repo)

```
/data/adb/vddropbear/
  config                    the live configuration you (or the WebUI) edit
  config.good               the last configuration that started
  config.failed             your own settings, set aside while a start goes back to config.good
  bin/                      copies of the bundled scp, rsync, sftp-server for this ABI (checked at each start; links
                            when there is no room for copies)
  state/daemon.log          the daemon log
  state/boot-retry          there while a failed start at boot is retried in the background
  state/start.lock          held while a start, stop, save or key/account change runs (pid and boot id of the holder)
  state/vddropbear.pid      pid of the listening daemon (sessions are its children), written by Dropbear (-P)
  state/extra_env           single-line EXTRA_ENV pairs a start exported (a dropped one is unset at the next start)
  secret/                   secrets, ONLY when START_IN_BFU=1 (device-encrypted)
  vdlu/                     VDLU updater state: config, current.json (installed manifest), blobs/,
                            boot.log, and a pending update's plan, journal and staged files

/data/misc_ce/0/vddropbear/
  secret/                   secrets by default (credential-encrypted, AFU only)
    hostkey_<type>          the host key
    authorized_keys         public keys
    passwd                  password hashes (PBKDF2)

/dev/vddropbear/
  authorized_keys           link to the secret store's authorized_keys (root-only 0700 dir on tmpfs,
                            remade at each start; Dropbear checks the key file's parent directories)
```

The runtime config and secrets are intentionally kept when you uninstall, so a reinstall keeps your
settings and keys. To wipe them, remove those directories by hand. The daemon log and the updater's working files (downloads, rollback copies) are removed, and so are the copies of the tools in `bin/`. The updater's own settings stay.

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](../CONTRIBUTING.md)._
