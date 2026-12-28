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

> **Languages:** English · [العربية](ar/CONFIGURATION.md) · [Čeština](cs/CONFIGURATION.md) · [Deutsch](de/CONFIGURATION.md) · [Español](es/CONFIGURATION.md) · [فارسی](fa/CONFIGURATION.md) · [Français](fr/CONFIGURATION.md) · [हिन्दी](hi/CONFIGURATION.md) · [Bahasa Indonesia](id/CONFIGURATION.md) · [Italiano](it/CONFIGURATION.md) · [日本語](ja/CONFIGURATION.md) · [한국어](ko/CONFIGURATION.md) · [Nederlands](nl/CONFIGURATION.md) · [Polski](pl/CONFIGURATION.md) · [Português](pt/CONFIGURATION.md) · [Русский](ru/CONFIGURATION.md) · [Svenska](sv/CONFIGURATION.md) · [ไทย](th/CONFIGURATION.md) · [Türkçe](tr/CONFIGURATION.md) · [Українська](uk/CONFIGURATION.md) · [Tiếng Việt](vi/CONFIGURATION.md) · [中文](zh/CONFIGURATION.md)

---

# Configuration

Settings live in `/data/adb/vddropbear/config` (seeded from `module/common/config.default` at
install, or at boot if it is missing). The **WebUI** edits this file for you, you can also edit it by
hand. It is sourced as shell, so
use `KEY=value` with no spaces around `=`. Settings are not secret and live on device-encrypted
storage, secrets (host keys, authorized keys, password hashes) live in the secret store, never here.

