<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Changelog.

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

# Changelog

All notable, real and significant changes to **VD Dropbear** are recorded here.
The format follows [Keep a Changelog](https://keepachangelog.com/), versions are tagged in the
module (`module.prop`) and on GitHub Releases.

## [v1.22] (2026-12-28)

### Fork build (Forgejo), since v1.22-ci34

- **An update server that does not answer no longer costs battery all day.** With the network there, the boot asked it
  every 30 seconds for up to 24 hours. After each failed request it now waits twice as long, up to 15 minutes. It still
  looks for the network every 30 seconds and asks at once over one that was away. An update can come up to 15 minutes
  later after such an outage. The updater never replaces its own files, so this comes only with the zip.

### Fork build (Forgejo), since v1.22-ci33

- **Install this version once as a zip.** The updater never replaces its own files, so the changes to the updater
  itself (the wait for the network at boot, damaged downloads, failed updates, a flash that waits for its reboot, file
  permissions, Cancel and the size limit of downloads) come only with the zip. The rest also comes through the updater.
- **The account `system` no longer has a password login.** Such a session could become root. The next start of the server
  removes a password set for `system` and says so in the log; `root` and `shell` stay as they are.
- **An update also sets the permissions of files whose content did not change.** Before, a version that corrected only
  a file's permissions was installed without them.
- **A cancelled update says how many files it really put in place.** Files that were only downloaded, or had not
  changed, were counted as applied.
- **An update that was killed always ends in a message**, also when the check for the reason gets no answer, and one
  that ends in the moment the page looks is shown as applied, not as an error.
- **The switch "On reboot" shows what the boot does.** Only `auto_on_reboot=1` starts the updater; with `true` or `yes`
  written by hand the switch was on and no boot looked for updates.
  An updater of v1.21 or older, which only a flash replaces, starts with any line that begins with `auto_on_reboot=1`.
- **The status and the Action button no longer list an address the server is not listening on** as one it listens on.
  Action names it as missing, also when the server was already running. IPv6 addresses are not checked.
- **The status no longer says `all-interfaces` when IPv4 and IPv6 are both off**: it names what the server is bound to.
- **A restart from an SSH session no longer passes that session's variables on to later logins** (`SSH_AUTH_SOCK`,
  `SSH_ORIGINAL_COMMAND`, `SSH_TTY`, `TERM` and the like). One you set in `EXTRA_ENV` still reaches them.
- **The server starts at boot on phones where Android never reports the storage as unlocked** (seen on LineageOS and
  HyperOS). It waited for the first unlock for good, and the WebUI refused to change "Start before first unlock".
- **Action no longer replaces a server that another start has just brought up.** It waited for that start and then
  closed the port for a moment for nothing.
- **An address with `[ ]`, `*` or `?` in `LISTEN_ADDRESSES` is always read as written.** A file with a fitting name in
  the current folder could take its place.
- **After a save, a start or a restart the WebUI lists the keys and password accounts of the storage in use.** With
  `START_IN_BFU` changed by hand it could go on showing those of the other one, and offered to remove them.
- **A key or password typed while the one before it is still being saved stays in its field.** It was wiped and never
  added. A number in the Updates panel stays too, when saving the one before it fails.
- **"Update now" and "Retry" wait for a check that is still running**, instead of ending in "A check is already running".
- **"Update now" shows its progress again after the message of an earlier update was closed with the x.** Only the end
  was shown.
- **An update that ends in the moment the WebUI opens is shown as applied**, not as pending with "Resume". One that has
  just started, or downloads while an earlier one waits for the reboot, is followed too.
- **`sftp`, `scp` and `rsync` work for the account `shell`.** They worked for root only, as the tools
  lie in folders closed to every other account. Those folders stay closed: the server hands such a session the tools
  and nothing else (patches/0007). `/data/adb/vddropbear/bin` now holds copies of the tools instead of links; a start
  renews them after an update, and uninstalling removes them. Such a session starts in `/` and uses full paths.
- **A list opens whole inside the part of the page you see**, also with the keyboard open or the page enlarged. Its
  last entries could lie under the keyboard or beyond the edge.
- **Changing the language while the Updates tab is saving or reading its settings keeps what you typed.** The fields
  could go back to the old values, and a switch whose save had failed could show the wrong state for a while.
- **A page opened while the boot looks for updates shows no message** when nothing is new or there is no network.
- **At boot the updater waits for the network in every case.** An update that was already begun, a connection lost in the
  middle, a network `net_policy` does not allow, a clock not set yet: each ended the search until the next boot. It now
  tries again within `boot_retry_minutes`, and leaves alone what you started or cancelled meanwhile.
- **A download that was damaged on the phone is loaded again.** Before, every later update failed because of it.
- **An update that fails no longer deletes or mixes files.** It could delete a file it had never changed, put back files of an
  older version after a flash, or leave files of two versions on a full disk with nothing to finish it from. With no room at
  all it may still be half done until there is some, and then ends by itself.
- **Between a flash and its reboot the updater waits.** It used to update the module that was about to be replaced, which
  then ran as a mix of two versions until the reboot. The page says "Awaiting reboot".
- **A full disk no longer costs an update that waits for the reboot** when a newer version is out by then, and the check
  counts a download that was damaged on the phone as one to load again.
- **After a flash the updater starts from what was flashed.** An update from before the reboot, half done or complete, was
  taken for part of the flashed version: files stayed old or missing, or old ones came back.
- **An entry of `LISTEN_ADDRESSES` without an address no longer opens every interface.** `:2200`, `[]` or a blank before
  the colon did. A start skips such an entry and says so in the log, and the WebUI refuses a new one. **If such an entry
  is your only way in over the network, set a real address or `LISTEN_ALL=1` before you update**: after the next restart
  the server no longer listens there. `LISTEN_ALL=1` listens on `PORT` only: the port of the skipped entry is then not
  open, unless `PORT` is that port.
- **Password hashes, keys and `EXTRA_ENV` values no longer show in the process list**, where adb shell could read them.
- **Saving over a config with a syntax error keeps track of the keys and passwords.** Switching `START_IN_BFU` off left
  them readable before the first unlock, and leaving it on set them aside, so nobody could log in.
- **Links in the WebUI open in the phone's browser.** The website opened inside the root manager, where it could have run
  commands as root. When no browser opens, the page shows the address.
- **A download ends at the size that is signed for the file.** A wrong server could send up to 128 MiB for a file of a few
  bytes, again and again.
- **Cancel ends a running download within a few seconds**, also one that hardly moves. It was looked at only between two
  files. An update that is killed leaves no download running either.
- **Text in an update feed whose signature is not checked yet can no longer pass for the updater's answer.**

### Added
- **The secrets follow the BFU setting.** Changing it in the WebUI moves the keys, passwords and host key
  to the other store. Before, the keys seemed to vanish, the host key changed, and turning BFU off left a
  readable copy behind.
