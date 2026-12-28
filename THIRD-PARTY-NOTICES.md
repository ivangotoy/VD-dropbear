<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Third-party notices and GPL compliance.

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

# Third-party notices

VD Dropbear's own code (the module scripts, WebUI, patches and configuration) is licensed under
**Apache-2.0**: see [`LICENSE`](LICENSE). The module distribution also bundles the third-party binaries
below, each under its own license. Those licenses, and the compliance obligations they carry, are
listed here, the full license texts ship alongside the binaries (in `module/licenses/`).

| Component | Role | License | Source |
|-----------|------|---------|--------|
| **Dropbear** (`vddropbear`, `dropbearkey`) | the SSH server | MIT-style | <https://github.com/mkj/dropbear> |
| libtomcrypt, libtommath | crypto, used by Dropbear | public domain / Unlicense | (vendored in Dropbear) |
| **sftp-server**, **scp** | file transfer (OpenSSH) | BSD-style | <https://github.com/openssh/openssh-portable> |
| zlib | compression, used by the OpenSSH tools and, as rsync's own copy, by rsync | zlib license | <https://github.com/madler/zlib> (rsync's copy: vendored in rsync) |
| **rsync** | file sync over SSH | **GPL-3.0-or-later** | <https://github.com/RsyncProject/rsync> |
| popt | option parsing, used by rsync | MIT-style | (vendored in rsync) |
| **curl** (`bin/<abi>/curl`, Forgejo fork build only) | HTTPS fetch for the VDLU updater | curl license; Mbed TLS: Apache-2.0 | <https://github.com/VD171/VDLiveUpdate> (provenance: `.forgejo/vdlu/PROVENANCE.json`; notice: `module/licenses/curl-NOTICE`) |
| Poppins (`webroot/fonts/poppins-*.woff2`) | WebUI font | SIL OFL 1.1 (`module/webroot/fonts/OFL.txt`) | Copyright 2020 The Poppins Project Authors (<https://github.com/itfoundry/Poppins>) |
| Roboto Mono (`webroot/fonts/roboto-mono-400.woff2`) | WebUI monospace font | SIL OFL 1.1 (`module/webroot/fonts/OFL.txt`) | Copyright 2015 The Roboto Mono Project Authors (<https://github.com/googlefonts/robotomono>) |
| `ed25519-mini` | signature verify for the [VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU) updater | public domain (TweetNaCl) | <https://tweetnacl.cr.yp.to/> (provenance: `module/vdlu/verify/PROVENANCE.json`) |

## GPL compliance (rsync)

`rsync` is licensed under the GNU GPL v3. It is a **separate program** bundled alongside VD Dropbear
(mere aggregation): it is not linked into, and does not relicense, VD Dropbear's Apache-2.0 code. To comply
with the GPL we:

- ship the full **GPL-3.0** text with the binary (`module/licenses/rsync-COPYING`),
- build rsync from a pinned upstream release (the version and the tarball's sha256 are pinned in
  `scripts/build-bundles.sh`), and
- provide the **corresponding source**: the exact upstream release and our build recipe are in
  `scripts/build-bundles.sh`, and a copy of the source is available on request at the contact in
  [`SECURITY.md`](SECURITY.md) / the project's contacts for three years from distribution.

If you prefer a fully permissive distribution, rsync can be left out at build time (the SSH server and
the OpenSSH file-transfer tools are all permissively licensed), the module works without it.
