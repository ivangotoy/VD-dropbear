<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Security policy.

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

> **Languages:** English · [العربية](docs/ar/SECURITY.md) · [Čeština](docs/cs/SECURITY.md) · [Deutsch](docs/de/SECURITY.md) · [Español](docs/es/SECURITY.md) · [فارسی](docs/fa/SECURITY.md) · [Français](docs/fr/SECURITY.md) · [हिन्दी](docs/hi/SECURITY.md) · [Bahasa Indonesia](docs/id/SECURITY.md) · [Italiano](docs/it/SECURITY.md) · [日本語](docs/ja/SECURITY.md) · [한국어](docs/ko/SECURITY.md) · [Nederlands](docs/nl/SECURITY.md) · [Polski](docs/pl/SECURITY.md) · [Português](docs/pt/SECURITY.md) · [Русский](docs/ru/SECURITY.md) · [Svenska](docs/sv/SECURITY.md) · [ไทย](docs/th/SECURITY.md) · [Türkçe](docs/tr/SECURITY.md) · [Українська](docs/uk/SECURITY.md) · [Tiếng Việt](docs/vi/SECURITY.md) · [中文](docs/zh/SECURITY.md)

---

# Security Policy

## The one thing to understand

VD Dropbear starts an SSH server, and **a login defaults to a root shell**: every key login and every
password login as `root` gets one (a password account for `shell` gets that account). The account `system`
has no password login, because it owns `/data`, the folder above this module's settings and credentials: its session
could put its own files in their place and become root. The security of your device therefore equals the
security of this server's configuration and credentials. Please:

- **Prefer public keys over passwords.** Password login is off by default.
- If you must use a password, use a strong one, the WebUI asks for at least 12 characters and stores only a hash.
- **Do not expose the port to the public Internet.** Bind to a trusted LAN or VPN address. Loopback is
  reachable only from the device itself, and there by every app.
- Understand the **BFU trade-off**: enabling start-before-unlock places the host key and credentials
  on device-encrypted storage, readable before the device is unlocked. Leave it off unless you need
  pre-unlock SSH.
- Keep forwarding off unless you need it (it is off by default).

## What VD Dropbear does to help

- A neutral banner that names neither the server nor its version. The key exchange can still tell that it
  is a Dropbear, so this hides the version, not the software.
- Credentials on credential-encrypted storage by default (decrypted only after you unlock).
- The SSH daemon makes no network calls of its own, no telemetry, no analytics. The incremental updater
  (VDLU) is **on by default**: at boot and when the WebUI opens it downloads its signed feed (in the
  Forgejo fork's builds: only from the fork's repository) and installs what changed. Turn off both
  switches in the **Updates** tab to stop that.

## Supported versions

Security fixes land on the latest release. The server binary tracks upstream Dropbear, and an upstream
security release is rebuilt and committed by hand, then shipped in the next release.

## Reporting a vulnerability

Please report security issues privately, not in a public issue:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Include the version, a description, and (ideally) a reproduction. You will get an acknowledgement, and
we will coordinate a fix and disclosure timeline with you. For vulnerabilities in Dropbear itself,
please also report upstream at <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md)._