- **The daemon keeps trying at boot.** When an address does not exist yet (Wi-Fi still connecting, tethering
  off), it retries in the background until every address is bound, also when it is already running on the
  others. Before, it stayed down, or stayed without that address, until you restarted it by hand.
- **The status names an address the daemon could not listen on**, and a start says so.
- **A warning before you lock yourself out.** Removing the last key or account, or turning off the last
  login method, asks for a second tap.

### Changed
- **Restart keeps open SSH sessions, Stop closes all of them.** Before, either one could end one session at
  random and leave the rest.
- **Files created over SSH are no longer writable by everyone.** Sessions now start with the usual umask 022,
  before they could inherit 0 from the root manager. The module's own files are closed the same way.
- **An update that waits for a reboot is always finished at the next boot**, also with the check at boot turned
  off. Before, it stayed prepared and was never applied.
- **Uninstalling cleans up after itself.** The daemon log and the updater's downloads and rollback copies are
  removed. Your settings, keys and the updater's own settings stay.
- **Switches mirror in right-to-left languages**, and several interface translations were corrected.
- **The WebUI carries its content security policy in the page itself**, for root managers that do not read it
  from `config.json`.
- **The WebUI on/off switches are visible on older WebViews** (before Chrome 87), where they had no size.
- **Lists fit the screen when the phone is held sideways.** The last languages could not be reached.
- **Dragging a list past its end no longer closes it** nor scrolls the page behind it.
- **Updates panel:** changing the source or channel during a check no longer shows the answer of the old
  one, a check that gets no reply gives up in reasonable time, and the reason an update waits is shown in
  your language.
- **The daemon log no longer grows without limit.** Past 1 MiB only its newest part is kept.
- **Errors stay on screen long enough to be read**, and the longer the message, the longer it stays.
- **`MAX_AUTH_TRIES=0` means the default of 3**, not Dropbear's built-in 10.

### Fixed
- **An open session is no longer mistaken for the daemon.** With the listener down, the status said Running
  and Action refused to start it.
- **Turning Enabled off now stops the running daemon**, not only the next boot.
- **Secrets left readable by an earlier BFU switch are moved to encrypted storage** at the next start.
- **Updater settings that an older version lost or never had are put back at boot**: the feed address, the
  channel and the wait for the network. Values you set are not touched.
- **The updater is more robust** (engine 13): stricter manifest checks, no lost settings, and every run ends with
  a clear result. The updater itself is only
  replaced by installing the zip, so install this version that way once.
- **A malformed entry in Extra environment no longer keeps the daemon down** after a restart.
- **The daemon starts however late you unlock.** It used to give up 15 minutes after boot.
- **A failed read of the settings can no longer be saved back** over the real configuration as all-off.
- **Two quick taps on Remove can no longer delete the wrong key**, and a double tap on Save restarts once.
- **A port or address the daemon cannot start with is rolled back** to the last one that worked, at boot and
  with Action too, instead of keeping it down. Of the old and new login options, the stricter ones apply.
- **An incomplete public key is refused**, and pasting several keys adds all of them.
- **An invalid port is refused** instead of being saved and silently replaced by 2222.
- **Start and Restart report a failure** instead of showing Stopped with no reason, and Restart says so when
  the daemon is disabled.
- **Extra environment can no longer change the daemon itself.** A name such as `PORT` or `PASSWORD_AUTH` in
  `EXTRA_ENV` reached the settings the daemon was launched with. It now only reaches the sessions, and names
  starting with `DROPBEAR_` are ignored.
- **Two starts can no longer run into each other.** The boot retry, the Action button and the WebUI wait
  for one another, so a daemon switched off while a start was under way stays off.
- **A config with a syntax error no longer takes the module down.** Nothing is started from it and the
  daemon that is running keeps serving.
- **A status that answers late no longer repaints a newer one**, a failed restart is no longer hidden by
  the reload that follows a save, and repeated taps on Stop make one stop.
- **A custom identity that was switched off no longer survives** a restart issued from an SSH session.
- **The page no longer freezes while it opens** in managers that block it during each command.
- **Changing the language keeps unsaved settings**, and the Updates panel returns to English.
- **A full disk can no longer truncate the key or password file** while an entry is being changed.

### Fork build (Forgejo)

- **`scp`, `sftp-server`, `rsync` and the server are built anew.** `scp` and `sftp-server` are OpenSSH 10.7p1 (was
  9.9p2) with zlib 1.4 (was 1.3.1), `rsync` is 3.5.3 (was 3.5.2), each with the fixes of its releases, the security
  fixes included. The server is still Dropbear 2026.95, with upstream's password check that does about half the work.
- **"Wi-Fi only" and "mobile only" look below a VPN** at the real network. Before, any VPN, and any interface
  name the updater did not know, counted as Wi-Fi, and an update could load over mobile data. When the network
  below a VPN cannot be told, the updater waits.
- **A zip with a damaged part is refused.** With Magisk it could install as "integrity verified" with
  `service.sh` and other files missing.
- **A config saved with Windows line ends works.** Before, the server stayed down with no reason in the log.
- **A login shell that is not there no longer ends every login.** The WebUI refuses such a path; a start uses the
  account's own shell and says so in `daemon.log`.
- **A password of more than 100 bytes is refused** in the WebUI: the server never accepts one.
- **A mistyped number is refused** in the WebUI, with the name of the setting, instead of being dropped.
- **`scp`, `sftp` and `rsync` work after the Action button in Magisk.**
- **On Android 7 and 8 the updater says why it cannot work**: it needs `awk`, which those versions do not have.
  Before, it only said that the check failed, or gave no answer.
- **Removing the last key or account in the list on a full disk no longer deletes all the others.** A change
  that cannot be written whole is refused, and the list stays as it was.
- **Two changes at the same moment no longer undo each other.** A key removed in the WebUI while a root shell
  changed the list could come back and log in, and two saves that changed the BFU setting could empty both lists.
- **A port written with a leading zero (`08022`) is no longer reported as not listening**, and the boot retry no
  longer restarts the server because of it.
- **A full disk during an update no longer leaves a module file cut short**, the start script of the server
  included. A file that cannot be put back stays the new, whole one, and a later run finishes the update.
- **A start names the `EXTRA_ENV` entries that never reach a session** (`PATH`, `HOME`, `SHELL`, `USER`, `LOGNAME`).
- **Save & restart writes only what you changed on the page.** A setting edited over SSH while the page was open
  got its old value back, so password login could be on again.
- **A value written by hand over several lines keeps its lines** when another setting is saved in the WebUI. They
  were joined into one.
- **The WebUI shows an address or a log line with a `%` in it as it is**, also in APatch and KernelSU up to v3.3.2,
  where the status could stay empty.

## [v1.21] (2026-12-22)

### Added
- **The Updates panel speaks all 22 languages.** Its own strings stayed English before. They now
  follow the interface language like the rest of the WebUI.

