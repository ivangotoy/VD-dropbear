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
use `KEY=value` with no spaces around `=`, and quote a value with spaces or `;`. Settings are not secret and live on device-encrypted
storage, secrets (host keys, authorized keys, password hashes) live in the secret store, never here.

Apply changes by restarting the daemon (the WebUI's **Save & restart** does this). A hand-edited
number or host-key type that cannot be used takes its default, and the start says so in `daemon.log`
(for example `config: PORT is not valid, using 2222`); so does an `IDENT_STRING` the server will not send
(`config: IDENT_STRING is not valid, using SSH-2.0-ssh`). The last configuration that really started is kept in
`config.good`: when a new one cannot start, its port, binds, receive window, host-key type and `START_IN_BFU`
come back from there. Those may be wider than the new ones, so a login or forwarding permission then stays on
only if both configurations grant it.

## General

| Key | Default | Meaning |
|-----|---------|---------|
| `ENABLED` | `1` | Allow the daemon to run. `0` blocks every start (boot, Action, WebUI), and applying it stops a running daemon and its sessions. |
| `START_IN_BFU` | `0` | `0`: start only after first unlock (AFU), secrets stay on credential-encrypted (CE) storage. `1`: also start before first unlock (BFU), secrets live on device-encrypted (DE) storage, readable before unlock. Changing it in the WebUI moves the secrets, a hand edit does not. |
| `PORT` | `2222` | Default listening port (per-bind ports can override it in `LISTEN_ADDRESSES`). |

## Listening / binds (composable)

Any combination is allowed, the selected binds are merged. If you clear everything, VD Dropbear binds
loopback rather than every interface.

| Key | Default | Meaning |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Listen on `127.0.0.1` / `::1`. Alone, no other machine can connect, and every app on the device still can. |
| `LISTEN_ALL` | `0` | Listen on every interface (`0.0.0.0` / `::`), exposes the device. |
| `LISTEN_IPV4` | `1` | Include IPv4 binds. |
| `LISTEN_IPV6` | `1` | Include IPv6 binds. |
| `LISTEN_ADDRESSES` | `""` | Extra specific binds, comma-separated: `addr` (uses `PORT`) or `addr:port`, IPv4 or IPv6; an IPv6 address with a port needs brackets: `[addr]:port`. |

At boot, an address that does not exist yet (Wi-Fi still connecting, for example) is bound by the daemon itself once it appears, whether the daemon was waiting for it to start or was already running on its other addresses. After a start by hand, the status shows the addresses it could not listen on: restart the daemon once they exist. Only IPv4 addresses are checked: while the daemon runs on another address, a missing IPv6 one is neither shown nor retried.

> **SSH over USB (no wifi, no ADB).** Turn on the phone's **USB tethering** and add its USB address
> (see it with `ip addr`, newer Android versions change it) to `LISTEN_ADDRESSES`, with `LISTEN_ALL` off. The daemon is then reachable
> only through the cable, which is typically faster and steadier than wireless for large transfers.
> The address is bound when the daemon starts, so turn tethering on first, then **Save & restart**.

## Identity

| Key | Default | Meaning |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Use `IDENT_STRING` when it is valid. The banner is neutral (`SSH-2.0-ssh`) in every other case, `0` never reveals the version. |
| `IDENT_STRING` | `""` | A custom identity: `SSH-2.0-` plus a name, under 64 characters, no space or further `-`. Empty or invalid uses the neutral default. |

## Authentication

A login runs as the account you authenticate as. Keys log in as **root** only: the authorized keys sit in root-only storage, which Dropbear opens as the account logging in, so a key never logs in as another account. A lower-privilege account (`shell`) logs in with a password account. Keys are the default; passwords are opt-in.

| Key | Default | Meaning |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Allow public-key login (reads the authorized keys in the secret store). |
| `PASSWORD_AUTH` | `0` | Allow password login. When off, the daemon is started with password auth disabled. |
| `MAX_AUTH_TRIES` | `3` | Failed attempts allowed per connection. `0`, blank or invalid means `3`. |

## Session / environment

| Key | Default | Meaning |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Login shell (absolute path). Blank = account default. The WebUI refuses a path that is not an executable file; a start with one uses the account default and says so in `daemon.log`. Before the first unlock the path is not checked. |
| `HOME_DIR` | `/data/adb` | Session `HOME` and starting directory (absolute path). Blank = root's home (`/`). Only root can enter the default one. |
| `PASS_ENV` | `1` | Pass the daemon's platform environment (`BOOTCLASSPATH` etc.) to login sessions, needed by root-ops tools run over SSH that shell out to the Android framework (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Extra environment, `'K=V;K2=V2'` (needs `PASS_ENV` on). An entry that is not `NAME=value` is skipped. Names starting with `DROPBEAR_` are ignored. `PATH`, `HOME`, `SHELL`, `USER` and `LOGNAME` never reach a session, the server sets them itself, and the start names them in `daemon.log`: use `HOME_DIR` for the home directory and `LOGIN_SHELL` for the shell. |
| `IDLE_TIMEOUT` | `0` | Disconnect after N idle seconds. `0` disables. |
| `KEEPALIVE` | `0` | Send a keepalive every N seconds. `0` disables. |
| `RECEIVE_WINDOW` | `""` | Dropbear receive window size. Empty uses the default. |

## Forwarding (off by default)

| Key | Default | Meaning |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Allow local (`-L`) port forwarding. |
| `ALLOW_REMOTE_FORWARD` | `0` | Allow remote (`-R`) port forwarding. |
| `GATEWAY_PORTS` | `0` | Let forwarded remote ports bind to all interfaces (needs `ALLOW_REMOTE_FORWARD`). |

## Host key

| Key | Default | Meaning |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Host-key type: `ed25519` or `ecdsa`. Generated on first start into the secret store. |

> **RSA was dropped as a host-key type**: its legacy `ssh-rsa` (SHA-1) signatures are insecure, and `ed25519` and `ECDSA` are modern, much stronger and faster.

> **An `ecdsa` host key made by a version before v1.17** came from a Dropbear with a flaw in how it generated them
> (CVE-2026-146431). Delete `hostkey_ecdsa` from the secret store and restart to get a new one.

## The secret store

Not configured here, resolved from `START_IN_BFU`:

- **AFU (default):** `/data/misc_ce/0/vddropbear/secret`, credential-encrypted, available only after
  you unlock the device.
- **BFU:** `/data/adb/vddropbear/secret`, device-encrypted, readable before first unlock.

It holds the host key, `authorized_keys`, and the `passwd` hash file. With public-key login on, each start
sets `authorized_keys` back to mode `0600`, owner root: the SSH server refuses a keys file that is
group- or other-writable or owned by another account. See
[BUILDING.md](BUILDING.md) for the password hash format.

## Updater

The **Updates** tab keeps its own settings in `/data/adb/vddropbear/vdlu/config`:

| Key | Default | Meaning |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Check for updates, and install them, when the WebUI opens. |
| `auto_on_reboot` | `1` | The same at every boot, even when the daemon is disabled. With `0`, an update that already waits for a reboot is still finished. |
| `silent_update` | `0` | Do not show the reboot bar. |
| `boot_retry_interval` | `30` | Seconds between tries at boot when there is no network, none that `net_policy` allows, or the connection breaks. After each failed request the wait doubles, up to 15 minutes, as long as the network stays. |
| `boot_retry_minutes` | `1440` | How long to keep trying; the time the phone sleeps does not count. `0` disables the retry. |
| `net_policy` | `any` | Network allowed for downloads: `any`, `wifi` or `mobile`. The small check for a new version runs on any network. |
| `source` | the public feed | Where the signed feed is read from. |
| `key_id` | `ivangotoy-2026` | The key the feed must be signed with. Leave it as it is. |
| `channel` | `stable` | Release channel of the feed. Only `stable` exists. |
| `profile` | `hardened` | Signature required and downgrades blocked. Leave it as it is. |

The updater never changes its own files (the `vdlu/` folder of the module): a new engine or signing key arrives only by installing the `.zip`.
A new daemon binary takes effect at the next restart of the daemon.

Set both `auto_` keys to `0` and the module makes no network request unless you press a button.

## Interface preferences

The WebUI's language, theme and interface scale are **not** part of this configuration. They are
personal display settings, kept by the WebUI on the device and chosen under **Interface** in its **Settings** tab, with
no effect on the daemon or the config file. See the [user guide](USER-GUIDE.md).

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](../CONTRIBUTING.md)._
