<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Patch set overview.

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

# Dropbear patch set

VD Dropbear ships **upstream [Dropbear](https://github.com/mkj/dropbear)** (pinned in
[`../UPSTREAM_VERSION`](../UPSTREAM_VERSION)) with the small, auditable patches below. The goal is to
keep changes to the SSH server minimal, reviewable, and easy to re-apply when upstream moves, the
build (`scripts/build.sh`, run by hand; this fork's release workflow on Forgejo packages the committed
binaries and does not rebuild Dropbear, upstream's `release.yml` rebuilds it and compares)
applies every `*.patch` here plus `localoptions.h`.

Everything specific to *your* device (port, keys, password, paths) is runtime configuration, never a
patch, these patches only make the server **able** to be configured on Android.

| Patch | What it does | Why |
|-------|--------------|-----|
| `0001-neutral-configurable-ident.patch` | Default the SSH identity banner to a neutral string, overridable at runtime via `DROPBEAR_IDENT`. | The SSH protocol requires a banner, this one reveals no product or version, so scanners cannot fingerprint and target a known version. |
| `0002-authorized-keys-path.patch` | Read `authorized_keys` from `DROPBEAR_AUTHKEYS` when set (falls back to the account default). | Lets the module place keys on credential-encrypted (CE) or device-encrypted (DE) storage, independent of Android's account model. |
| `0003-password-file.patch` | Verify passwords against a hash file given by `DROPBEAR_PASSWD_FILE` using **PBKDF2-HMAC-SHA256** (Dropbear's own libtomcrypt), instead of the system shadow. | Android's bionic has no usable `crypt()`/shadow, this is a clean, documented replacement: a public, standard KDF, **no obfuscation**. |
| `0004-session-home-shell.patch` | Let an absolute `DROPBEAR_HOME` set the session's `HOME` and starting directory, and an absolute `DROPBEAR_SHELL` set the login shell (both the `SHELL` env and the shell actually run). Blank keeps the account default. | Android's bionic ships no `/etc/passwd`, so root's home is always `/` and its shell a fixed default. Without this the module's `HOME_DIR` and `LOGIN_SHELL` settings silently did nothing. |
| `0005-android-system-shell.patch` | On Android, accept `/system/bin/sh` as a valid login shell without `/etc/shells`. | Up to Android 10 bionic gives root, shell and system the login shell `/system/bin/sh`, and Android has no `/etc/shells`, so Dropbear's shell check refused every login there. |
| `0006-authorized-keys-escaped-quote.patch` | When finding the end of an `authorized_keys` option list, test each `"` against the escape state of the character before it, as the `command=` parser does. | Dropbear's splitter flipped its quote state on an escaped `\"` too, so a `command="..."` holding `\"` and a space ended the option list inside the command and the whole key line was skipped. The command text is still passed on as written (backslashes included). |
| `0007-tools-for-other-accounts.patch` | For an account that is not root, open the folder of `SFTPSERVER_PATH` just before root is given up and hand it to each session as descriptor 1000. `PATH` gets `/proc/self/fd/1000` as its last entry and the SFTP subsystem runs from there. Without it when the folder above is not root's alone. A root session is unchanged. | `/data/adb` is closed to `shell` and `system`, so `sftp`, `scp` and `rsync` failed for a password account of theirs. The descriptor opens the tools and nothing beside them; no folder on the phone has to be opened to others. |

Interactive PTY sessions need no patch: bionic declares `openpty()` in `<pty.h>`, and Dropbear's
cross-`configure` detects it (`HAVE_OPENPTY`) with the NDK, so PTYs work out of the box.

## Build options

`localoptions.h` enables the server, public-key auth and password auth, disables the client and PAM,
and sets Android-appropriate defaults. It overrides `default_options.h` in the upstream tree.

## Runtime contract (honoured by the patches)

The module's `common/vddropbear.sh` sets these before launching the daemon:

- `DROPBEAR_IDENT`: the identity banner (omitted to use the neutral built-in default).
- `DROPBEAR_AUTHKEYS`: absolute path to `authorized_keys`.
- `DROPBEAR_PASSWD_FILE`: absolute path to the password hash file.
- `DROPBEAR_HOME`: absolute path for the session `HOME` and starting directory (omitted keeps the passwd home, `/` for root).
- `DROPBEAR_SHELL`: absolute path to the login shell (omitted keeps the account default).

Port, binds, auth toggles, forwarding, timeouts and the host key are passed as ordinary command-line
options, so they need no patches at all.

## Password file format (`DROPBEAR_PASSWD_FILE`)

Password auth (`0003`) reads a small, shadow-like file. One account per line:

```
<user>:pbkdf2-sha256$<iterations>$<salt_hex>$<hash_hex>
```

- the hash is `PBKDF2-HMAC-SHA256(password, salt, iterations)`, lower-case hex;
- the salt is random, lower-case hex (16 bytes is plenty);
- `iterations` is a decimal integer (the WebUI uses a high default);
- blank lines and lines starting with `#` are ignored;
- the password itself is **never** stored, only its hash.

This is a public, interoperable format: any standard PBKDF2 implementation produces the same hash.
The **WebUI** creates these lines in the browser with the WebCrypto API
(`crypto.subtle.deriveBits` + `crypto.getRandomValues`), so the clear-text password never leaves the
page, and writes the file into the secret store (CE by default, DE when `START_IN_BFU=1`).

> Note: like public-key auth in Dropbear, password auth only applies to an account the system can
> resolve (typically `root`), which is the username the client presents on the connection.