### Changed
- **The About tab was rebuilt** into clear sections (privacy note, project, related modules,
  contacts) in the fleet card layout.
- **The interface scale is now a live slider** with a running percentage, in the Interface tab.
- **The manager Action button starts the daemon only when it is stopped** and reports when it is
  already running, instead of restarting it and dropping open SSH sessions.

### Fixed
- **Opening the WebUI no longer freezes it** while the updater checks for updates. The check now
  runs in the background.
- **The Action button no longer reports a false failure** while the daemon is still coming up.
- **The Settings host-key type dropdown uses the themed popup** like the other dropdowns.
- **The About privacy note mirrors correctly in right-to-left layouts** (Arabic, Persian).
- **A corrupted numeric setting falls back to its documented default** instead of silently dropping
  the option, and the port is bounded to a valid range.

### Fork build (Forgejo)

- **An update that was broken off is finished again.** After the new `module.prop` was in place and the
  saved plan was lost, the engine took the module for up to date and left the other files old. It now
  says "up to date" only when the record of the finished update names that version.
- **Two update checks at once give the same answer.** The one from opening the WebUI and the one from
  the button lost each other's result.
- **The Updates panel returns to English** when the interface language does, and its 21 translations say
  what this fork does at boot. The About tab no longer says that updates reach the internet only when used.
- **The scale slider follows the finger**, and the page keeps working when an update breaks off between
  `index.html` and `scripts.js`. The slider is in the **Settings** tab, under **Interface**.
- **The Action button reports a running daemon with the port and binds it really runs with**, also when it
  is disabled in the config. It waits once for a start, and still prints the host-key fingerprint and, for
  a failed start, the last log lines. **Restart** in the WebUI keeps open SSH sessions, as before.
- **The licence text of popt is included** (rsync's own copy is built in).
- Documents in all 22 languages corrected where the code says something else.

## [v1.20] (2026-12-18)

### Changed
- **The language and account dropdowns now use a themed popup** that matches the interface, in place
  of the native OS dropdown that ignored the theme.

### Fixed
- **Embedded panels re-localize the moment you switch language.** The Updates panel no longer keeps the
  previous language until the WebUI is reopened.

## [v1.19] (2026-12-15)

### Fixed
- **Right-to-left layouts (Arabic, Persian) now mirror correctly.** The status grid and the mode pill
  follow the reading direction.
- **The navigation and password-strength accessibility labels, and the loading placeholder, now follow
  the chosen language** (they were fixed English before).

### Changed
- **The reproducible build verifies every downloaded source against a pinned SHA-256** (zlib, rsync,
  OpenSSH), so a tampered or swapped archive aborts the build.

### Fork build (Forgejo)
- Release: when a commit lands on `main` while a release runs, the release's `update.json` commit is now
  made again on the new tip of `main` and pushed (up to five tries); before, the refused push ended the run
  with the release published but `update.json` and the VDLU feed still naming the previous version, so the
  root manager offered no update until the next release.
- A custom `IDENT_STRING` that the server will not send (it must start with `SSH-2.0-`, be shorter than 64
  bytes and have no spaces and no `-` after that prefix) is now named at start in `daemon.log`:
  `config: IDENT_STRING is not valid, using SSH-2.0-ssh`. Before, the server sent its neutral banner with
  no word anywhere. The saved value is unchanged.
- **Changed behaviour:** the WebUI's Save now refuses such an `IDENT_STRING` (`err: bad IDENT_STRING`) and
  writes nothing, while `HIDE_IDENT` is on (the default); an empty value (the neutral banner) and any value
  with `HIDE_IDENT=0` (not sent at all) are saved as before. A config that already holds an invalid value
  keeps it and shows it, but each Save is refused until the field is fixed or emptied.
- The WebUI status shows, while the server runs, the addresses it is set to listen on ("Listening on", for
  example `loopback,192.0.2.5 port 2222`), as the manager's Action button already printed them. The label
  is English in every language for now.
- Adding a key in the WebUI now refuses a key whose data is not valid base64 or does not start with the
  key's own type (`err: bad key data`), for example a paste cut short in the middle of a character group
  or an `ssh-rsa` line carrying an ed25519 key; such a key never logged in. Nothing is written then.
- The SSH server carries a sixth patch (`0006-authorized-keys-escaped-quote.patch`): an `authorized_keys`
  line whose `command="..."` holds an escaped quote and a space (for example `command="echo \"a b\""`) is
  no longer skipped; the server used to end the option list at that space. The command text is passed on
  as written, backslashes included. Adding a key in the WebUI still refuses such lines: a server started
  before the update keeps the old behaviour until its next start. The server binaries are rebuilt from the
  same Dropbear 2026.95 with the merged build script; `dropbearkey` is byte-identical.
- The WebUI key list and the duplicate check of Add key now read `authorized_keys` lines as the server does:
  a line that starts with spaces or tabs and then `#` is a comment, and a bare key after leading blanks is
  skipped by the server (a line with blanks, options and a key still works). Before, such lines were listed
  as keys and adding that key again answered "key already present" although the server did not use it.
- Removing a key by a number that names no key (past the end of the list, `0`, or a blank or comment line)
  now answers `err: no such key` and changes nothing; before, it answered "ok".
- **Changed behaviour:** the WebUI's Remove sends the key line it listed along with its number; the key is
  removed only while that number still holds that line, else `err: key list changed, reload` and the list is
  read again. Before, a second Remove clicked before the list was redrawn, or a hand edit of
  `authorized_keys` in between, removed another key than the one shown.
- The binaries this fork builds (`vddropbear`, `dropbearkey`, `sftp-server`, `scp`, `rsync`, every ABI) are rebuilt
  with Android NDK r30 (30.0.16248370) from the same sources and patches (Dropbear 2026.95 with patches
  0001-0006, OpenSSH 9.9p2, rsync 3.5.2, zlib 1.3.1) and the same API levels (24 for the server and
  `dropbearkey`, 28 for the file-transfer tools); two builds give the same bytes. `module/bin` PROVENANCE
  names the new hashes and toolchain.
- The VDLU signature checker `vdlu/verify/<abi>/ed25519-mini` (every ABI) is rebuilt with Android NDK r30
  from the same TweetNaCl 20140427 sources and build script (VDLiveUpdate 23c27ad, API 28); two builds give
  the same bytes. Its PROVENANCE names the new hashes and toolchain and now gives the sha256 of the `main.c`
  it is built from.
- The static curl the VDLU updater fetches with (`bin/<abi>/curl`, every ABI) is now built by this fork
  with Android NDK r30 from VDLiveUpdate's build script and the same pinned curl 8.11.1 and Mbed TLS 3.6.7
  tarballs (API 28); two builds give the same bytes. `.forgejo/vdlu/PROVENANCE.json` names the new hashes
  and the recipe.

## [v1.18] (2026-12-11)

### Added
- **The WebUI is now available in 21 languages besides English,** with a language selector in Settings.
- **An interface-scale control in Settings,** to size the UI up or down.

### Changed
- **The WebUI adopts the shared fleet shell** (theme, scale, the i18n engine and self-hosted fonts), so it
  reads and behaves consistently with the other VD modules. The daemon, the root bridge and every existing
  control are unchanged.

### Fixed
- **The status readout refreshes correctly after Start, Stop and Restart.**

### Fork build (Forgejo)
- The SSH server is Dropbear 2026.95 built with the fork's patch set: it keeps accepting `/system/bin/sh` as
  the login shell on Android 7 to 10 and writes no wtmp/lastlog records. 2026.95 fixes an ECDSA signing
  timing leak (host keys of type `ecdsa`), checks the `authorized_keys` file's own owner and mode again
  (not only its directories), and no longer allows
  unix-socket forwards for keys restricted with `restrict`, `permitopen` or `no-port-forwarding`. An update
  installs the new server binary; a running server keeps the old one until its next start.
- When the manager's Action button cannot start the server, its output now ends with the last five lines
  of `daemon.log` (for example "disabled (ENABLED=0), not starting"), not only the log's path.
- When the Action button has started the server, its output also shows the host-key fingerprint
  (`hostkey: SHA256:...`), to compare with the one an SSH client shows at its first connection; with no
  WebUI at hand this was nowhere on the device.
- A host key that cannot be generated is logged with `dropbearkey`'s own message (for example a full disk
  or a permission error), so the Action output and the WebUI status say why the server did not start;
  `daemon.log` used to say only "no host key".
