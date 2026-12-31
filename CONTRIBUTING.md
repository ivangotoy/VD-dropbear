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

> **Languages:** English · [العربية](docs/ar/CONTRIBUTING.md) · [Čeština](docs/cs/CONTRIBUTING.md) · [Deutsch](docs/de/CONTRIBUTING.md) · [Español](docs/es/CONTRIBUTING.md) · [فارسی](docs/fa/CONTRIBUTING.md) · [Français](docs/fr/CONTRIBUTING.md) · [हिन्दी](docs/hi/CONTRIBUTING.md) · [Bahasa Indonesia](docs/id/CONTRIBUTING.md) · [Italiano](docs/it/CONTRIBUTING.md) · [日本語](docs/ja/CONTRIBUTING.md) · [한국어](docs/ko/CONTRIBUTING.md) · [Nederlands](docs/nl/CONTRIBUTING.md) · [Polski](docs/pl/CONTRIBUTING.md) · [Português](docs/pt/CONTRIBUTING.md) · [Русский](docs/ru/CONTRIBUTING.md) · [Svenska](docs/sv/CONTRIBUTING.md) · [ไทย](docs/th/CONTRIBUTING.md) · [Türkçe](docs/tr/CONTRIBUTING.md) · [Українська](docs/uk/CONTRIBUTING.md) · [Tiếng Việt](docs/vi/CONTRIBUTING.md) · [中文](docs/zh/CONTRIBUTING.md)

---

# Contributing to VD Dropbear

Thanks for your interest. This is a small, security-sensitive project (it hands out root), so changes
are reviewed with that in mind.

## Repository layout

```
module/     the installable KernelSU / APatch / Magisk module (scripts, WebUI, config, installer)
patches/    the patch set applied on top of upstream Dropbear (the only changes to the SSH server)
build/      where scripts/build.sh unpacks and builds upstream Dropbear (not committed)
scripts/    build and maintenance helpers
tests/      the test suite (sh tests/run.sh)
tools/      update.json generator, WebUI screenshots, tests of the WebUI and of the start logic
screenshots/  the WebUI screenshots
.github/    upstream's CI workflows, their scripts, and issue/PR templates
.forgejo/   this fork's release: workflows/, build and release script, vdlu/ (signing tools, curl), vdlu-feed/
docs/       documentation (mirrored to the wiki)
```

## Building

The server binaries in `module/bin/<abi>/` (`vddropbear`, `dropbearkey`) are built locally from
**upstream [mkj/dropbear](https://github.com/mkj/dropbear)** plus the patches in `patches/`;
`scripts/build-bundles.sh` builds the bundled `sftp-server`, `scp` and `rsync`. All are committed with their
sha256 in `module/bin/PROVENANCE.json`, which CI checks before it assembles the zip. You need the Android NDK:

```sh
scripts/build.sh            # fetches the tracked upstream, applies patches, builds all four ABIs into module/bin/
```

The patch set is intentionally minimal and auditable: a neutral/configurable identity string,
config-driven paths for `authorized_keys` and the password file, the session's home and login shell,
`/system/bin/sh` accepted as a login shell, an escaped quote in an `authorized_keys` option list, the
bundled tools for accounts other than root, and build-time options in `localoptions.h`. Please keep new patches small, documented, and justified in the PR.

## Pull requests

- One logical change per PR, describe the motivation and the security impact.
- Match the existing shell style (POSIX `sh` / Android `mksh`, no bashisms).
- Every file carries the project banner with its SPDX line, keep it and copy it into new files.
- If you change the WebUI or the start logic, run `python3 tools/webui-test.py` and `sh tools/rollback-test.sh`, and add a case for what you fixed.
- Update [`CHANGELOG.md`](CHANGELOG.md) under `[Unreleased]` for any real, user-visible change.
- By submitting a PR you agree to license your contribution under the project's [Apache-2.0](LICENSE) license.

## Translations

The README and docs are maintained in many languages (`README.<lang>.md`). English is the source of
truth, translations follow it. If you improve a translation or add a language, keep the structure and
section anchors identical to the English version.

## Reporting bugs and security issues

Use the issue templates for bugs and feature requests. For anything that could compromise a device,
follow [`SECURITY.md`](SECURITY.md) and report privately instead of opening a public issue.

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md)._
