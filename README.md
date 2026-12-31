<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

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

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/USER-GUIDE">User guide</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/CONFIGURATION">Configuration</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ARCHITECTURE">Architecture</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/AI-AGENTS">AI agents</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** English · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

A **standalone, fully configurable [Dropbear](https://matt.ucc.asn.au/dropbear/) SSH server**
packaged as a KernelSU / APatch / Magisk module. It launches on its own and depends on no other module.

> ⚠️ **A login defaults to a full ROOT shell.** Treat this like the keys to
> the device: prefer public keys over passwords, and keep the port off the public Internet.

## Screenshots

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Why

Android's built-in way to get a shell on your own phone is ADB (USB debugging), and turning it on is
invasive and self-exposing. `adb_enabled` and `development_settings_enabled` are world-readable
settings, any app, SDK or anti-fraud / RASP library can read them, the connection is logged, and
there is no supported way to hide that ADB is, or ever was, enabled. The exposure follows you even on
a stock, non-rooted phone: to get a shell, you have to announce it.

VD Dropbear is the private alternative. On a rooted device it gives you a real SSH server (root
shell, SFTP and rsync over the network) with no `adb_enabled` tell, no USB-debugging flag, a banner
that hides the version, and credentials you control. Your access stays yours, instead of a
globally-readable "I am being debugged" flag that anything on the device can read.

## Features

- **One daemon, always.** It starts at boot and from the manager's **Action** button, and you can
  **start / stop / restart** it from the WebUI at any time, never more than one instance.
- **Everything is configurable** from the WebUI (or `/data/adb/vddropbear/config`):
  - port, and bind to loopback / all / IPv4 / IPv6 / specific addresses
  - **start before first unlock (BFU) or only after it (AFU)**, a single toggle
  - public-key and/or password authentication, max auth tries
  - login shell, `HOME`, extra environment
  - idle timeout, keepalive, receive window
  - local / remote port forwarding and gateway ports (all **off** by default)
  - host-key type (ed25519 / ecdsa)
- **Hidden version banner.** The SSH protocol requires *a* banner, so it cannot be removed, but VD
  Dropbear replaces it with one that names neither the server nor its version. The key exchange can still
  tell that it is a Dropbear, so this hides the version, not the software.
- **Secrets stored sensibly** (see [Security model](#security-model)).
- **Bring your own credentials.** Add authorized keys and password accounts. A key logs in as **root**
  only; a password account is for **root** or a lower-privilege Android account (`shell`, `system`) and
  logs in as that account. The WebUI asks for a password of at least 12 characters and never stores it
  in clear text.
- **File transfer and sync built in.** The bundle ships `sftp-server`, `scp` and `rsync`, so SFTP,
  sshfs, GUI clients and backups all work over the same connection.
- **SSH over USB, no ADB.** Turn on USB tethering and bind the daemon to the USB address: the same session over the cable, faster and steadier than wifi for large transfers.
- **Every device and emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. The daemon is built for Android 7.0 and newer, the file-transfer tools for Android 9.
- **Localized, themeable WebUI.** The interface speaks 22 languages (right-to-left aware for Arabic
  and Persian), with **System / Dark / Light** themes and an adjustable interface scale. Each choice
  is remembered on the device, all under **Interface** in the **Settings** tab.

## AI agents

A standing SSH endpoint turns your phone into something an **autonomous AI agent can operate
directly**. Any agent that can drive a shell or an SSH connection (Claude Code, aider, an
LLM-in-the-loop script, your own automation) gets a real root session on the device, over the
network, with no USB tether and none of ADB's self-exposing debug flags. The agent sees a normal
Linux-like shell and can:

- read and edit files, flip settings, and manage modules, packages and services;
- triage logs, pull artifacts, and run diagnostics or forensics on demand;
- move and sync files both ways over `scp` / `sftp` / `rsync`, for backups, migrations or provisioning;
- drive a whole fleet of rooted devices from one place, each reachable by its own key.

Because the project is built to be **AI-friendly**, with a documented configuration file, an explicit
runtime [env contract](patches/README.md), predictable paths and plain-text status, an agent can
discover how to use it without guesswork.

> **Root by default, so treat it like root.** A default login lands as root. Keys log in as root only
> (the key file sits in root-only storage, and Dropbear opens it as the account logging in); a
> lower-privilege account (`shell`, `system`) needs a password account; see the warning below. When you
> hand access to an agent, give it its own credential (not your personal key); to limit its reach to
> `shell`, that credential has to be a `shell` password account, otherwise keep password auth off. Scope
> the binds to the networks you trust (a VPN address, or loopback when the agent runs on the device
> itself, never the open internet), and remember that removing a key blocks new logins, and **Stop** in
> the WebUI also closes every open session.

## Install

Flash the module zip in the KernelSU, APatch or Magisk manager (or from the command line with
`ksud module install` / `apd module install`) and reboot, which is when the manager activates it. Then open its
**WebUI**, set the port and add your keys. Magisk has no WebUI of its own: open the page with an app that
hosts module WebUIs, such as KsuWebUIStandalone or WebUI X.

## Security model

### Where secrets live: BFU vs AFU

`/data/adb` is **device-encrypted (DE)** storage: it is decrypted *before* the user unlocks the phone
(Before First Unlock), so anything there is readable pre-unlock. `/data/misc_ce` is
**credential-encrypted (CE)**: Android keeps it encrypted until the user unlocks (After First Unlock).

- **AFU mode (default, `START_IN_BFU=0`):** the daemon waits for unlock and reads its host key,
  `authorized_keys` and password hashes from CE storage. Maximum protection, SSH works only after the
  device has been unlocked once since boot.
- **BFU mode (`START_IN_BFU=1`):** the daemon starts before unlock so you can SSH in early (for
  example, to unlock the device remotely). Its secrets then live on DE storage and are readable before
  unlock, a deliberate and documented trade-off. Enable it only if you need pre-unlock SSH.

Switching the mode in the WebUI moves the keys, passwords and host key to the other store, so nothing
readable stays behind. If you edit the config file by hand, move them yourself.

We deliberately do **not** add our own encryption on top of CE: it is already encrypted with the
user's credential, and layering another cipher would need a key that has to live somewhere (on DE it
would be exposed, deriving it from the user credential just re-implements CE). That would buy a false
sense of security, not real protection.

### Passwords

Password login is **off by default**, because a login defaults to root and keys are far safer. When you do
set a password, the WebUI asks for at least 12 characters and stores only a hash, never clear text.

## Build

The server binary is built from **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** with
a small, auditable patch set (see [`patches/`](patches/)): a neutral/configurable identity string,
config-driven paths for `authorized_keys` and the password file, the session's home and login shell
from the config, `/system/bin/sh` accepted as a login shell on Android, an escaped quote inside an
`authorized_keys` `command="..."` that no longer ends the option list, and the folder of the bundled tools
handed to a session that is not root (interactive PTYs need no patch:
`configure` finds bionic's `openpty()`). The binaries are rebuilt locally with `scripts/build.sh` and committed, with their sha256 in `module/bin/PROVENANCE.json`, which CI checks before it assembles the zip. See
[`.github/workflows/`](.github/workflows/) and [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Incremental updates (VDLU)

VD Dropbear ships the **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** engine (vendored in `module/vdlu/`): the module updates itself by fetching only
the files that changed (content-addressed blobs + a signed `manifest.json`), instead of re-downloading the
whole `.zip`. **Hardened** profile: the ed25519 signature is mandatory and downgrades are blocked, the
full `.zip` stays valid as a fallback.

- **On by default:** it checks the signed feed, and installs what changed, at boot (in the background,
  never stalling it) and when you open the WebUI. Both switches are in the **Updates** tab.
- **LIVE** (no reboot): files are replaced in place. A no-op when no feed is reachable.
- **State** in `/data/adb/vddropbear/vdlu/`, outside the module: settings and downloads survive a reflash, an update in progress does not.
- **WebUI:** an **Updates** panel with a progress toast and cancel, a network policy and a silent mode.

## Documentation

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki)**: the full documentation, browsable online.
- **[User guide](https://github.com/VD171/VD-dropbear/wiki/USER-GUIDE)**: install, keys, passwords, connecting, file transfer, BFU/AFU.
- **[Configuration](https://github.com/VD171/VD-dropbear/wiki/CONFIGURATION)**: every setting, with defaults.
- **[Architecture](https://github.com/VD171/VD-dropbear/wiki/ARCHITECTURE)** and **[File structure](https://github.com/VD171/VD-dropbear/wiki/FILE-STRUCTURE)**: how the module and daemon work, and where everything lives.
- **[AI agents](https://github.com/VD171/VD-dropbear/wiki/AI-AGENTS)**: using an autonomous agent over SSH, safely.
- **[Building](https://github.com/VD171/VD-dropbear/wiki/BUILDING)**: the build, and the Android crypt()/cross-compile story.
- **[Contributing](CONTRIBUTING.md)** and **[Security](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** and **[Code of Conduct](CODE_OF_CONDUCT.md)**.

Every wiki page is also translated into each language in the switcher above, the same sources live under [`docs/`](docs/).
<!-- /vd-docs -->

## See also

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: global device fingerprint spoofing, whole-device with per-app scope and a WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: full app and data backup and restore as root, driven entirely from a WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: your Google services (RCS, Wallet, Play Integrity attestations), read on your device via root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: a frictionless root sideload installer for single, batch and split APKs, with a Play Protect verifier toggle and install-source spoofing.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: a device method debugger that reads each item through every method that can read it and compares them side by side.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: a flashless, incremental self-update engine embedded into KernelSU, APatch and Magisk modules.
- **[VDModules](https://github.com/VD171/VD-Modules)**: the home and catalog of VD171's Android ecosystem.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: a dataset of Pixel `build.prop` fingerprints (fork of [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: use Telegram as an object store from a tiny Go CLI.

## Contacts

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## License

VD Dropbear's own code is **Apache-2.0**, see [LICENSE](LICENSE). The module also bundles third-party
binaries: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT-style), OpenSSH's `sftp-server` and
`scp` (BSD), and `rsync` (GPL-3.0), each under its own license, see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), including how we comply with the GPL for rsync. Our
Apache-2.0 code is unaffected (the GPL binary is merely aggregated, not linked).

## Trademarks

VD Dropbear is an independent, unofficial project, not affiliated with or endorsed by any third party.
"Android" is a trademark of Google LLC. "SSH" is a registered trademark of SSH Communications Security.
VD Dropbear runs entirely on your device.

## Tags

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

## Builds from this repository

Releases published here are built by `.forgejo/module-ci.sh` from this repository's `main` at the dispatched
commit; upstream changes reach `main` only by a reviewed merge, and the build stops while upstream has a commit
`main` does not contain. The
root manager's update check reads this repository's `.forgejo/update.json` (`updateJson`). The VDLU updater
described above ships too, fed only from this repository: its keyring holds only this fork's key
(`ivangotoy-2026`, `.forgejo/vdlu/`), its `source` is
`https://git.digtvbg.com/ivangotoy/VD-dropbear/raw/branch/main/.forgejo/vdlu-feed`, and the zip carries the
static `curl` it fetches with (`bin/<abi>/curl`, built with VDLiveUpdate's script); it never fetches upstream's feed. The
release CI signs each release's feed with that key (a repository secret, never in the repository), ships the
signed manifest as `vdlu/baseline.json` and commits the feed with `.forgejo/update.json`. Flashing a release
over an install that followed another feed (upstream's included) moves it to this feed and key.

## More KernelSU modules

Check out my other great KernelSU modules here: https://git.digtvbg.com/explore/repos?q=kernelsu-module&topic=1

---

📣 **Join the channel for updates:** @Priv8_VD https://t.me/Priv8_VD