- At boot in the default (AFU) mode, `daemon.log` records the wait for the first unlock and, when the
  device stays locked for 15 minutes, that the server was not started and how to start it. Before, the
  boot gave up without a word and the WebUI showed only "Stopped".
- The user guide has a "Without the WebUI" section for managers that open no module WebUI (Magisk):
  adding a key, making a password line with `python3` on a computer, and editing the config from a root
  shell.
- Adding a key in the WebUI also takes the restrictions the server supports in front of it (`restrict`,
  `command="..."`, `no-port-forwarding`, `no-agent-forwarding`, `no-X11-forwarding`, `no-pty`,
  `permitopen`, `permitlisten`), so a key can be pinned to one command. Any other option (for example
  `from=`) is refused with `err: unsupported key option`: the server ignores such a line. A key that is
  already in `authorized_keys` on another line is refused with `err: key already present (remove it
  first)`, because the server uses the first line holding a key; before, it was appended and that line
  never applied.
- A key whose `command="..."` holds escaped quotes (`\"`) placed so that the server ends the option list at
  a space inside the command (for example `command="echo \"a b\""`) is refused with
  `err: unsupported key option`: the server pairs every `"`, escaped or not, when it looks for the end of
  the options, so it ignored that line, while the WebUI answered "Key added".
- Pasting several keys at once in the WebUI is refused with `err: one key per line` and adds nothing;
  before, only the first line was added while the page said "Key added". Add the keys one by one.
- A start logs each hand-edited `PORT`, `MAX_AUTH_TRIES`, `IDLE_TIMEOUT`, `KEEPALIVE`, `HOSTKEY_TYPE` or
  `RECEIVE_WINDOW` value it could not use, with the default it took instead (for example
  `config: PORT is not valid, using 2222`), so a server listening on another port than the one written
  says why.
- While the server is stopped, the WebUI status shows the last three lines of `daemon.log`, so a Start,
  Restart or Save that did not bring it up says why instead of only "Stopped". The backend's `status` answer
  has a new `last_log=` line for it (empty while the server runs).
- Each start sets the `authorized_keys` file back to mode 0600, owner root (with public-key login on): the
  2026.95 server refuses a keys file that is group- or other-writable or owned by another account, so a
  hand-placed file with such a mode no longer stops key login.
- A hand-edited `PORT`, `MAX_AUTH_TRIES`, `IDLE_TIMEOUT` or `KEEPALIVE` that is not a plain whole number
  (for example `+22`, `1+1` or ` 22`), or a `PORT` outside 1-65535, no longer reaches the server's command
  line or the shell's arithmetic: it falls back to the default (`2222`, `3`, `0`, `0`). Before, a bad
  `MAX_AUTH_TRIES` dropped the limit to the server's own default of 10 tries.
- Starts and stops (Action, WebUI, boot) now run one at a time under `state/start.lock`. Before, a
  start that overlapped another could remove the pid record of the daemon the other had just launched and
  launch a second one, which failed to bind while the record named it and the listener went unrecorded.
  A start waits for the lock (taking it over from a dead holder, or after about 15 s; at most about 30 s
  in all) and runs unlocked when the lock cannot be written, so SSH still comes up on a full disk.
- The WebUI shows a failed backend reply as an error instead of acting on it: a failed status read shows
  the status as "unavailable" (not "Stopped"), a failed config read keeps the form and Save then writes
  nothing (before, saving the empty form wrote `ENABLED=0` and blanked every setting), a failed key or
  account list read is no longer listed as a row, and an error from Start, Stop, Restart or the restart
  after Save is shown.
- `bin/PROVENANCE.json` no longer says upstream's byte-identity CI covers every shipped hash: it covers
  `dropbearkey`, `scp` and `sftp-server` only; `vddropbear` and `rsync` are built by this fork.
- `THIRD-PARTY-NOTICES.md` lists the bundled `curl` and the WebUI fonts (Poppins, Roboto Mono, SIL OFL
  1.1) with their copyright lines, and points to `scripts/build-bundles.sh` for the pinned rsync release
  and build recipe (the GitHub build workflow it named does not run for this fork).

## [v1.17] (2026-12-10)

### Added
- **A new About tab in the WebUI, with a See also list of the sibling VD modules.** Each entry links to
  its repository with a short description.

### Changed
- **The Dropbear SSH daemon is rebuilt from upstream 2026.95** (was 2026.94), with the VD patch set
  reconciled to the new tree. The binaries stay reproducible and CI-verified byte-for-byte.
- **VDLU update engine 10: the stale-plan self-heal now also runs before a pre-reboot `run`/`resume`.** A
  module reflashed to a higher versionCode can no longer resume a stale downgrade plan left from before
  the reflash.

## [v1.16] (2026-12-09)

### Changed
- **The session home defaults to `/data/adb` when the config does not set it.** A live configuration
  missing `HOME_DIR` now lands the session on `/data/adb` (the same value fresh installs ship), instead
  of falling back to `/`.

### Fixed
- **Adding a public key no longer silently drops one that is a substring of an existing entry.** The
  duplicate check is now a whole-line match, so a distinct `authorized_keys` key is never mistaken for a
  duplicate and skipped.
- **`EXTRA_ENV` values are kept literal.** A glob metacharacter in an extra environment value (for
  example `MSG=*`) is no longer pathname-expanded against the daemon's working directory.