Apply changes by restarting the daemon (the WebUI's **Save & restart** does this). A hand-edited
number or host-key type that cannot be used takes its default, and the start says so in `daemon.log`
(for example `config: PORT is not valid, using 2222`); so does an `IDENT_STRING` the server will not send
(`config: IDENT_STRING is not valid, using SSH-2.0-ssh`).

## General

| Key | Default | Meaning |
|-----|---------|---------|
| `ENABLED` | `1` | Start the daemon at boot. `0` disables it entirely. |
| `START_IN_BFU` | `0` | `0`: start only after first unlock (AFU); secrets stay on credential-encrypted (CE) storage. `1`: also start before first unlock (BFU); secrets move to device-encrypted (DE) storage, readable before unlock. Switching it in the WebUI moves the host key, `authorized_keys` and `passwd` to the other store (with the device unlocked; a file already in the target store is kept). If they cannot be moved, the save fails with `err: secrets not moved` and nothing changes. A hand edit of this file moves nothing. |
| `PORT` | `2222` | Default listening port (per-bind ports can override it in `LISTEN_ADDRESSES`). The WebUI accepts 1-65535 only; a hand-edited value that is not a whole number in that range starts the server on `2222`. |

## Listening / binds (composable)

Any combination is allowed, the selected binds are merged. If you clear everything, VD Dropbear binds
loopback rather than every interface.

| Key | Default | Meaning |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Listen on `127.0.0.1` / `::1` only. |
| `LISTEN_ALL` | `0` | Listen on every interface (`0.0.0.0` / `::`), exposes the device. |
| `LISTEN_IPV4` | `1` | Include IPv4 binds. |
| `LISTEN_IPV6` | `1` | Include IPv6 binds. |
| `LISTEN_ADDRESSES` | `""` | Extra specific binds, comma-separated: `addr` (uses `PORT`) or `addr:port`, IPv4 or IPv6; an IPv6 address with a port needs brackets: `[addr]:port`. |

> **SSH over USB (no wifi, no ADB).** Turn on the phone's **USB tethering** and add its USB address
> (usually `192.168.42.129`) to `LISTEN_ADDRESSES`, with `LISTEN_ALL` off. The daemon is then reachable
> only through the cable, which is typically faster and steadier than wireless for large transfers.

## Identity

| Key | Default | Meaning |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Send a neutral SSH identity banner so scanners cannot fingerprint the exact server/version. `0` only stops passing `IDENT_STRING`: the patched binary has no product/version banner and sends its neutral built-in `SSH-2.0-ssh`. |
| `IDENT_STRING` | `""` | A custom identity string, used when `HIDE_IDENT=1`. It must start with `SSH-2.0-`, be shorter than 64 bytes and have no spaces and no `-` after that prefix; otherwise, or when empty, the neutral built-in `SSH-2.0-ssh` is sent. The WebUI refuses to save a non-empty value that does not follow this rule while `HIDE_IDENT=1`. |

## Authentication

A login runs as the account you authenticate as. Keys log in as **root** only: the authorized keys sit in root-only storage, which Dropbear opens as the account logging in, so a key never logs in as another account. A lower-privilege account (`shell`, `system`) logs in with a password account. Keys are the default; passwords are opt-in.

| Key | Default | Meaning |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Allow public-key login (reads the authorized keys in the secret store). |
| `PASSWORD_AUTH` | `0` | Allow password login. When off, the daemon is started with password auth disabled. |
| `MAX_AUTH_TRIES` | `3` | Maximum authentication attempts per connection. A value that is not a whole number counts as `3`; empty or `0` leaves Dropbear's own limit. |

## Session / environment

| Key | Default | Meaning |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Login shell (absolute path). Blank = account default. |
| `HOME_DIR` | `/data/adb` | Session `HOME` and starting directory (absolute path). Blank = root's home (`/`). |
| `EXTRA_ENV` | `""` | Extra environment, `K=V;K2=V2` (needs `PASS_ENV` on). A pair named `DROPBEAR_*` is skipped and logged: that prefix is reserved for the module's own settings. |
| `PASS_ENV` | `1` | Pass the daemon's environment (the platform variables it was started with, such as `BOOTCLASSPATH`) on to login sessions (Dropbear `-e`). Tools run over SSH that call into the Android framework (`am`, `content`, `pm`) need it. `0` gives sessions a bare login environment. |
| `IDLE_TIMEOUT` | `0` | Disconnect after N idle seconds. `0` (or a value that is not a whole number) disables. |
| `KEEPALIVE` | `0` | Send a keepalive every N seconds. `0` (or a value that is not a whole number) disables. |
| `RECEIVE_WINDOW` | `""` | Dropbear receive window size. Empty uses the default. |

## Forwarding (off by default)

| Key | Default | Meaning |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Allow local (`-L`) port forwarding. |
| `ALLOW_REMOTE_FORWARD` | `0` | Allow remote (`-R`) port forwarding. |
| `GATEWAY_PORTS` | `0` | Let forwarded remote ports bind to all interfaces. |

## Host key

| Key | Default | Meaning |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Host-key type: `ed25519` or `ecdsa`. Generated on first start into the secret store. |

> **RSA was dropped as a host-key type**: its legacy `ssh-rsa` (SHA-1) signatures are insecure, and `ed25519` and `ECDSA` are modern, much stronger and faster.

## The secret store

Not configured here, resolved from `START_IN_BFU`:

- **AFU (default):** `/data/misc_ce/0/vddropbear/secret`, credential-encrypted, available only after
  you unlock the device.
- **BFU:** `/data/adb/vddropbear/secret`, device-encrypted, readable before first unlock.

It holds the host key, `authorized_keys`, and the `passwd` hash file. With public-key login on, each start
sets `authorized_keys` back to mode `0600`, owner root: the SSH server refuses a keys file that is
group- or other-writable or owned by another account. See
[BUILDING.md](BUILDING.md) for the password hash format.

## Interface preferences

The WebUI's language, theme and interface scale are **not** part of this configuration. They are
personal display settings, kept by the WebUI on the device and chosen under **Interface** in its
**Settings** tab, with no effect on the daemon or the config file. See the [user guide](USER-GUIDE.md).

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](../CONTRIBUTING.md)._
