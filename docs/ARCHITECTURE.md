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

> **Languages:** English · [العربية](ar/ARCHITECTURE.md) · [Čeština](cs/ARCHITECTURE.md) · [Deutsch](de/ARCHITECTURE.md) · [Español](es/ARCHITECTURE.md) · [فارسی](fa/ARCHITECTURE.md) · [Français](fr/ARCHITECTURE.md) · [हिन्दी](hi/ARCHITECTURE.md) · [Bahasa Indonesia](id/ARCHITECTURE.md) · [Italiano](it/ARCHITECTURE.md) · [日本語](ja/ARCHITECTURE.md) · [한국어](ko/ARCHITECTURE.md) · [Nederlands](nl/ARCHITECTURE.md) · [Polski](pl/ARCHITECTURE.md) · [Português](pt/ARCHITECTURE.md) · [Русский](ru/ARCHITECTURE.md) · [Svenska](sv/ARCHITECTURE.md) · [ไทย](th/ARCHITECTURE.md) · [Türkçe](tr/ARCHITECTURE.md) · [Українська](uk/ARCHITECTURE.md) · [Tiếng Việt](vi/ARCHITECTURE.md) · [中文](zh/ARCHITECTURE.md)

---

# Architecture

VD Dropbear is a KernelSU / APatch / Magisk module that runs exactly one Dropbear SSH daemon, driven
entirely by configuration. Nothing about the SSH server is hard-coded to one device, everything
specific is runtime config or a secret.

## Pieces

- `module/common/vddropbear.sh` is the core library: load config (with safe built-in defaults),
  resolve the secret store, ensure a host key, build the Dropbear argument vector, and manage a single
  daemon instance (start / stop / status / restart).
- `module/service.sh`: boot entry. Honours the BFU/AFU start policy, in AFU mode it waits for
  credential-encrypted storage to unlock without stalling boot.
- `module/action.sh` is the manager's **Action** button: start the daemon when it is stopped, report
  it when it already runs (open sessions are left alone). It never reads stdin
  and detaches the daemon into its own session, so the manager does not hang. A failed start prints the
  last five lines of `state/daemon.log`.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: the WebUI backend and page.
- `patches/`: small, auditable patches applied to upstream Dropbear at build time.
- `scripts/build.sh`, `scripts/build-bundles.sh`: build the committed binaries; `.github/workflows/release.yml`
  packs and publishes the upstream release. This fork's releases come from `.forgejo/module-ci.sh` and
  `.forgejo/module-ci.conf` instead (the GitHub workflows do not run here).

## Daemon lifecycle (single instance)

`vddb_start` loads the config, ensures a host key exists, stops any running listener, spawns one daemon
and waits for it to come up. Every open session is a fork of the listener with the same process name, so
the listener is identified by its pid file. A restart replaces only the listener and open sessions
survive, while `vddb_stop_all` (the WebUI's **Stop**, or `ENABLED=0`) closes them too.
A configuration that never started and fails is started again with the launch settings of the last one that
worked (`config.good`), at boot, from Action and from the WebUI alike. The binary is shipped as `vddropbear`, so its process name matches `pgrep -x` exactly (Android
`mksh` has no `exec -a`). It is launched with `setsid` so it detaches from the caller's process group,
which is what keeps the manager's Action from blocking. Dropbear forks one child per connection and
the children keep that name, so the listener's pid is the one in `state/vddropbear.pid`, which Dropbear
writes itself (`-P`) once it listens: a
restart stops only that pid and open SSH sessions survive it, while the WebUI's **Stop** also ends them.
Starts, stops, saves and changes of the key and account lists run one at a time under `state/start.lock` (pid and boot id of the holder): one
that finds the lock held waits, takes it over when the holder is dead or from an earlier boot (or after
about 40 s), goes on unlocked after about 60 s in all (a stuck takeover), and runs unlocked when the lock
cannot be written at all (a full disk). A start returns once
the launch has settled, so the Action and WebUI report the new daemon.

`setsid` never covered cgroups, and that gap was a real regression: the Action button and the WebUI run
inside the manager app, so a daemon started from either inherited the app's freezer cgroup
(`/apps/uid_<uid>/pid_<pid>`, or `/uid_<uid>/pid_<pid>` on Android 12-14 and on builds without
app/system cgroup isolation). Android's `CachedAppOptimizer` freezes that cgroup once it caches the
app, and the daemon is frozen with it while still holding its listening socket. TCP connects keep
completing because the backlog lives in the kernel, but nothing calls `accept()`, so clients hang at
"Connection established ... Local version string" with no error on either side, `/proc/<pid>/wchan`
reads `do_freezer_trap` instead of `do_select`. `vddb_escape_freezer` now moves the spawning shell to
the root cgroup (which the freezer never touches) before the fork, so the daemon inherits the exit. It
is a no-op at boot (already at `/`) and on platforms without the freezer, do not "simplify" the spawn
back to a bare `setsid`.

A start at boot that fails, or that leaves an IPv4 address of `LISTEN_ADDRESSES` unbound, is retried in the background, less and less often, until every IPv4 address is bound or someone stops the daemon. Starts and stops never overlap: one lock puts the boot retry, the Action button and the WebUI in line. The daemon log is cut back to its newest part once it passes 1 MiB.

## The secret store (CE vs DE, BFU vs AFU)

Settings are not secret and live on device-encrypted storage (`/data/adb/vddropbear`), readable at
boot. Secrets (host key, `authorized_keys`, password hashes) default to **credential-encrypted**
storage (`/data/misc_ce/0/vddropbear`), which only unlocks after the user authenticates. Turning on
`START_IN_BFU` moves the secrets to device-encrypted storage so the daemon can run before first
unlock, at the cost of those secrets being readable earlier. When the
WebUI changes the setting it carries the secrets to the new store and removes the old copy.

## The patch set

The SSH server stays upstream Dropbear, our changes are a few reviewable patches (see
[patches/README.md](../patches/README.md)):

- a neutral, runtime-configurable identity banner;
- `authorized_keys` read from an environment-set path (so keys live in the secret store);
- password auth against a PBKDF2 hash file instead of the system `crypt()`/shadow, which Android
  lacks (see [BUILDING.md](BUILDING.md));
- the session's `HOME` and starting directory, and its login shell, set from environment variables
  (`HOME_DIR` and `LOGIN_SHELL` in the config);
- `/system/bin/sh` accepted as a login shell on Android, which has no `/etc/shells`;
- an escaped `\"` inside an `authorized_keys` `command="..."` no longer ends the option list;
- the folder of the bundled tools handed as an open descriptor to a session that is not root, which cannot
  enter `/data/adb`.

## The WebUI

A static page in the manager's WebUI (KernelSU / APatch / WebUI-X). It drives
`module/common/vddb-webui.sh` through the `ksu.exec` bridge: status, start/stop/restart, config
read/write, and management of keys and password accounts. Data crosses the bridge base64-encoded
or shell-quoted, so the shell never interprets it, password hashes are computed in the browser with WebCrypto, so the
clear-text password never leaves the page.

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](../CONTRIBUTING.md)._