### Fork build (Forgejo)
- The bundled `rsync` is 3.5.2 (was 3.4.1), built from the release signed by its maintainer: 3.4.1 has
  known flaws in which a malicious rsync server can make the receiving side (root on the device) write
  outside the target directory or corrupt its memory. `sftp-server` and `scp` are unchanged.

## [v1.15.2] (2026-12-01)

### Changed
- **The shipped SSH binaries are now reproducibly built from source in CI.** The daemon and the
  file-transfer tools (`sftp-server`, `scp`, `rsync`) compile deterministically (fixed build epoch,
  build-path remapping, no build-id) with a pinned NDK, and a CI job rebuilds them from this source
  and asserts they are byte-for-byte identical to the shipped binaries. No functional or behaviour
  change, and this makes the root binaries fully auditable (no opaque prebuilt blob).

### Fork build (Forgejo)
- Logins on Android 7 to 10 are no longer refused with "invalid shell": the SSH server now accepts
  `/system/bin/sh`, the login shell Android gives root there (patches/0005). An update installs the new
  server binary; a running server keeps the old one until its next start.
- The flashless updater no longer marks an update installed when its saved plan was lost or emptied (a
  crash during the update): it drops that update with an error and the next check installs it, including
  the files it adds, which were otherwise never installed. Takes effect after flashing this zip.
- A flashless update whose boot was cut off right after it moved a file that needs a reboot into place
  (power loss) now finishes at the next boot; it used to fail with "staged verify failed" at every boot and
  never install a later update. Takes effect after flashing this zip.
- A flashless update run cut off while it saved its update plan (power loss) no longer leaves a partly
  saved plan: the next run used to install the update without the files cut from the plan, and they were
  never installed later. The plan is now saved whole or not at all, and the next run plans the update
  again. Takes effect after flashing this zip.
- A flashless update no longer swaps in a file that needs a reboot when it could not back up the file it
  replaces (for example a full disk): if the new file then failed its check, the module was left without
  that file. The boot now reports the failure and keeps the old file. Takes effect after flashing this zip.
- A flashless update run that is sent SIGTERM or SIGINT now stops; it used to release its lock and go on,
  so a second run could work on the same update at the same time. Takes effect after flashing this zip.
- The Updates tab shows an update check that fails (feed unreachable, manifest or signature refused)
  with its error; the progress toast used to vanish without a message, also while the check ran.
- The Updates tab no longer ends an update it just started or resumed on the journal of the previous run
  (for example "v2 applied" while v3 was still being installed) when its first poll reads that journal
  before the new run has written its own.
- Saving the Updates settings writes the updater config to a temp file and renames it over the old one, so
  a crash during a save can no longer leave it empty (no feed source, boot updates off).
- The SSH server no longer tries to write login records to /var/log/wtmp and /var/log/lastlog, which
  Android does not have: daemon.log loses the failed-open warnings it got at every terminal login and
  logout. An update installs the new server binary; a running server keeps the old one until its next start.
- An `EXTRA_ENV` pair whose name is not a valid variable name (a typo such as `MY-VAR=1`) no longer stops
  the server from starting at boot or from Action: the pair is skipped and named in daemon.log, and the
  other pairs still apply.
- A pair removed from `EXTRA_ENV` no longer stays in the server's environment when the server is
  restarted from inside an SSH session.
- An `EXTRA_ENV` pair named like a setting (for example `PORT=3000`) now only reaches login sessions: the
  server used to listen on that value instead of the configured port the WebUI and Action report.
- An `EXTRA_ENV` value that spans several lines (the config file is read as shell) no longer makes a
  later start remove a system variable whose value matches one of those lines from the server's environment.
- An `EXTRA_ENV` `PATH` now applies to the server process only (the server sets each login's `PATH`
  itself): a `PATH` without the system shell's directory stopped the server from starting, and Action
  reported it as not running.
- With an `EXTRA_ENV` `PATH`, the record of the exported pairs is saved again, so a pair later removed
  from `EXTRA_ENV` is unset at the next start as intended.
- With an `EXTRA_ENV` `PATH` that has no `cat`, two starts at once (for example boot and Action) no longer
  run a second server next to the first.
- An `EXTRA_ENV` pair named `DROPBEAR_*` is now skipped and named in daemon.log: such a pair used to replace
  a value the module sets from its own settings (for example the keys file, also with public-key login off).

## [v1.15.1] (2026-11-29)

### Changed
- **The flashless update engine reports check errors gracefully.** The WebUI's update check now always
  gets a parseable status (busy, offline or check-failed) within a bounded time instead of an empty
  response, so a transient or concurrent check never leaves the Updates panel stuck. The SSH daemon is
  unchanged.

## [v1.15] (2026-11-26)

### Added
- **The `HOME_DIR` and `LOGIN_SHELL` settings now take effect.** A new auditable Dropbear patch lets an
  absolute `HOME_DIR` set the session's `HOME` and starting directory, and an absolute `LOGIN_SHELL` set
  the login shell (both the `SHELL` variable and the shell actually run). Android's bionic ships no
  `/etc/passwd`, so Dropbear forced root's home to `/` and a fixed shell, which silently ignored both
  settings. `HOME_DIR` now defaults to `/data/adb`, and blank keeps the account default (`/` for root).

### Changed
- **Dropped RSA from the host-key types, for security.** Only `ed25519` and `ECDSA` are offered now:
  RSA's legacy `ssh-rsa` (SHA-1) signatures are insecure, and these two are modern, much stronger and
  faster. (RSA is not swept from the codebase: client keys using the secure `rsa-sha2` signatures still
  authenticate, only the host-key option was removed.)

### Fixed
- **Turning public-key login off now fully disables it.** It no longer falls back to Dropbear's built-in
  `~/.ssh/authorized_keys`, so off means off.

### Fork build (Forgejo)
- The flashless updater no longer depends on `find -mmin` to tell a lock just taken by another run from a
  stale one, or to clear a takeover marker left by a killed run; with a `find` that lacks it (toybox before
  Android 8) a fresh lock was taken over and a leftover marker kept every later takeover busy.
- The flashless updater empties its blob cache once an update is done, instead of keeping the blobs of
  every update on the device; an update waiting for a reboot keeps its blobs until the boot finishes it.

## [v1.14] (2026-11-26)

### Changed
- **Updated the flashless updater engine to ENGINE_VERSION 8.** Incremental updates now trim the
  download plan per ABI (a pruned, single-ABI install drops the other ABIs' additions instead of
  re-fetching the full universal tree), and the engine never reverts a module that is already ahead
  of its feed, with a boot-time self-heal of a stale downgrade plan. The SSH daemon is unchanged.

### Documentation
- Canonicalized the READMEs across all 22 languages, added WebUI screenshots, and translated the
  app-freezer-cgroup architecture note into every language.

## [v1.13] (2026-11-25)

