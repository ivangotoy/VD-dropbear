/*
 * ======================================================================
 *  VD Dropbear  ::  standalone, configurable rooted SSH daemon
 *  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
 *
 *  Copyright (C) 2026  VD171
 *  SPDX-License-Identifier: Apache-2.0
 *
 *  Site           : https://vd171.ru
 *  Site           : https://vd.priv8.ru
 *  Site           : https://vd171.github.io/VD-Modules/
 *  Source         : https://github.com/VD171/VD-dropbear
 *  GitHub         : @VD171 https://github.com/VD171
 *  XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
 *  XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
 *  Telegram       : @VD_Priv8 https://t.me/VD_Priv8
 *  Channel        : @Priv8_VD https://t.me/Priv8_VD
 *  Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
 *  E-mail         : vd.priv8@pm.me
 * ======================================================================
 *
 *  English base strings (window.__I18N_EN). Every lang/<code>.json overrides a
 *  subset of these keys. i18n.js merges {EN, <code>} so a missing key falls back
 *  to English. ${var} marks an interpolation slot (I18N.t("key", {var:...})).
 */
window.__I18N_EN = {
  "brand_sub": "rooted SSH daemon",
  "theme_title": "Theme (system / dark / light)",
  "theme_auto": "System",
  "theme_dark": "Dark",
  "theme_light": "Light",

  "warn_root_head": "A login defaults to a ROOT shell.",
  "warn_root_body": "Anyone who can log in has full control of this device. Prefer keys over passwords, bind only to networks you trust, and never expose the port to the open internet without a reason.",

  "tab_status": "Status",
  "tab_settings": "Settings",
  "tab_keys": "Keys",
  "tab_pw": "Passwords",
  "tab_updates": "Updates",
  "tab_about": "About",

  "status_title": "Status",
  "status_checking": "checking…",
  "loading": "loading…",
  "nav_sections": "Sections",
  "pw_strength": "Password strength",
  "status_running": "Running",
  "status_stopped": "Stopped",
  "status_unavailable": "unavailable",
  "status_pid": "PID",
  "status_port": "Port",
  "status_mode": "Start mode",
  "status_mode_bfu": "before unlock",
  "status_mode_afu": "after unlock",
  "status_ce": "CE unlocked",
  "status_abi": "ABI",
  "status_store": "Secret store",
  "status_listen": "Listening on",
  "status_fp": "Host-key fingerprint",
  "status_fp_none": "(not generated yet)",
  "status_last_log": "Last log lines (while stopped)",
  "yes": "yes",
  "no": "no",

  "btn_start": "Start",
  "btn_restart": "Restart",
  "btn_stop": "Stop",
  "btn_refresh": "Refresh",
  "btn_save": "Save & restart",
  "btn_reload": "Reload",
  "btn_addkey": "Add key",
  "btn_setpw": "Set password",
  "btn_remove": "Remove",

  "set_interface": "Interface",
  "set_language": "Language",
  "set_theme": "Theme",
  "set_theme_help": "System follows the device, or pick dark or light.",
  "ui_scale": "Interface scale",
  "set_title": "Daemon settings",
  "set_sub_1": "Changes are saved to the config, press",
  "set_sub_2": "to apply.",

  "set_ENABLED": "Enabled",
  "set_ENABLED_help": "Off blocks every start, at boot too.",
  "set_START_IN_BFU": "Start before first unlock (BFU)",
  "set_START_IN_BFU_help": "Off: start only after you unlock (AFU), secrets stay on encrypted CE storage. On: also run before unlock, secrets move to DE storage, readable before unlock.",
  "set_LISTEN_LOOPBACK": "Listen on loopback",
  "set_LISTEN_LOOPBACK_help": "127.0.0.1 / ::1 only.",
  "set_LISTEN_ALL": "Listen on all interfaces",
  "set_LISTEN_ALL_help": "Exposes the device on every network it is on.",
  "set_LISTEN_IPV4": "IPv4",
  "set_LISTEN_IPV6": "IPv6",
  "set_HIDE_IDENT": "Hide version banner",
  "set_HIDE_IDENT_help": "Send a neutral SSH identity so scanners cannot fingerprint the version.",
  "set_PUBKEY_AUTH": "Public-key login",
  "set_PUBKEY_AUTH_help": "Keys log in as root only.",
  "set_PASSWORD_AUTH": "Password login",
  "set_PASSWORD_AUTH_help": "Logins default to root, keys are safer.",
  "set_PASS_ENV": "Pass environment to sessions",
  "set_PASS_ENV_help": "Session inherits the daemon's platform environment (BOOTCLASSPATH, etc.). Needed for root-ops tools run over SSH that shell out to the Android framework (am, content, pm), off is leaner but breaks them silently.",
  "set_ALLOW_LOCAL_FORWARD": "Allow local port forwarding",
  "set_ALLOW_REMOTE_FORWARD": "Allow remote port forwarding",
  "set_GATEWAY_PORTS": "Gateway ports",
  "set_GATEWAY_PORTS_help": "Let forwarded remote ports bind to all interfaces.",

  "set_PORT": "Port",
  "set_LISTEN_ADDRESSES": "Extra binds",
  "set_LISTEN_ADDRESSES_help": "Comma-separated: addr or addr:port (IPv4 or IPv6).",
  "set_IDENT_STRING": "Custom identity",
  "set_IDENT_STRING_help": "Blank = neutral built-in default.",
  "set_MAX_AUTH_TRIES": "Max auth tries",
  "set_LOGIN_SHELL": "Login shell",
  "set_LOGIN_SHELL_help": "Absolute path. Blank = account default (root: /system/bin/sh).",
  "set_HOME_DIR": "HOME",
  "set_HOME_DIR_help": "Session HOME + start dir (absolute). Blank = root's home (/).",
  "set_EXTRA_ENV": "Extra environment",
  "set_EXTRA_ENV_help": "K=V;K2=V2 (needs Pass environment on). DROPBEAR_* names are reserved for the module and skipped.",
  "set_IDLE_TIMEOUT": "Idle timeout (s)",
  "set_KEEPALIVE": "Keepalive (s)",
  "set_RECEIVE_WINDOW": "Receive window",
  "set_RECEIVE_WINDOW_help": "Blank = Dropbear default.",
  "set_HOSTKEY_TYPE": "Host-key type",

  "keys_title": "Authorized keys",
  "keys_add": "Add a public key",
  "keys_ph": "ssh-ed25519 AAAA… comment",
  "keys_empty": "No keys yet.",
  "keys_paste": "Paste a public key",
  "toast_key_added": "Key added",
  "toast_key_removed": "Key removed",

  "pw_title": "Password accounts",
  "pw_sub": "A password login is a login for the account you pick (root by default). Hashes use PBKDF2-HMAC-SHA256, computed in this page, the password itself never leaves it.",
  "pw_empty": "No password accounts.",
  "pw_user": "User",
  "pw_pass": "Password",
  "pw_confirm": "Confirm",
  "pw_hint_min": "Use at least 12 characters.",
  "pw_hint_match": "Passwords do not match.",
  "pw_hint_max": "Too long: the server takes at most 100 bytes. A plain letter or digit is 1 byte, other letters are 2 to 4.",
  "pw_hint_root": " · remember: this login defaults to root.",
  "pw_s0": "very weak",
  "pw_s1": "weak",
  "pw_s2": "fair",
  "pw_s3": "good",
  "pw_s4": "strong",
  "pw_s5": "excellent",
  "pw_invalid_user": "Invalid user",
  "pw_check": "Check the password",
  "pw_nocrypto": "WebCrypto unavailable here",
  "toast_pw_set": "Password set for ${user}",
  "toast_account_removed": "Account removed",

  "updates_title": "Updates",
  "updates_sub": "Flashless incremental updates: fetch only what changed, verified and applied without reflashing the whole zip.",

  "about_seealso": "See also",
  "about_sub": "Other modules in VD171's Android ecosystem.",
  "about_callout": "This WebUI runs on your device. Only its update features reach the internet.",
  "about_project": "Project",
  "about_developer": "Developer",
  "about_source": "Source",
  "about_license": "License",
  "about_contacts": "Contacts",
  "about_sib_copg": "Global device fingerprint spoofing, whole-device with per-app scope and a WebUI.",
  "about_sib_vdbackup": "Full app and data backup and restore as root, driven entirely from a WebUI.",
  "about_sib_vdgoogle": "Your Google services (RCS, Wallet, Play Integrity attestations), read on your device via root.",
  "about_sib_vdinstaller": "A frictionless root sideload installer for single, batch and split APKs, with a Play Protect verifier toggle and install-source spoofing.",
  "about_sib_vdinfos": "A device method debugger that reads each item through every method that can read it and compares them side by side.",
  "about_sib_vdliveupdate": "A flashless, incremental self-update engine embedded into KernelSU, APatch and Magisk modules.",
  "about_sib_vdmodules": "The home and catalog of VD171's Android ecosystem.",

  "footer_source": "source",

  "toast_starting": "Starting…",
  "toast_stopping": "Stopping…",
  "toast_restarting": "Restarting…",
  "toast_saving": "Saved, restarting…",
  "err_webui": "This page must be opened from the root manager's WebUI.",
  "err_timeout": "The root manager did not answer in time. Try again.",
  "err_disabled": "The daemon is disabled. Turn on Enabled in Settings, then save.",
  "err_start": "The daemon did not start. See /data/adb/vddropbear/state/daemon.log",
  "err_port": "The port must be between 1 and 65535.",
  "err_shell": "The login shell must be the path of an executable file. Leave it blank for the account default.",
  "err_number": "${name} must be a whole number: digits only, at most 9 of them. Blank = default.",
  "err_tries": "${name} must be a whole number from 1 to 999999999. Blank = default.",
  "err_restored": "The daemon could not start with the new port or addresses, so it is listening on the previous ones again. Review the settings.",
  "status_missing": "Not listening on",
  "err_partial": "The daemon is running, but it could not listen on ${addrs}: that address is not on the device right now. Restart the daemon once it is.",
  "err_busy": "Another start or stop is still running. Try again in a moment.",
  "err_lockout": "This would leave no way to log in. Tap again to confirm.",
  "keys_invalid": "That is not a complete public key. Paste the whole line.",
  "err_list": "The list had changed and was reloaded. Try again.",
  "err_move": "The keys and passwords could not be moved. Unlock the device and try again.",
  "err_config": "The settings could not be read. Try Reload."
};