### Fixed
- **The daemon no longer inherits the manager app's freezer cgroup.** Starting or restarting it
  from the manager's Action button or the WebUI forked dropbear inside the manager app's cgroup
  (`/sys/fs/cgroup/apps/uid_<n>/pid_<m>`). When Android cached the manager it froze that whole
  group, and the frozen daemon kept its listening socket open while never accepting a connection:
  clients finished the TCP handshake, printed `Connection established ... Local version string`,
  and then hung indefinitely because the banner never arrived. The spawn path now moves itself to
  the root cgroup (which the freezer never touches) before forking, so the daemon survives the
  manager being put to sleep. `setsid` was never enough: it detaches the session, not the cgroup.
  Diagnosed and fixed by Konstantin Nikiforov (@helllamer, GitHub PR #3).

### Fixed (Forgejo fork build)
- Switching START_IN_BFU in the WebUI also fails with `err: secrets not moved` and changes nothing when a
  secret cannot be renamed into the other store, instead of answering `ok` with the secret left in the old one.
- A start that cannot leave the manager app's cgroup logs it in `daemon.log` instead of failing silently, and
  no longer prints a shell error in the Action output.
- A start from the manager app also leaves the app's cgroup on Android 12-14 (and on later builds without
  app/system cgroup isolation), where the app sits in `/sys/fs/cgroup/uid_<n>/pid_<m>` with no `apps/` prefix;
  before, only `/sys/fs/cgroup/apps/...` was left and the daemon could still be frozen with the manager.
- Adding a key in the WebUI that is in `authorized_keys` only as a commented-out line adds it, instead of
  answering `ok` and leaving the key unusable.

### Fork build (Forgejo)
- **Flashless updates (VDLU) from this repository.** The zip ships the VDLU updater and the WebUI's Updates tab
  again. Its feed is this repository's `.forgejo/vdlu-feed`, its keyring holds only the fork's key
  `ivangotoy-2026`, and it carries a static curl (`bin/<abi>/curl`), so neither the engine nor the WebUI
  downloads one. Each release's feed is signed by the release CI, and its manifest ships as
  `vdlu/baseline.json`: a device flashed with one release updates to the next without a reflash.
- Flashing this build over an install that followed another feed (upstream's included) switches it to this
  feed and key and to the hardened profile, keeps its other settings, and drops a pending flashless update
  from the old feed.
- A release's versionCode is always above the last published one (a rerun on the same upstream version no
  longer reuses it).
- The updater refuses a manifest with unsigned text next to its signature (it could add files to a validly
  signed update) or with NUL bytes, and holds a feed to the installed versionCode when `current.json` is
  missing.
- The WebUI's Updates panel no longer saves `profile=trusted` (signature not required) when the config has no
  profile, and no longer overwrites the config after a failed read; the blue style of a deferred-download
  toast no longer sticks.
- The updater recovers by itself where it used to need a hand-removed file: a lock left by an earlier boot or
  just being taken, a pending update whose blobs the feed has pruned, and a cancel pressed after a run ended;
  a failed update check ends in an error instead of a stuck "resumable" update, an already downloaded update
  applies without an allowed network, and the CA bundle is no longer emptied under a running download.

## [v1.12] (2026-11-24)

### Changed
- **Updated the flashless updater engine to ENGINE_VERSION 5.** A stricter trust-anchor rule when
  verifying the update manifest, clearer and smaller TLS diagnostics, the apply step now defers while
  the module is busy instead of failing, and tighter download size ceilings (128 MiB / 2 MiB). The SSH
  daemon itself is unchanged.

## [v1.11] (2026-11-22)

### Fixed
- **Stopping or restarting the daemon no longer deletes the `/dev/null` device node.** The daemon ran with
  `-P /dev/null`, and Dropbear unlinks its pid file when it exits, so every stop/restart removed the
  `/dev/null` character device. The next root-side `> /dev/null` redirect then recreated it as a regular
  `0644` file, and from then on every process that opened `/dev/null` failed with `EACCES`, the zygote
  aborted and apps died at launch with no crash record until a reboot. The pid file now lives in the module
  state dir. Reported and fixed by Konstantin Nikiforov (@helllamer, GitHub PR #2).

### Fixed (Forgejo fork build)
- The fork's zip now carries the per-file `.sha256` companions that the v1.10 flash-time integrity gate checks;
  without them the gate had nothing to check.
- Switching START_IN_BFU in the WebUI fails with `err: secrets not moved` and changes nothing when the secrets
  cannot be moved (CE storage locked, target store not writable, a file that cannot be copied), instead of
  saving the new mode and leaving the secrets in the old store.
- Release CI: forge reads are time-bounded so a slow forge fails the run inside the job timeout; a lost reply to
  the publish request no longer fails a release the forge did publish; a failure after the publish logs the
  recovery (the `update.json` to commit, or the release to delete).

## [v1.10] (2026-11-19)

### Added
- **Flash-time integrity gate.** Every shipped file now carries a per-file `.sha256` companion, and the
  installer verifies them and aborts the flash on any mismatch (a corrupted or truncated download). It skips
  cleanly when the flash environment has no `sha256sum -c`, so a legitimate install is never blocked.
- **Light and dark theme for the WebUI.** It follows the device theme by default and a header toggle cycles
  System / Dark / Light, remembered across visits.
- **Accessibility pass on the WebUI:** the tabs are a proper ARIA tablist with arrow-key navigation, the
  setting switches have names, status toasts are announced, and there is a visible keyboard focus ring.

### Fixed
- **Saving settings from the WebUI no longer silently drops the last field.** Choosing a non-default host-key
  type (or any setting that happens to be last in the form) is now written to the config instead of reverting
  on the next load.
- The WebUI now reports a real error if writing a key or password fails (it no longer shows success on a failed
  save), and the ksu.exec command boundary is hardened with explicit argument quoting.

### Changed
- Updated the flashless updater engine. It now builds a CA bundle from the device trust store, so update
  checks verify over HTTPS even on devices without a system CA store, plus hardened manifest handling.

## [v1.09] (2026-11-17)

### Security
- **Hardened the flashless updater's manifest verification.** The signature-profile check now fails closed on
  any unexpected value (a corrupted or malformed `profile` no longer degrades to best-effort verification), and
  every manifest is now bound to its own module id, so a manifest signed for a different module cannot be applied
  to this one. The normal update path was already signature-checked, these close edge cases around a corrupted
  config value and cross-module or MITM feed scenarios.

### Added
- **`PASS_ENV` setting (on by default), the SSH session inherits the daemon's environment.** With it on
  (dropbear `-e`), a login session sees the platform environment the module service was started with, so tools
  run over SSH that shell out to the Android framework (`am`, `content`, `pm`) work instead of failing silently
  with empty output. Turn it off for a leaner, bare login environment. Settable from the WebUI Settings tab.

### Fixed
- The WebUI no longer interrupts an in-progress update to prompt for a reboot.
- Network-type classification now handles IPv6-only Wi-Fi (464XLAT) correctly, so such a link is no longer
  misread as mobile data.

### Fixed (Forgejo fork build)
- Restart (WebUI, Action) replaces only the listening daemon; open SSH sessions stay up. WebUI Stop still ends
  them. The daemon pid is recorded in `state/daemon.pid`; overlapping starts end with one recorded daemon.
- WebUI Start/Stop/Restart print the status again (they failed with exit 126 on a non-executable script).
- A last `authorized_keys` or `passwd` line without a newline is no longer dropped or merged by the WebUI.
- Failed key and password rewrites answer `err: write failed` / `err: install failed` instead of `ok`.
- Switching START_IN_BFU in the WebUI moves the host keys, `authorized_keys` and `passwd` to the other store.
- Saving with ENABLED=0 stops the running daemon; an inherited banner is dropped when HIDE_IDENT is off.
- A PORT outside 1-65535 is refused on save (`err: bad PORT`); an empty host key file is regenerated.
- `daemon.log` is moved to `daemon.log.1` at start once it passes 1 MiB; EXTRA_ENV values are not glob-expanded.
- Action and WebUI Start/Restart wait (up to about 3 s) for the launch before they report, instead of printing
  FAILED / Stopped while the daemon is still starting.
- The WebUI passes its arguments (key index, account name) to the shell single-quoted, so an account name read
  from a hand-edited `passwd` file is never run as a command.
- Removing a key or password account in the WebUI shows the backend's error instead of "removed" when the
  rewrite fails.
- Release CI: a failed run deletes the forge release only while the forge still reports it as a draft, so a
  publish whose reply was lost no longer deletes a published release.

## [v1.08] (2026-11-17)

### Fixed
- **Number inputs are legible again in the WebUI.** The boot-retry fields in the Updates tab used unstyled
  number inputs that rendered with poor contrast on some devices, they now match the other form controls.

### Changed
- Added an Apache-2.0 SPDX and copyright header to the flashless updater engine and the WebUI widget, in
  line with the rest of the project. No behaviour change.

## [v1.07] (2026-11-16)

### Added
- **Choose which networks the flashless updater may download on.** A new `net_policy` setting (and a selector
  in the WebUI Updates tab) decides when the updater is allowed to fetch: `any` (Wi-Fi or mobile, the default
  and the previous behaviour), `wifi` (only on Wi-Fi), or `mobile` (only on mobile data). It classifies the
  active route with a kernel routing-table lookup, so it costs no packet and wakes no radio, and it gates only
  the download (and the boot retry probe), checking for a new version still works on any network, and a fetch
  on a disallowed network is simply deferred and resumed later.

### Changed
- **`net_policy` replaces `allow_metered`.** The old `allow_metered` flag was never actually consulted by the
  updater, `net_policy` is the real, three-way control that supersedes it.

## [v1.06] (2026-11-16)

### Changed
- **The boot update retry is now patient and battery-friendly.** When the device boots offline, the flashless
  updater waits for the network without holding anything: no lock (a manual check or update stays unblocked)
  and no wakelock, so it costs essentially no battery while it waits. It only spends a fetch once a cheap
  routing-table probe shows the network is actually up (no blind radio wake-ups), and a connect timeout keeps
  it from hanging on a captive portal. Because nothing is pinned, the cap is now generous: **`boot_retry_minutes`
  defaults to 1440** (24 hours of awake-time, so it simply catches you the next time you connect, `0` still
  turns it off). `boot_retry_interval` stays 30s.

## [v1.05] (2026-11-16)

### Fixed
- **Public-key login now works in the default (AFU) mode.** Dropbear checks the ownership and permissions of
  every parent directory of `authorized_keys` and rejects any that is group-writable or not owned by root;
  Android's `/data` tree is system-owned and group-writable (`0771`), so a keys file stored there (where the
  module keeps its secrets, on credential- or device-encrypted storage) was rejected and every key was
  refused with `Permission denied (publickey)`, while password login still worked. The daemon now reaches the
  keys through a root-owned, `0700` shim on `/dev` (tmpfs), so the directory chain Dropbear walks is clean
  while the real key file's own ownership and permissions are still enforced. Reported in #1, thanks for the
  precise diagnosis and the minimal reproducer.

### Added
- **Boot update retry-until-online.** If the device boots offline, the flashless updater keeps retrying the
  update check instead of giving up until the next boot. It only retries a genuine network failure (never a
  bad manifest, signature or downgrade), sleeps between tries so it never busies the CPU, and runs in the
  background so boot is never delayed. Two new options on the Updates tab set the pace: **Boot retry every**
  (seconds between tries, default 30) and **Boot retry up to** (minutes, default 15, `0` turns it off).

## [v1.04] (2026-11-16)

### Added
- **The WebUI is organised into tabs.** Status, Settings, Keys, Passwords and Updates each live on their
  own tab instead of one long scroll, so the page is easier to read on a phone. The root-shell warning
  stays pinned above the tabs.

### Fixed
- **The Updates panel no longer gets stuck on "preparing updater".** A finished update run that left no
  terminal journal entry kept the progress toast spinning, the updater widget now detects a stalled run and
  clears it or offers to resume.
- **A check no longer reports "check failed" when the device is newer than the feed.** Being ahead of the
  published update is a benign state, the updater now shows "newer than the feed" instead of an error (more
  visible now that the open-the-WebUI check is on by default).

### Changed
- **Checking for updates when the WebUI opens is now on by default.** New installs enable
  `auto_on_webui_open`, so the module looks for a flashless update each time you open its WebUI, existing
  installs keep whatever they had. Turn it off in the config if you prefer manual checks.

## [v1.03] (2026-11-15)

### Added
- **Flashless incremental updates (VD Live Update).** Between releases the module can update itself by
  fetching only the files that changed, each verified against a signed manifest, without reflashing the
  full zip. The signature check uses a tiny vendored `ed25519-mini` verifier (TweetNaCl), blobs are
  decompressed with the device's toybox `gzip`, the one network tool, a static `curl`, is fetched on
  demand from a signed tools-feed rather than shipped. The flashable zip stays the install and fallback
  path, so the updater is always optional.

### Changed
- **The README set is paired across all 22 languages.** The Documentation section now links the wiki
  (translations point at their language-prefixed pages) instead of the in-repo markdown, with a top
  navigation bar and a bold language switcher, matching the layout of the other modules.

## [v1.02] (2026-11-13)

### Added
- The bundled components' license texts now ship inside the flashable module (`module/licenses/`), along
  with the module's `LICENSE`, `NOTICE` and `THIRD-PARTY-NOTICES.md`, so the GPL-3.0 `rsync` binary travels
  with its license as the GPL requires.

### Fixed
- **SFTP no longer crashes the session (the bundled `sftp-server` SIGSEGV'd at startup).** On Android,
  bionic's `getpwuid()` returns a `NULL` `pw_gecos`, and OpenSSH's `pwcopy()` guards `pw_passwd` but
  not `pw_gecos`, so `sftp-server` hit `xstrdup(NULL)` the moment a session opened. (`scp` over the
  legacy protocol was unaffected: its path never calls `pwcopy`.) The bundle build now patches
  `pwcopy()` to null-coalesce `pw_gecos`.
- **The public-key login toggle now takes effect.** With `PUBKEY_AUTH` off, no `authorized_keys` file is
  exported, so no key authenticates, before, the toggle did nothing.
- **Config values are validated before they reach the daemon.** `HOSTKEY_TYPE` and `RECEIVE_WINDOW` are
  checked (type against the allowed set, window numeric), so a value with a space can no longer split
  into extra daemon flags.
- The manager Action and the daemon log now print a real listen summary, and `add-key` keeps only the
  first line of a pasted key.

### Changed
- **Login privilege is a choice.** A session runs as the account you authenticate as: **root** by default,
  or a lower-privilege Android account (`shell`, `system`). The README set (22 languages), the docs, the
  WebUI and the release notes now say so, instead of claiming that every login is root.
- **WebUI: simpler, safer credential forms.** The PBKDF2 iteration count is no longer a user field. It
  is fixed at a safe 600000 (OWASP 2023 floor for PBKDF2-HMAC-SHA256), computed in the page as before;
  older hashes keep verifying because the server reads the iteration count stored in each hash. The
  password-account **User** is now a dropdown of the accounts Android resolves (`root`, `shell`, `system`,
  default `root`) instead of free text.

### Removed
- **`LOGIN_USER` setting.** It never reached the daemon (the session account follows the SSH login name
  the client presents, resolved via `getpwnam`), so it was a no-op knob. Removed from the config, the
  WebUI and the docs, the account is set by the password/key entry and the username on connection.

## [v1.01] (2026-11-13)

### Fixed
- **SFTP, sftp-based scp and rsync now work over the connection.** The server pointed its SFTP
  subsystem at `/usr/libexec/sftp-server` (which does not exist on Android), and the bundled tools were
  not on the session `PATH`, so `scp`/`sftp` failed. The build now compiles `SFTPSERVER_PATH` and the
  module's own `bin` dir into both `DEFAULT_PATH` **and `DEFAULT_ROOT_PATH`** (every login here is root,
  so the root path is the one that applies), and the launcher symlinks the ABI's
  `sftp-server`/`scp`/`rsync` there at start.

## [v1.00] (2026-11-13)

First public release.

### Added
- Initial module scaffold: a config-driven, single-daemon launcher, independent of any other module.
- Core library (`common/vddropbear.sh`): configuration load with safe built-in defaults, secret-store
  resolution (credential-encrypted `/data/misc_ce` by default, device-encrypted `/data/adb` only in the
  opt-in BFU mode), single-instance daemon lifecycle (start / stop / status / restart), and a Dropbear
  argument vector built entirely from the configuration.
- `service.sh`: boot entry that honours the BFU/AFU start policy and, in AFU mode, waits for the user's
  credential-encrypted storage to unlock without stalling boot.
- `action.sh`: manager "Action" (re)launch that never blocks on stdin and spawns the daemon in its own
  session so the manager returns.
- Installer (`customize.sh` + `META-INF`), `uninstall.sh`, and a fully documented default config.
- Public-repository scaffolding: family-format `README`, Apache-2.0 `LICENSE`, this changelog,
  `SECURITY.md`, `CONTRIBUTING.md`, and an SPDX header on every file.
- **Four-ABI support**: `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`, covering every device and
  emulator.
- Build pipeline: `scripts/build.sh` and `scripts/build-bundles.sh` cross-compile **dynamic** binaries
  (linked against bionic) for all ABIs, a CI workflow rebuilds, packages the module zip, names the
  artifact with the version, publishes a GitHub Release on a `v*` tag (with a per-file sha256 list),
  and tracks upstream. The auditable patch set is documented in `patches/`.
- **Composable listen/bind model**: loopback, all interfaces, IPv4/IPv6 family filters and specific
  addresses (each with an optional per-bind port) can be mixed freely, a safety net binds loopback
  rather than every interface if the user clears all options.
- **Bundled file-transfer tools**: `sftp-server`, `scp` and `rsync`, so SFTP, sshfs, GUI clients and
  backups work over the same connection.
- `THIRD-PARTY-NOTICES.md` documenting every bundled component's license and the GPL-3.0 compliance
  for rsync (mere aggregation: the Apache-2.0 module is unaffected).
- **Auditable patch set** against upstream Dropbear:
  - `0001`: neutral, configurable SSH identity (`DROPBEAR_IDENT`), so scanners cannot fingerprint the
    exact server or version.
  - `0002`: read `authorized_keys` from `DROPBEAR_AUTHKEYS`, decoupling keys from Android's account
    model and letting them live on CE or DE storage.
  - `0003`: password auth against a hash file (`DROPBEAR_PASSWD_FILE`) using **PBKDF2-HMAC-SHA256**
    (Dropbear's own libtomcrypt), replacing the system `crypt()`/shadow that bionic lacks, a public,
    documented format with no obfuscation.
- **WebUI** (`module/webroot/index.html` + `common/vddb-webui.sh` backend): live status and daemon
  **start / stop / restart**, the **BFU/AFU start toggle**, every setting, authorized-key management,
  and password accounts whose PBKDF2 hashes are computed in the page with WebCrypto, the clear-text
  password never leaves the browser. Data crosses the `ksu.exec` bridge base64-encoded.
- **AI-agents use case** documented: a standing SSH root endpoint lets an autonomous agent operate the
  device over the network, with none of ADB's tether or self-exposing debug flags.
- Project logos (`webroot/assets/logo-{icon,wordmark}.svg`).
- **Documentation**: a `docs/` set (User guide, Configuration, Architecture, File structure, AI agents,
  Building), a Code of Conduct and GitHub issue/PR templates, the README and docs are translated into
  **21 languages**, and the project wiki is kept in sync from `docs/` automatically.

### Security
- Password login is disabled at runtime by default, keys are the default. When enabled, only a salted,
  high-iteration PBKDF2 hash is stored, never the password.
- Secrets default to credential-encrypted storage, the device-encrypted fallback is opt-in (BFU) and
  documented as an exposure trade-off.

### Notes
- Runs on KernelSU, APatch and Magisk.
- Binaries are **dynamic** (linked against bionic), static-PIE binaries SIGSEGV on-device. Interactive
  PTYs need no patch (`openpty` is auto-detected), and the `-E` flag is dropped (the server is built
  `--disable-syslog`). Validated end-to-end on a real arm64 device: password login succeeds and a wrong
  password is rejected.

<!-- doc-footer -->

---

> _This documentation was generated with Claude (Anthropic) and is maintained by VD171. Corrections and improvements are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md)._
