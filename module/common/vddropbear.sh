#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Core library: config, secret-store resolution, daemon lifecycle, argv builder.
#
#  Copyright (C) 2026  VD171
#  SPDX-License-Identifier: Apache-2.0
#
#  Licensed under the Apache License, Version 2.0; you may obtain a copy at
#  http://www.apache.org/licenses/LICENSE-2.0
#
#  Site           : https://vd171.ru
#  Site           : https://vd.priv8.ru
#  Site           : https://vd171.github.io/VD-Modules/
#  Source         : https://github.com/VD171/VD-dropbear
#  GitHub         : @VD171 https://github.com/VD171
#  XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
#  XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
#  Telegram       : @VD_Priv8 https://t.me/VD_Priv8
#  Channel        : @Priv8_VD https://t.me/Priv8_VD
#  Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
#  E-mail         : vd.priv8@pm.me
# ======================================================================
# Sourced by service.sh / action.sh / the WebUI backend.
# POSIX sh (Android mksh). No external deps beyond the shipped binaries + toybox.
#
# Responsibilities:
#   - locate the module, the persistent config and the secret store (DE vs CE, per BFU/AFU mode)
#   - load configuration (shipped defaults, then the user's persistent overrides)
#   - manage exactly ONE daemon instance (start / stop / status / restart)
#   - turn the configuration into a dropbear argument vector
#
# Security model (see README):
#   - settings are not secret and live on DE storage (readable at boot).
#   - secrets (host keys, authorized_keys, password hashes) live on CE storage
#     (/data/misc_ce, unlocked only after the user unlocks the device) UNLESS the user
#     opts into START_IN_BFU, in which case they live on DE storage and are readable
#     before first unlock, a deliberate, documented exposure trade-off.

# Root managers run module scripts with umask 0, which would leave everything writable by all.
umask 022

# The sh of Android has no printf of its own: it starts a program, whose arguments (a hash, a key line, an EXTRA_ENV
# value) adb shell can read in the process list. So there its own print writes what a format of plain text, %s, \n, \r
# and \t asks for; any other format, which only numbers and key types use, still goes to the program.
case "${KSH_VERSION:-}" in *MIRBSD*)
printf() {
    case "$1" in *%[!s]*|*%|*\\[!nrt]*|*\\) command printf "$@"; return ;; esac
    local _pf="$1" _pr; shift
    while :; do
        _pr="$_pf"
        while :; do
            case "$_pr" in *%s*) ;; *) break ;; esac
            print -n -- "${_pr%%%s*}" && print -nr -- "${1-}" || return 1
            _pr="${_pr#*%s}"; [ "$#" = 0 ] || shift
        done
        print -n -- "$_pr" || return 1
        [ "$#" -gt 0 ] && [ "$_pr" != "$_pf" ] || return 0
    done
} ;;
esac

VDDB_NAME="vddropbear"
VDDB_PROC="vddropbear"          # process name (comm) of the daemon (status/stop match this exactly)

# --- locations -------------------------------------------------------------
# MODDIR is passed by the caller when known, fall back to the standard module path.
[ -n "$MODDIR" ] || MODDIR="/data/adb/modules/$VDDB_NAME"
# Pick the binary dir for this device/emulator ABI. ro.product.cpu.abi already
# reports one of arm64-v8a / armeabi-v7a / x86_64 / x86, which are exactly our dir
# names, fall back to armeabi-v7a if that ABI was not shipped.
VDDB_ABI="$(getprop ro.product.cpu.abi 2>/dev/null)"
[ -d "$MODDIR/bin/$VDDB_ABI" ] || VDDB_ABI="armeabi-v7a"
VDDB_BIN_DIR="$MODDIR/bin/$VDDB_ABI"
# The server binary is shipped under the name "vddropbear" so its process name
# (comm) is exactly that: mksh has no `exec -a`, so this is how pgrep -x matches it.
VDDB_DROPBEAR="$VDDB_BIN_DIR/vddropbear"
VDDB_KEYGEN="$VDDB_BIN_DIR/dropbearkey"
# setsid puts the daemon in its own session so the KSU manager's Action does not
# block on the action's process group. Prefer a toybox in the bin dir (none is shipped), else the system one.
if [ -x "$VDDB_BIN_DIR/toybox" ]; then VDDB_TOYBOX="$VDDB_BIN_DIR/toybox"; else VDDB_TOYBOX="/system/bin/toybox"; fi

# VDDB_ROOT: path prefix for tests only; empty (unset) on a device.
# Persistent DE store: settings + runtime state + (only in BFU mode) secrets.
# Lives outside the module dir so it survives module updates/removal.
VDDB_DATA="${VDDB_ROOT:-}/data/adb/$VDDB_NAME"
VDDB_CONFIG="$VDDB_DATA/config"
VDDB_GOOD="$VDDB_DATA/config.good"         # the last config the daemon really started with
VDDB_STATE="$VDDB_DATA/state"
VDDB_LOG="$VDDB_STATE/daemon.log"
VDDB_LOG_MAX=1048576                        # past this size only the newest quarter is kept
VDDB_BOOT_RETRY="$VDDB_STATE/boot-retry"   # marks the background retry of a failed start at boot
VDDB_PIDFILE="$VDDB_STATE/vddropbear.pid"  # written by the listener itself, removed when it exits
VDDB_DE_SECRET="$VDDB_DATA/secret"          # used only when START_IN_BFU=1

# Credential-encrypted store: the secure default home for secrets (AFU only).
VDDB_CE_SECRET="${VDDB_ROOT:-}/data/misc_ce/0/$VDDB_NAME/secret"

# --- small helpers ---------------------------------------------------------
vddb_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" 2>/dev/null >> "$VDDB_LOG"; }

# True once user 0's credential-encrypted storage is available (i.e. after unlock).
# Android sets the property last, and never when one folder of the user cannot be prepared. vold makes its own
# folder there at every unlock, before those that can fail (Android 9 and later), and without the key a listing
# shows encoded names only. So it is looked for in the listing, by a pattern: old f2fs kernels remember "not
# there" for a name that was asked for before the unlock. With set -f on the answer is no.
vddb_ce_ready() {
    _prop="$(getprop sys.user.0.ce_available 2>/dev/null)" || return 1
    [ "$_prop" = "true" ] || [ -d "${VDDB_ROOT:-}"/data/misc_ce/0/vol[d] ]
}

# True when a login shell path is no executable file: every session would end at once. Not judged while
# the storage is locked: the file may be there after the unlock (Termux). A relative path is never used.
vddb_shell_unusable() {
    case "$1" in /*) ;; *) return 1 ;; esac
    vddb_ce_ready && ! { [ -f "$1" ] && [ -x "$1" ]; }
}

# --- configuration ---------------------------------------------------------
# Defaults are defined here so a missing/partial config file can never leave a
# value unset. The shipped common/config.default documents every key for users;
# this block is the authoritative fallback.
vddb_defaults() {
    ENABLED=1
    START_IN_BFU=0
    PORT=2222
    # Listening is composable: any combination of the toggles below is allowed,
    # and they are merged into one set of binds. LISTEN_IPV4/IPV6 filter the family
    # of the loopback/all binds, specific addresses carry their own family and may
    # carry their own ":port". If nothing is selected we fall back to loopback.
    LISTEN_LOOPBACK=1           # localhost only (127.0.0.1 / ::1)
    LISTEN_ALL=0               # every interface (0.0.0.0 / ::), exposes the device
    LISTEN_IPV4=1
    LISTEN_IPV6=1
    LISTEN_ADDRESSES=""        # extra specific binds: "addr" (uses PORT) or "addr:port", comma-separated
    HIDE_IDENT=1
    IDENT_STRING=""             # empty => neutral built-in (set by the patched binary)
    PASSWORD_AUTH=0             # a login defaults to ROOT: keys are strongly preferred
    PUBKEY_AUTH=1
    MAX_AUTH_TRIES=3
    LOGIN_SHELL=""
    HOME_DIR=/data/adb
    EXTRA_ENV=""
    PASS_ENV=1                  # pass the daemon's environment on to login sessions (dropbear -e)
    IDLE_TIMEOUT=0
    KEEPALIVE=0
    ALLOW_LOCAL_FORWARD=0
    ALLOW_REMOTE_FORWARD=0
    GATEWAY_PORTS=0
    RECEIVE_WINDOW=""
    HOSTKEY_TYPE="ed25519"
}

# digits only, at most 9 (every shell's test compares that without overflow)
vddb_uint() { case "$1" in ''|*[!0-9]*|??????????*) return 1 ;; esac; return 0; }

# Read a config file into this shell. A CR before a line end (a file saved on Windows) would become part
# of the value, so it is dropped here, in memory: the file stays as it is. A syntax error in evaluated
# text ends the shell, so a hand-edited config is checked first (VDDB_CONFIG_BAD=1: nothing was read).
vddb_read_config() { # file
    VDDB_CONFIG_BAD=1
    _cfg="$(sed "s/$(printf '\r')\$//" "$1" 2>/dev/null)" && printf '%s\n' "$_cfg" | sh -n 2>/dev/null || return 0
    VDDB_CONFIG_BAD=0
    eval "$_cfg"
}

vddb_load_config() {
    vddb_defaults
    VDDB_CONFIG_BAD=0
    [ ! -f "$VDDB_CONFIG" ] || vddb_read_config "$VDDB_CONFIG"
    # Normalise the values that flow unquoted into the daemon argv. The numbers are checked by
    # their characters before any `[ -gt ]` sees them: mksh (Android's sh) evaluates a test operand
    # as arithmetic, so a value like 'a[$(cmd)]' ran cmd, and ' 22', '+22' or '1+1' passed and
    # reached the argv. A value that is not a number (or a port outside 1-65535) takes the default, and
    # so does a MAX_AUTH_TRIES that is empty or 0: that would mean the server's laxer built-in of 10.
    # VDDB_CFG_BAD keeps "KEY=default" for each value replaced here; a start logs them (_vddb_try),
    # a status read does not
    VDDB_CFG_BAD=""
    { vddb_uint "$PORT" && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; } || { PORT=2222; vddb_cfg_bad PORT 2222; }
    { vddb_uint "$MAX_AUTH_TRIES" && [ "$MAX_AUTH_TRIES" -gt 0 ]; } || { MAX_AUTH_TRIES=3; vddb_cfg_bad MAX_AUTH_TRIES 3; }
    vddb_uint "$IDLE_TIMEOUT" || { IDLE_TIMEOUT=0; vddb_cfg_bad IDLE_TIMEOUT 0; }
    vddb_uint "$KEEPALIVE" || { KEEPALIVE=0; vddb_cfg_bad KEEPALIVE 0; }
    case "$HOSTKEY_TYPE" in ed25519|ecdsa) ;; *) HOSTKEY_TYPE=ed25519; vddb_cfg_bad HOSTKEY_TYPE ed25519 ;; esac
    case "$RECEIVE_WINDOW" in *[!0-9]*) RECEIVE_WINDOW=; vddb_cfg_bad RECEIVE_WINDOW ;; esac
    # an entry without an address would open every interface: it is left out
    _la="$(vddb_addresses)" || { LISTEN_ADDRESSES="$_la"; vddb_cfg_bad LISTEN_ADDRESSES; }
    # the server sends IDENT_STRING only when it passes patch 0001's rule, else its neutral SSH-2.0-ssh;
    # the value is kept as written (the WebUI shows it), only the fallback is logged
    [ "$HIDE_IDENT" != 1 ] || [ -z "$IDENT_STRING" ] || vddb_ident_ok "$IDENT_STRING" || vddb_cfg_bad IDENT_STRING SSH-2.0-ssh
}
# patch 0001's rule for DROPBEAR_IDENT: "SSH-2.0-" and more, under 64 bytes, no space, no '-' after the prefix
vddb_ident_ok() {
    case "$1" in SSH-2.0-?*) ;; *) return 1 ;; esac
    case "${1#SSH-2.0-}" in *[-\ ]*) return 1 ;; esac
    [ "$(printf '%s' "$1" | wc -c)" -lt 64 ]
}
# The entries of LISTEN_ADDRESSES that name an address, comma-separated. Returns 1 when one does not (":2200", "[]",
# "[]:2200", or what a blank before the colon leaves): Dropbear takes an empty address as all interfaces.
vddb_addresses() (
    set -f; _l="" _r=0
    for _b in $(echo "$LISTEN_ADDRESSES" | tr ',' ' '); do
        case "$_b" in \[\]*|:|:[!:]*) _r=1 ;; *) _l="${_l:+$_l,}$_b" ;; esac
    done
    echo "$_l"; return "$_r"
)
vddb_cfg_bad() { VDDB_CFG_BAD="$VDDB_CFG_BAD $1=${2:-}"; }
# one daemon.log line per config value vddb_load_config replaced: the key and the value used, never the
# hand-edited value (a sourced value can span lines)
vddb_log_cfg_bad() {
    for _cb in $VDDB_CFG_BAD; do
        _cv="${_cb#*=}"
        case "$_cb" in LISTEN_ADDRESSES=*) vddb_log "config: LISTEN_ADDRESSES has an entry without an address, skipped"; continue ;; esac
        vddb_log "config: ${_cb%%=*} is not valid, using ${_cv:-the server default}"
    done
}

# Resolve the active secret directory for the CURRENT boot stage + mode.
# BFU mode  -> DE store (readable before unlock, exposed: documented trade-off).
# AFU mode  -> CE store (unlocked only after the user authenticates).
vddb_secret_dir() {
    if [ "$START_IN_BFU" = "1" ]; then
        echo "$VDDB_DE_SECRET"
    else
        echo "$VDDB_CE_SECRET"
    fi
}

# --- host key --------------------------------------------------------------
vddb_hostkey_path() { echo "$(vddb_secret_dir)/hostkey_${HOSTKEY_TYPE}"; }

vddb_ensure_hostkey() {
    _d="$(vddb_secret_dir)"; _k="$(vddb_hostkey_path)"
    mkdir -p "$_d" 2>/dev/null; chmod 700 "$_d" 2>/dev/null
    if [ ! -s "$_k" ]; then
        vddb_log "generating $HOSTKEY_TYPE host key at $_k"
        rm -f "$_k" 2>/dev/null   # an empty leftover would make dropbearkey refuse
        # keep dropbearkey's own words when it fails: they name why (the FATAL line below does not)
        _o="$("$VDDB_KEYGEN" -t "$HOSTKEY_TYPE" -f "$_k" 2>&1)" \
            || vddb_log "dropbearkey failed: $(printf '%s' "$_o" | tr '\r\n' '  ' | cut -c1-300)"
        chmod 600 "$_k" 2>/dev/null
    fi
    [ -s "$_k" ]
}

# --- authorized_keys shim --------------------------------------------------
# Dropbear's checkpubkeyperms() walks the authorized_keys path, the file itself (stat
# follows the link below to the real file) and every PARENT directory, and rejects any
# that is group/other-writable or not owned by root/the user.
# Android's /data tree is system-owned and group-writable (0771), so a keys file
# under /data (CE or DE) is rejected and pubkey auth fails. Expose it through a
# root-owned 0700 shim on tmpfs (/dev): the parent walk then sees a clean
# /dev/vddropbear -> /dev -> / chain, all root-owned and non-writable by others.
# The real key file is reachable only through that root-only 0700 shim dir, so no
# non-root process can substitute it (the shim makes the parent walk pass; the real
# file must itself be root-owned and not group/other-writable). /dev is a tmpfs that a
# reboot empties; vddb_authkeys_link (from vddb_export_env) makes the shim again at every start.
# Falls back to the real path if the shim can't be made.
# Dropbear 2026.95 refuses an authorized_keys file that is group/other-writable or not owned by
# root/the user (key login stops): put the real file back to 0600 root before each start. A missing
# file is not created; a failed chown (not root) does not stop the start.
vddb_secure_authkeys() {
    [ "$PUBKEY_AUTH" = "1" ] || return 0
    _ak="$(vddb_secret_dir)/authorized_keys"
    [ -f "$_ak" ] || return 0
    chown 0:0 "$_ak" 2>/dev/null
    chmod 600 "$_ak" 2>/dev/null
    return 0
}
vddb_authkeys_link() {
    _real="$1"; _shim="${VDDB_ROOT:-}/dev/vddropbear"
    if mkdir -p "$_shim" 2>/dev/null && chmod 700 "$_shim" 2>/dev/null; then
        chown 0:0 "$_shim" 2>/dev/null
        ln -sfn "$_real" "$_shim/authorized_keys" 2>/dev/null && { echo "$_shim/authorized_keys"; return 0; }
    fi
    echo "$_real"
}

# --- no password login for system --------------------------------------------
# The account system (uid 1000) owns /data and /data/misc_ce/0: its session could rename the folder of the settings or
# of the secrets and put its own there, which root then uses. Its names at the start of a passwd line: bionic
# (grp_pwd.cpp, app_id_from_name) also reads u0_system as 1000, with any number of zeros; u10_system is another uid.
VDDB_SYSTEM_PW='^(system|u0+_system):'
# Take its lines out of the store in use; without one nothing is written. 1 = they could not be taken out. The copy takes
# the name only when it is whole: a full disk cuts it short, and not every sed says so.
vddb_drop_system_pw() {
    _f="$(vddb_secret_dir)/passwd"; _t="$_f.tmp.$$"
    [ -f "$_f" ] || return 0
    grep -qE "$VDDB_SYSTEM_PW" "$_f" 2>/dev/null
    [ "$?" != 1 ] || return 0
    if ( umask 077; sed -E "/$VDDB_SYSTEM_PW/d" "$_f" > "$_t" ) 2>/dev/null \
        && sed -E "/$VDDB_SYSTEM_PW/d" "$_f" 2>/dev/null | cmp -s - "$_t" \
        && mv -f "$_t" "$_f" 2>/dev/null; then
        vddb_log "removed the password of the account system from $_f: it has no password login any more"
        return 0
    fi
    rm -f "$_t" 2>/dev/null
    vddb_log "could not remove the password of the account system from $_f: starting with password login off"
    return 1
}

# --- argument vector -------------------------------------------------------
# Emits the dropbear argv (one token per line) from the loaded config.
# The patched binary honours DROPBEAR_AUTHKEYS / DROPBEAR_PASSWD_FILE / DROPBEAR_IDENT
# via the environment (exported by vddb_export_env), so paths stay config-driven.
# In a subshell, like every function that splits LISTEN_ADDRESSES: an entry can hold [ ], * or ?, and the
# set -f that keeps it from becoming a file name ends with the function.
vddb_build_args() (
    set -f
    _sdir="$(vddb_secret_dir)"
    # host key
    printf '%s\n' -r "$(vddb_hostkey_path)"
    # composable listen binds: any mix of all / loopback / specific, filtered by family
    _bound=0
    if [ "$LISTEN_ALL" = "1" ]; then
        [ "$LISTEN_IPV4" = "1" ] && { printf '%s\n' -p "0.0.0.0:$PORT"; _bound=1; }
        [ "$LISTEN_IPV6" = "1" ] && { printf '%s\n' -p "[::]:$PORT";    _bound=1; }
    elif [ "$LISTEN_LOOPBACK" = "1" ]; then
        [ "$LISTEN_IPV4" = "1" ] && { printf '%s\n' -p "127.0.0.1:$PORT"; _bound=1; }
        [ "$LISTEN_IPV6" = "1" ] && { printf '%s\n' -p "[::1]:$PORT";     _bound=1; }
    fi
    for _b in $(echo "$LISTEN_ADDRESSES" | tr ',' ' '); do
        [ -n "$_b" ] || continue
        case "$_b" in
            *]:[0-9]*)  : ;;                  # [ipv6]:port already complete
            \[*\])      _b="$_b:$PORT" ;;      # [ipv6] without a port
            *:*:*)      _b="[$_b]:$PORT" ;;    # bare ipv6 -> bracket it and add the port
            *:[0-9]*)   : ;;                  # ipv4:port already complete
            *)          _b="$_b:$PORT" ;;      # ipv4 without a port
        esac
        printf '%s\n' -p "$_b"; _bound=1
    done
    # Safety net: if the user cleared every option, bind loopback rather than
    # letting dropbear fall back to listening on every interface.
    [ "$_bound" = "1" ] || printf '%s\n' -p "127.0.0.1:$PORT"
    # Foreground + log to stderr (vddb_spawn sends it to daemon.log). The pid file MUST go to the state
    # dir, never /dev/null: dropbear unlinks its pid file on exit, so `-P /dev/null` deleted
    # the /dev/null char device each restart -> every app died at launch until reboot.
    printf '%s\n' -F -P "$VDDB_PIDFILE"
    # pass the server process environment on to login sessions (dropbear -e). A rooted ops
    # daemon is started by the module service with the platform environment set (on Android:
    # BOOTCLASSPATH, ANDROID_ROOT/DATA, etc.), tools launched over SSH that fork app_process
    # (am, content, pm instrument) need it, and a bare login env silently breaks them.
    [ "$PASS_ENV" = "1" ] && printf '%s\n' -e
    # auth policy
    [ "$PASSWORD_AUTH" = "1" ] || printf '%s\n' -s          # -s disables password auth
    [ "$MAX_AUTH_TRIES" -gt 0 ] 2>/dev/null && printf '%s\n' -T "$MAX_AUTH_TRIES"
    # forwarding (vectors): off by default
    [ "$ALLOW_LOCAL_FORWARD" = "1" ]  || printf '%s\n' -j
    [ "$ALLOW_REMOTE_FORWARD" = "1" ] || printf '%s\n' -k
    [ "$GATEWAY_PORTS" = "1" ] && printf '%s\n' -a
    # session timers
    [ "$IDLE_TIMEOUT" -gt 0 ] 2>/dev/null && printf '%s\n' -I "$IDLE_TIMEOUT"
    [ "$KEEPALIVE" -gt 0 ] 2>/dev/null && printf '%s\n' -K "$KEEPALIVE"
    [ -n "$RECEIVE_WINDOW" ] && printf '%s\n' -W "$RECEIVE_WINDOW"
)

# EXTRA_ENV pairs a start exported, one NAME=VALUE per line: a pair later dropped from EXTRA_ENV
# must not outlive a restart run from an SSH session (that session passes the old daemon's
# environment on, -e). A recorded name the config no longer sets is unset while it still has the
# recorded value; another value (the platform's own, at boot or from the manager) is kept. Dropped
# pairs stay recorded while a vddropbear process lives (sessions of an older daemon outlive
# restarts) and are forgotten once none does (boot, a start after Stop); so does an older value of
# a name the config still sets, as such a session still carries it. Sets VDDB_ENV_KEEP to them.
# A DROPBEAR_* pair is never exported (vddb_export_env skips it), so a recorded one, written by an
# older build, counts as dropped even while the config still holds it.
VDDB_ENV_RECORD="$VDDB_STATE/extra_env"
vddb_unset_dropped_env() {
    VDDB_ENV_KEEP="" _names=";"
    # a newline also ends a name here: a record an older start wrote holds a multi-line value
    # as several lines, and such a line is no pair of its own to unset
    _IFS="$IFS"; IFS=';
'; set -f
    for _kv in $EXTRA_ENV; do case "$_kv" in DROPBEAR_*) ;; *) _names="$_names${_kv%%=*};" ;; esac; done
    set +f; IFS="$_IFS"
    [ -f "$VDDB_ENV_RECORD" ] || return 0
    while IFS= read -r _l; do
        case "$_l" in *=*) ;; *) continue ;; esac
        _n="${_l%%=*}"
        case "$_n" in ''|[0-9]*|*[!A-Za-z0-9_]*) continue ;; esac
        case "$_n" in DROPBEAR_*) ;; *) case ";$EXTRA_ENV;" in *";$_l;"*) continue ;; esac ;; esac
        case "$_names" in *";$_n;"*) ;; *)
            eval "_set=\${$_n+1} _cur=\${$_n-}"
            [ "$_set" = 1 ] && [ "$_cur" = "${_l#*=}" ] && unset "$_n" ;;
        esac
        VDDB_ENV_KEEP="$VDDB_ENV_KEEP$_l
"
    done < "$VDDB_ENV_RECORD"
    [ -n "$(pgrep -x "$VDDB_PROC" 2>/dev/null)" ] || VDDB_ENV_KEEP=""
}

# Environment the daemon inherits (and passes to login sessions). Only ever called in the
# child that becomes the daemon: EXTRA_ENV may name anything, the settings included, and
# must not reach the shell that builds the arguments and reports the status.
vddb_export_env() {
    _sdir="$(vddb_secret_dir)"
    vddb_unset_dropped_env
    # the server sets these for one session only: those of the session that starts it must not reach later logins (-e)
    unset TERM DISPLAY SSH_TTY SSH_CONNECTION SSH_CLIENT SSH_ORIGINAL_COMMAND SSH_PUBKEYINFO SSH_AUTH_SOCK
    export HOME="${HOME_DIR:-$MODDIR}"
    # Session HOME + starting dir come from DROPBEAR_HOME (dropbear patch 0004): an
    # absolute HOME_DIR overrides root's passwd home (/); blank keeps /. Absolute only.
    case "$HOME_DIR" in /*) export DROPBEAR_HOME="$HOME_DIR" ;; *) unset DROPBEAR_HOME ;; esac
    # the bundled tools (scp/rsync/sftp-server) live under the module's stable bin dir
    case ":$PATH:" in
        *":$VDDB_DATA/bin:"*) ;;
        *) export PATH="$VDDB_DATA/bin:${PATH:-/system/bin:/system/xbin}" ;;
    esac
    # Public-key auth: point dropbear at the keys file only when the toggle is on.
    # With it off, the keys path below names a file that does not exist, so no key authenticates.
    if [ "$PUBKEY_AUTH" = "1" ]; then
        export DROPBEAR_AUTHKEYS="$(vddb_authkeys_link "$_sdir/authorized_keys")"
    else
        # Off = off: point at a keys file that does not exist, so dropbear's built-in
        # ~/.ssh/authorized_keys fallback cannot authenticate either (true disable).
        export DROPBEAR_AUTHKEYS="$_sdir/.pubkey-disabled"
    fi
    export DROPBEAR_PASSWD_FILE="$_sdir/passwd"         # honoured by the VD patch
    # unset when off: a restart from an SSH session inherits the old value (-e)
    if [ "$HIDE_IDENT" = "1" ]; then export DROPBEAR_IDENT="${IDENT_STRING:-SSH-2.0-}"; else unset DROPBEAR_IDENT; fi
    # Login shell: DROPBEAR_SHELL (dropbear patch 0004) overrides the account shell
    # for the SHELL env and the exec'd shell. Absolute path only; blank keeps default.
    case "$LOGIN_SHELL" in /*) export DROPBEAR_SHELL="$LOGIN_SHELL" ;; *) unset DROPBEAR_SHELL ;; esac
    if vddb_shell_unusable "$LOGIN_SHELL"; then
        unset DROPBEAR_SHELL
        vddb_log "config: LOGIN_SHELL is not an executable file, using the account's own shell"
    fi
    # extra "K=V;K2=V2" pairs. A pair export refuses (a name that is no variable name, or a
    # read-only one) is skipped and logged by its name: the failed export ended the launcher
    # (a special builtin error), or in mksh left IFS=';' and the later pairs unexported.
    # A DROPBEAR_* pair is skipped and logged too: that prefix is reserved for the module (the
    # patched daemon reads its settings from such names), so a pair never replaces them.
    # The pairs are exported last: an EXTRA_ENV PATH must not apply to the commands before
    # (date for the log, mv and rm for the record). No pair holds a ';', so _ok keeps them.
    _rec="$VDDB_ENV_KEEP" _ok=""
    if [ -n "$EXTRA_ENV" ]; then
        _IFS="$IFS"; IFS=';'; set -f   # split on ';' only, no glob expansion
        for _kv in $EXTRA_ENV; do
            [ -n "$_kv" ] || continue
            case "$_kv" in DROPBEAR_*)
                vddb_log "EXTRA_ENV: skipped '${_kv%%=*}', DROPBEAR_* names are reserved for the module"
                continue ;;
            esac
            if ( export "$_kv" ) 2>/dev/null; then
                _ok="$_ok$_kv;"
                # a multi-line value is not recorded: its lines would read back as other pairs
                case "$_kv" in *"
"*) ;; *=*) _rec="$_rec$_kv
" ;; esac
            else vddb_log "EXTRA_ENV: skipped '${_kv%%=*}', not a name the shell can export"; fi
        done
        set +f; IFS="$_IFS"
    fi
    # the server sets these for every session itself, after the environment it was started with
    _own=""
    for _n in PATH HOME SHELL USER LOGNAME; do case ";$_ok" in *";$_n="*) _own="$_own $_n" ;; esac; done
    [ -z "$_own" ] || vddb_log "EXTRA_ENV: the server sets these itself, they do not reach a session:$_own"
    if [ -n "$_rec" ]; then
        { printf '%s' "$_rec" > "$VDDB_ENV_RECORD.tmp" && mv -f "$VDDB_ENV_RECORD.tmp" "$VDDB_ENV_RECORD"; } 2>/dev/null
    else
        rm -f "$VDDB_ENV_RECORD" 2>/dev/null
    fi
    if [ -n "$_ok" ]; then
        _IFS="$IFS"; IFS=';'; set -f
        for _kv in $_ok; do export "$_kv"; done
        set +f; IFS="$_IFS"
    fi
}

# --- daemon lifecycle (single instance) ------------------------------------
# Every open SSH session is a fork of the listener with the same process name, and it
# outlives the listener. "Running" therefore means the LISTENER is up, never merely
# that some process carries the name.
_vddb_comm() { cat "/proc/$1/comm" 2>/dev/null; }
_vddb_ppid() { sed -n 's/^PPid:[[:space:]]*//p' "/proc/$1/status" 2>/dev/null; }

# The local addresses of the listening TCP sockets (state 0A) a process owns, one per line, as
# /proc/net/tcp writes them. Without awk: Android 7 and 8 have none.
_vddb_held() {
    _inos=" $(ls -l "/proc/$1/fd" 2>/dev/null | sed -n 's/.*socket:\[\([0-9]*\)\].*/\1/p' | tr '\n' ' ')"
    sed -n 's/^ *[0-9]*: \([0-9A-F:]*\) [0-9A-F:]* 0A [^ ]* [^ ]* [^ ]* *[0-9]* *[0-9]* \([0-9]*\) .*/\1 \2/p' \
        /proc/net/tcp /proc/net/tcp6 2>/dev/null | while read -r _hl _hi; do
        case "$_inos" in *" $_hi "*) echo "$_hl" ;; esac
    done
}
# An address and port in that form: each 32 bits in the byte order of the CPU, little-endian on every Android ABI.
# The port is decimal, as the server reads it: printf would take one with a leading zero for octal.
# Only ":PORT" for what is no plain numeric address (a host name, or none). For use in $( ) only: it sets IFS.
_vddb_hex() { # addr port
    _o="${2#"${2%%[!0]*}"}"; _o=":$(printf '%04X' "${_o:-0}" 2>/dev/null)"; _a="${1%%[%]*}" _h=""; set -f
    case "$_a" in
        *[!0-9A-Fa-f:.]*|*:*.*|*.*:*|*:::*|*::*::*) ;;
        *:*)
            IFS=:
            case "$_a" in *::*)
                set -- ${_a%%::*} ${_a#*::}; _z=""
                while [ "$#" -lt 8 ]; do set -- "$@" 0; _z="$_z:0"; done
                _a="${_a%%::*}$_z:${_a#*::}"; _a="${_a#:}"; _a="${_a%:}" ;;
            esac
            set -- $_a
            [ "$#" = 8 ] && while [ "$#" -gt 0 ]; do
                _h="$_h$(printf '%02X%02X%02X%02X' $((0x$2 & 255)) $((0x$2 >> 8)) $((0x$1 & 255)) $((0x$1 >> 8)))"; shift 2
            done ;;
        *.*)
            IFS=.; set -- $_a
            [ "$#" = 4 ] && _h="$(printf '%02X%02X%02X%02X' "$4" "$3" "$2" "$1" 2>/dev/null)" || _h="" ;;
    esac
    echo "$_h$_o"
}
# True when a process holds an address of its own -p arguments. An open session has the command line of the listener it
# came from and can own listening sockets too, but only those of its remote forwards (ssh -R): other ports, or the same
# port on another address (a forward without an address takes 127.0.0.1 and [::1], whichever is free).
_vddb_is_listener() { # pid
    _held=" $(_vddb_held "$1" | tr '\n' ' ')"
    [ "$_held" != " " ] || return 1
    set -f   # an IPv6 bind holds [ ]
    for _b in $(cat "/proc/$1/cmdline" 2>/dev/null | tr '\0' '\n' | sed -n '/^-p$/{n;p;}'); do
        _ba="${_b%:*}"; [ "$_ba" != "$_b" ] || _ba=""
        _ba="${_ba#[[]}"; _x="$(_vddb_hex "${_ba%[]]}" "${_b##*:}")"
        case "$_x" in :*) ;; *) _x=" $_x" ;; esac
        case "$_held" in *"$_x "*) set +f; return 0 ;; esac
    done
    set +f; return 1
}

# Pid of the listener, empty when it is down.
vddb_pid() {
    _lp=""
    [ -f "$VDDB_PIDFILE" ] && read -r _lp < "$VDDB_PIDFILE" 2>/dev/null
    case "$_lp" in
        ''|*[!0-9]*) ;;
        *)  if [ "$(_vddb_comm "$_lp")" = "$VDDB_PROC" ] && [ "$(_vddb_comm "$(_vddb_ppid "$_lp")")" != "$VDDB_PROC" ]; then
                echo "$_lp"; return 0
            fi ;;
    esac
    # Pid file lost or stale: identify the listener by its sockets.
    for _lp in $(pgrep -x "$VDDB_PROC" 2>/dev/null); do
        [ "$(_vddb_comm "$(_vddb_ppid "$_lp")")" = "$VDDB_PROC" ] && continue
        _vddb_is_listener "$_lp" && { echo "$_lp"; return 0; }
    done
}
vddb_is_running() { [ -n "$(vddb_pid)" ]; }

# Terminate the given pids, forcing whatever is left after two seconds.
_vddb_kill() {
    [ "$#" -gt 0 ] || return 0
    kill "$@" 2>/dev/null
    _i=0
    while [ "$_i" -lt 10 ]; do
        _left=""
        for _q in "$@"; do [ "$(_vddb_comm "$_q")" = "$VDDB_PROC" ] && _left="$_left $_q"; done
        [ -n "$_left" ] || return 0
        _i=$((_i+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
    done
    kill -9 $_left 2>/dev/null
}

# The IPv4 addresses of LISTEN_ADDRESSES the listener does not hold, as addr:port. One
# address can be absent (Wi-Fi down, tethering off) while the rest is up and the daemon
# runs. An address is served as well when the listener holds 0.0.0.0 on the same port: its own
# bind fails then, and no restart changes that. IPv6 entries are not checked. Returns 1 when no socket of the
# listener can be read (/proc/net): the list then says nothing.
vddb_missing_binds() (
    set -f
    _p="$(vddb_pid)"; [ -n "$_p" ] || return 0
    _held=" $(_vddb_held "$_p" | tr '\n' ' ')"
    _miss=""
    for _b in $(echo "$LISTEN_ADDRESSES" | tr ',' ' '); do
        case "$_b" in *:*:*|\[*) continue ;; *:*) _bp="${_b##*:}"; _ba="${_b%:*}" ;; *) _bp="$PORT"; _ba="$_b" ;; esac
        case "$_ba.$_bp" in *[!0-9.]*) continue ;; esac
        _hex="$(_vddb_hex "$_ba" "$_bp")"
        case "$_hex" in :*) continue ;; esac
        case "$_held" in *" $_hex "*|*" 00000000:${_hex#*:} "*) continue ;; esac
        _miss="$_miss${_miss:+,}$_ba:$_bp"
    done
    echo "$_miss"
    [ "$_held" != " " ]
)
# True when one of those addresses is on the device now, so a restart can bind it.
_vddb_addr_present() { # addr:port,addr:port
    command -v ip >/dev/null 2>&1 || return 0
    _have="$(ip -4 -o addr show 2>/dev/null)"
    for _b in $(echo "$1" | tr ',' ' '); do
        case "$_have" in *"inet ${_b%:*}/"*) return 0 ;; esac
    done
    return 1
}

# --- start lock --------------------------------------------------------------
# One start or stop at a time, and no save and no change of the key or account list beside it or beside
# another. The boot retry, the Action button and the WebUI can meet,
# and two of them half way through each other leave a daemon nobody asked for. start.lock holds "pid boot_id"; it is written
# whole to a temp file and linked into place (ln fails when the lock exists), so it is never
# seen empty. A lock whose holder is dead or from an earlier boot is taken over under
# start.lock.take, judged again inside it. A lock still held by the same holder after ~40 s
# (more than twice a start's longest hold, a roll back included) is taken over too (a reused
# pid), and no start waits more than ~60 s in all. A lock that cannot be written at all (a full
# disk) does not stop a start: it runs unlocked.
VDDB_LOCK="$VDDB_STATE/start.lock"
vddb_boot_id() { cat /proc/sys/kernel/random/boot_id 2>/dev/null; }
# vddb_lock_put <file>: 0 = created holding $VDDB_LOCK_ME, 1 = it exists, 2 = cannot write
vddb_lock_put() {
    _lt="$1.${VDDB_LOCK_ME%% *}"
    { printf '%s\n' "$VDDB_LOCK_ME" > "$_lt"; } 2>/dev/null && [ -s "$_lt" ] || { rm -f "$_lt" 2>/dev/null; return 2; }
    _lr=1; _ln=0
    while [ "$_ln" -lt 3 ]; do
        ln "$_lt" "$1" 2>/dev/null && { _lr=0; break; }
        [ -e "$1" ] && { _lr=1; break; }
        _ln=$((_ln+1)); _lr=2
    done
    rm -f "$_lt" 2>/dev/null
    return "$_lr"
}
# vddb_lock_dead <file>: 0 when the holder named in <file> is gone (no pid, dead, earlier boot)
vddb_lock_dead() {
    _lp=; _lb=; { read -r _lp _lb < "$1"; } 2>/dev/null || [ -e "$1" ] || return 1
    vddb_uint "$_lp" || return 0
    [ -n "$_lb" ] && [ "$_lb" != "$(vddb_boot_id)" ] && return 0
    ! kill -0 "$_lp" 2>/dev/null
}
vddb_lock() {
    VDDB_LOCKED=
    mkdir -p "$VDDB_STATE" 2>/dev/null
    vddb_own_pid
    VDDB_LOCK_ME="${VDDB_OWN_PID:-$$} $(vddb_boot_id)"
    _li=0 _lw='' _la=0
    while :; do
        vddb_lock_put "$VDDB_LOCK"
        case $? in
            0) VDDB_LOCKED=1; return 0 ;;
            2) vddb_log "start lock: cannot write $VDDB_LOCK, going on unlocked"; return 0 ;;
        esac
        _lc="$(cat "$VDDB_LOCK" 2>/dev/null)"
        [ "$_lc" = "$_lw" ] || { _lw="$_lc"; _li=0; }
        if vddb_lock_dead "$VDDB_LOCK" || [ "$_li" -ge 200 ]; then
            if vddb_lock_put "$VDDB_LOCK.take"; then
                if vddb_lock_dead "$VDDB_LOCK" || { [ "$_li" -ge 200 ] && [ "$(cat "$VDDB_LOCK" 2>/dev/null)" = "$_lw" ]; }; then
                    vddb_log "start lock: taking over from ${_lw:-a lock without holder}"
                    rm -f "$VDDB_LOCK" 2>/dev/null
                    vddb_lock_put "$VDDB_LOCK" && VDDB_LOCKED=1
                fi
                rm -f "$VDDB_LOCK.take" 2>/dev/null
                [ -n "$VDDB_LOCKED" ] && return 0
            elif vddb_lock_dead "$VDDB_LOCK.take"; then
                rm -f "$VDDB_LOCK.take" 2>/dev/null
            fi
        fi
        # never wait forever (a stuck takeover): after ~60 s in all, go on unlocked
        [ "$_la" -lt 300 ] || { vddb_log "start lock: still held after 60 s, going on unlocked"; return 0; }
        _li=$((_li+1)); _la=$((_la+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
    done
}
vddb_unlock() {
    [ -n "$VDDB_LOCKED" ] && [ "$(cat "$VDDB_LOCK" 2>/dev/null)" = "$VDDB_LOCK_ME" ] && rm -f "$VDDB_LOCK" 2>/dev/null
    VDDB_LOCKED=
    return 0
}

# Stop the listener only: open sessions survive, so a restart never cuts the
# connection it may have been issued from.
vddb_stop() {
    _p="$(vddb_pid)"
    [ -n "$_p" ] || return 0
    vddb_log "stopping daemon pid $_p"
    _vddb_kill "$_p"
    vddb_is_running && return 1
    rm -f "$VDDB_PIDFILE" 2>/dev/null
    return 0
}

# Stop everything, listener first so nothing new gets in, then every open session.
vddb_stop_all() { vddb_lock || return 1; _vddb_stop_all; _r=$?; vddb_unlock; return "$_r"; }
_vddb_stop_all() {
    vddb_stop
    _s="$(pgrep -x "$VDDB_PROC" 2>/dev/null)"
    [ -n "$_s" ] && { vddb_log "closing open sessions:" $_s; _vddb_kill $_s; }
    ! vddb_is_running
}

# The daemon starts in its own session and takes a moment to come up. Wait a short,
# bounded window so callers report what really happened.
vddb_wait_up() {
    _i=0
    while [ "$_i" -lt 25 ]; do
        vddb_is_running && return 0
        _i=$((_i+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
    done
    vddb_is_running
}

# --- moving the secret store ------------------------------------------------
# START_IN_BFU selects the store, so changing it must carry the secrets along:
# otherwise the keys seem to vanish, the host key changes, and turning BFU off would
# leave a readable copy behind on DE storage. Two steps, so the config is switched
# only once the copy is complete, and the source is removed only after that.
vddb_copy_secrets() { # from to
    mkdir -p "$1" "$2" 2>/dev/null && chmod 700 "$1" "$2" 2>/dev/null || return 1
    rm -f "$2"/*.new 2>/dev/null   # left by a switch that was killed: never renamed into place
    for _f in "$1"/hostkey_* "$1"/authorized_keys "$1"/passwd; do
        [ -f "$_f" ] || continue
        case "$_f" in *.bak|*.new) continue ;; esac
        _t="$2/${_f##*/}"
        cp "$_f" "$_t.new" 2>/dev/null && chmod 600 "$_t.new" && cmp -s "$_f" "$_t.new" || { rm -f "$2"/*.new; return 1; }
    done
    # Set aside whatever an earlier switch left there, also what has no counterpart: an
    # old account must not become valid again. Kept on encrypted storage only. A host key
    # with no counterpart opens nothing, so it stays.
    for _t in "$2"/hostkey_* "$2"/authorized_keys "$2"/passwd; do
        [ -f "$_t" ] || continue
        case "$_t" in *.bak|*.new) continue ;; esac
        case "$_t" in */hostkey_*) [ -f "$_t.new" ] || continue ;; esac
        cp "$_t" "$VDDB_CE_SECRET/${_t##*/}.bak" 2>/dev/null && rm -f "$_t" || { rm -f "$2"/*.new; return 1; }
    done
    for _t in "$2"/*.new; do
        [ -f "$_t" ] || continue
        mv "$_t" "${_t%.new}" 2>/dev/null || { vddb_undo_copy "$1" "$2"; return 1; }
    done
}
# A switch that failed: take the copies back out of the target, or readable secrets would stay
# on DE storage while the config still names the encrypted one. The source has every one of them.
vddb_undo_copy() { # from to
    for _f in "$1"/hostkey_* "$1"/authorized_keys "$1"/passwd; do
        [ -f "$_f" ] && rm -f "$2/${_f##*/}" 2>/dev/null
    done
    rm -f "$2"/*.new 2>/dev/null
    return 0
}
# With BFU off nothing belongs on DE storage, but switching it off used to leave the
# secrets there, readable before unlock. Move such leftovers to encrypted storage.
vddb_clear_de_leftovers() {
    [ "$START_IN_BFU" != "1" ] && [ -d "$VDDB_DE_SECRET" ] && vddb_ce_ready || return 0
    [ -s "$VDDB_CE_SECRET/authorized_keys" ] || [ -s "$VDDB_CE_SECRET/passwd" ] || return 0
    for _f in "$VDDB_DE_SECRET"/hostkey_* "$VDDB_DE_SECRET"/authorized_keys* "$VDDB_DE_SECRET"/passwd*; do
        [ -f "$_f" ] || continue
        _t="$VDDB_CE_SECRET/${_f##*/}"
        cp "$_f" "${_t%.bak}.bak" 2>/dev/null && rm -f "$_f" && vddb_log "moved leftover ${_f##*/} off DE storage"
    done
}
vddb_drop_secrets() {
    for _f in "$1"/hostkey_* "$1"/authorized_keys "$1"/passwd; do
        case "$_f" in *.bak) continue ;; esac
        [ -e "$_f" ] || continue
        rm -f "$_f" 2>/dev/null
        [ ! -e "$_f" ] || vddb_log "could not remove $_f after moving the secrets"
    done
    # copies set aside may stay on encrypted storage, never on DE
    [ "$1" = "$VDDB_DE_SECRET" ] && rm -f "$1"/*.bak 2>/dev/null
    return 0
}

# A short human summary of where the daemon listens, for logs and the manager. Without an argument: what the config
# names. With one, for a daemon that runs: only what vddb_build_args binds, without the addresses in the argument
# (those of vddb_missing_binds); empty when none is left.
vddb_listen_summary() ( # [addr:port,addr:port]
    set -f
    _ls="" _la="$LISTEN_ADDRESSES"
    if [ -n "${1:-}" ]; then
        _la=""
        for _b in $(echo "$LISTEN_ADDRESSES" | tr ',' ' '); do
            case ",$1," in *",$_b,"*|*",$_b:$PORT,"*) ;; *) _la="${_la:+$_la,}$_b" ;; esac
        done
    fi
    if [ "$#" -gt 0 ] && [ "$LISTEN_IPV4" != "1" ] && [ "$LISTEN_IPV6" != "1" ]; then
        :
    elif [ "$LISTEN_ALL" = "1" ]; then
        _ls="all-interfaces"
    elif [ "$LISTEN_LOOPBACK" = "1" ]; then
        _ls="loopback"
    fi
    [ -n "$_la" ] && _ls="${_ls:+$_ls,}$_la"
    [ -n "$_ls" ] || [ -n "$LISTEN_ADDRESSES" ] || _ls="loopback"
    [ -z "$_ls" ] || printf '%s port %s' "$_ls" "$PORT"
)

# --- freezer isolation -----------------------------------------------------
# Android's CachedAppOptimizer freezes a cached app together with every process left
# in the app's cgroup. The manager's Action button and the WebUI both run inside the
# manager app, so a daemon (re)started from either inherits the manager's process group
# (/sys/fs/cgroup/apps/uid_<manager-uid>/pid_<manager-pid>, or /sys/fs/cgroup/uid_<uid>/pid_<pid>
# on Android 12-14 and on later builds without app/system cgroup isolation) and is frozen
# with it a minute later. A frozen dropbear still owns its listening socket (the backlog lives
# in the kernel): TCP connects keep completing, but the process never accept()s them
# and never sends its identification banner, so clients hang forever at
# "Connection established ... Local version string" with no timeout of their own.
# /proc/<pid>/wchan then reads do_freezer_trap instead of do_select.
# setsid() detaches the session, not the cgroup, hence this step.
# The root cgroup is exempt from the freezer, so leave an app's group (any /apps/* group,
# or /uid_<uid>/pid_<pid> with an app uid, >= 10000) before the daemon is forked and let the
# daemon inherit the exit. No-op when service.sh starts
# the daemon at boot (already at /) and wherever the platform has no freezer.
# The pid must be read by a builtin, in this shell: a command substitution would fork
# and report the (already dead) subshell's pid instead of ours.
# A move that fails is logged: that daemon can be frozen with the manager app.
vddb_own_pid() { read -r VDDB_OWN_PID _ < /proc/self/stat 2>/dev/null; }

vddb_escape_freezer() {
    _cg="$(sed -n 's/^0:://p' "${VDDB_ROOT:-}/proc/self/cgroup" 2>/dev/null)"
    case "$_cg" in
        /apps/*) ;;
        /uid_*/pid_*)
            _u="${_cg#/uid_}"; _u="${_u%%/*}"
            case "$_u" in ''|*[!0-9]*) return 0 ;; esac
            [ "$_u" -ge 10000 ] || return 0 ;;
        *) return 0 ;;
    esac
    _procs="${VDDB_ROOT:-}/sys/fs/cgroup/cgroup.procs"
    if [ -w "$_procs" ] && vddb_own_pid && [ -n "$VDDB_OWN_PID" ] && { echo "$VDDB_OWN_PID" > "$_procs"; } 2>/dev/null; then
        vddb_log "moved pid $VDDB_OWN_PID from an app cgroup to / (freezer escape)"
        return 0
    fi
    vddb_log "freezer escape failed: the daemon stays in $_cg and can be frozen with the manager app"
    return 1
}

# The log only grows, so keep its tail. Rewritten in place: an open session that still
# holds the file keeps appending to it.
vddb_trim_log() {
    [ -f "$VDDB_LOG" ] || return 0
    _sz="$(wc -c < "$VDDB_LOG" 2>/dev/null | tr -dc '0-9')"
    [ "${_sz:-0}" -gt "$VDDB_LOG_MAX" ] || return 0
    # never from an empty copy: on a full disk the tail is lost and the log would be wiped
    tail -c "$((VDDB_LOG_MAX / 4))" "$VDDB_LOG" 2>/dev/null | sed 1d > "$VDDB_LOG.tmp" 2>/dev/null
    [ -s "$VDDB_LOG.tmp" ] && cat "$VDDB_LOG.tmp" > "$VDDB_LOG"
    rm -f "$VDDB_LOG.tmp"
}

# Launch the single daemon in its own session (so the KSU manager's action.sh does
# not block waiting for the process group to drain), detached from stdio and outside
# any app freezer cgroup (see vddb_escape_freezer).
vddb_spawn() {
    mkdir -p "$VDDB_STATE" 2>/dev/null
    vddb_trim_log
    vddb_escape_freezer
    # Word-splitting here is intentional: every token is a flag or a normalised
    # value (PORT, HOSTKEY_TYPE and RECEIVE_WINDOW are validated in
    # vddb_load_config, binds are addr:port), none of which contain whitespace.
    # set -f disables globbing first: IPv6 binds like [::1]:PORT contain [ ] which
    # would otherwise be glob-expanded against the cwd.
    # Login sessions inherit the umask of the daemon, so it must not depend on who started it.
    umask 022
    # The whole command line is fixed before the environment is touched.
    (
        set -f
        set -- "$VDDB_TOYBOX" setsid "$VDDB_DROPBEAR" $(vddb_build_args | tr '\n' ' ')
        set +f
        vddb_export_env; exec "$@"
    ) </dev/null >>"$VDDB_LOG" 2>&1 &
    vddb_log "spawned daemon (port $PORT, listen $(vddb_listen_summary ""), mode $([ "$START_IN_BFU" = 1 ] && echo BFU || echo AFU))"
}

# Expose the bundled file-transfer tools at a stable, ABI-correct path so the SFTP
# subsystem (SFTPSERVER_PATH) and the login PATH (DEFAULT_PATH) find them. This is
# what makes sftp, sftp-based scp and rsync work over the connection.
# They are copies, not links into the module: a shell session reaches this folder only, through a
# descriptor the server hands it (dropbear patch 0007), and the server does so only while the folder above is
# closed to all but root. The modes are set here, before the server starts, whatever the caller's umask.
# A copy takes its name by a rename, so a session gets the old or the new file whole. Without room for one the
# old copy stays; where there is none, a link keeps the tool for root.
vddb_link_tools() {
    _b="$VDDB_DATA/bin"
    mkdir -p "$_b" 2>/dev/null
    chmod 700 "$VDDB_DATA" 2>/dev/null; chmod 755 "$_b" 2>/dev/null
    rm -f "$_b/.new" 2>/dev/null   # left by a start that was killed
    for _t in sftp-server scp rsync dropbearconvert; do
        _f="$VDDB_BIN_DIR/$_t"
        [ -e "$_f" ] || continue
        [ ! -L "$_b/$_t" ] && cmp -s "$_f" "$_b/$_t" 2>/dev/null && continue
        cp "$_f" "$_b/.new" 2>/dev/null && cmp -s "$_f" "$_b/.new" && chmod 755 "$_b/.new" \
            && mv -f "$_b/.new" "$_b/$_t" 2>/dev/null && continue
        rm -f "$_b/.new" 2>/dev/null
        { [ ! -L "$_b/$_t" ] && [ -s "$_b/$_t" ]; } || ln -sf "$_f" "$_b/$_t" 2>/dev/null
    done
}

# One attempt with the config as it is now. 0 = up, 1 = could not get ready (the old
# daemon keeps serving), 2 = launched but it did not come up, 3 = the config turns it off.
_vddb_try() {
    vddb_load_config
    vddb_log_cfg_bad
    [ "$VDDB_CONFIG_BAD" = 0 ] || { vddb_log "FATAL: the config has a syntax error, aborting"; return 1; }
    [ "$ENABLED" = "1" ] || return 3
    vddb_drop_system_pw || PASSWORD_AUTH=0
    # Before stopping anything: with no host key the old daemon must keep serving.
    vddb_ensure_hostkey || { vddb_log "FATAL: no host key, aborting"; return 1; }
    vddb_secure_authkeys
    vddb_clear_de_leftovers
    vddb_link_tools
    vddb_stop
    vddb_spawn
    vddb_wait_up || { vddb_log "FATAL: the daemon did not come up"; return 2; }
}

# Settings that can keep the daemon from starting: only these are rolled back.
VDDB_LAUNCH_KEYS="PORT LISTEN_LOOPBACK LISTEN_ALL LISTEN_IPV4 LISTEN_IPV6 LISTEN_ADDRESSES RECEIVE_WINDOW HOSTKEY_TYPE START_IN_BFU"

# The current config, launched the way the last working one was. The old addresses may be
# wider than the new ones, so together with them password login and forwarding stay on only
# if BOTH configs grant them. Key login follows the new config, and is kept from the old one
# when the new config wanted a password that is refused here: a way in must remain.
_vddb_merged_config() {
    cat "$VDDB_CONFIG"; echo
    (
        vddb_load_config
        _pw=$PASSWORD_AUTH; _pk=$PUBKEY_AUTH; _tries=$MAX_AUTH_TRIES
        _lf=$ALLOW_LOCAL_FORWARD; _rf=$ALLOW_REMOTE_FORWARD; _gw=$GATEWAY_PORTS
        VDDB_CONFIG="$VDDB_GOOD"; vddb_load_config
        # Password login refused here but wanted by the new config: keep a way in, by key.
        if [ "$_pw" = 1 ] && [ "$PASSWORD_AUTH" != 1 ]; then [ "$_pk" = 1 ] || _pk=$PUBKEY_AUTH; fi
        PUBKEY_AUTH=$_pk
        [ "$_pw" = 1 ] || PASSWORD_AUTH=0
        [ "$_lf" = 1 ] || ALLOW_LOCAL_FORWARD=0
        [ "$_rf" = 1 ] || ALLOW_REMOTE_FORWARD=0
        [ "$_gw" = 1 ] || GATEWAY_PORTS=0
        [ "$_tries" -ge "$MAX_AUTH_TRIES" ] || MAX_AUTH_TRIES=$_tries
        for _k in $VDDB_LAUNCH_KEYS PASSWORD_AUTH PUBKEY_AUTH MAX_AUTH_TRIES ALLOW_LOCAL_FORWARD ALLOW_REMOTE_FORWARD GATEWAY_PORTS; do
            eval "_v=\$$_k"
            printf "%s='%s'\n" "$_k" "$(printf '%s' "$_v" | sed "s/'/'\\\\''/g")"
        done
    )
}

# Full (re)start of the listener. 0 = up, 1 = failed, 2 = the config disables the daemon
# (which also closes whatever is still open), 3 = up, but with the launch settings of the
# last config that worked, because the current ones never did. When it is up, VDDB_MISSING
# lists the addresses it could not bind.
vddb_start() {
    vddb_lock || { vddb_log "another start or stop is still running"; return 1; }
    _vddb_start; _r=$?
    vddb_unlock
    return "$_r"
}
_vddb_off() { vddb_log "disabled (ENABLED=0), not starting"; _vddb_stop_all; return 2; }
# A config is recorded as good only when every IPv4 address it names is being listened on.
_vddb_settle() {
    VDDB_MISSING="$(vddb_missing_binds)"
    [ -z "$VDDB_MISSING" ] || { vddb_log "up, but not listening on $VDDB_MISSING"; return 0; }
    [ -n "$1" ] || return 0
    cp "$VDDB_CONFIG" "$VDDB_GOOD.new" 2>/dev/null && chmod 600 "$VDDB_GOOD.new" && mv "$VDDB_GOOD.new" "$VDDB_GOOD"
    return 0
}
_vddb_start() {
    VDDB_MISSING=""
    # The user's own settings, left aside by a roll back that could not put them back.
    if [ -f "$VDDB_DATA/config.failed" ]; then vddb_load_config; vddb_install_config "$VDDB_DATA/config.failed"; fi
    vddb_load_config
    [ "$ENABLED" = "1" ] || { _vddb_off; return 2; }
    _vddb_try
    case "$?" in
        0)  _vddb_settle good; return 0 ;;
        1)  return 1 ;;
        3)  _vddb_off; return 2 ;;
    esac
    # A config that did start once is kept: the cause is passing (an address not there yet).
    [ -f "$VDDB_GOOD" ] && ! cmp -s "$VDDB_CONFIG" "$VDDB_GOOD" || return 1
    cp "$VDDB_CONFIG" "$VDDB_DATA/config.failed" 2>/dev/null && chmod 600 "$VDDB_DATA/config.failed" || return 1
    _vddb_merged_config > "$VDDB_DATA/config.new.$$" 2>/dev/null && chmod 600 "$VDDB_DATA/config.new.$$" \
        && vddb_install_config "$VDDB_DATA/config.new.$$" \
        || { rm -f "$VDDB_DATA/config.new.$$" "$VDDB_DATA/config.failed"; vddb_load_config; return 1; }
    vddb_log "went back to the last launch settings that worked"
    _vddb_try; _t=$?
    if [ "$_t" = 0 ]; then rm -f "$VDDB_DATA/config.failed"; _vddb_settle; return 3; fi
    # Not the settings then: leave the user's own in place.
    vddb_load_config; vddb_install_config "$VDDB_DATA/config.failed"; vddb_load_config
    [ "$_t" = 3 ] && { _vddb_off; return 2; }
    return 1
}
vddb_restart() { vddb_start; }

# Start at boot. What fails then may only be waiting for an address the device does not
# have yet (Wi-Fi still connecting, tethering off): the daemon is down, or up without one
# of its addresses. Keep trying in the background, less and less often, until every IPv4
# address is bound, the config turns the daemon off, or someone stops it by hand, which removes
# the marker. A start by hand leaves the retry alone: if it fails too, the retry still has
# to bring the daemon up. A newer loop takes the marker over.
vddb_boot_retry_off() { rm -f "$VDDB_BOOT_RETRY" 2>/dev/null; }
vddb_boot_start() {
    vddb_boot_retry_off
    vddb_start; _rc=$?
    { [ "$_rc" = 1 ] || [ -n "$VDDB_MISSING" ]; } || return "$_rc"
    (
        vddb_own_pid; _me="$VDDB_OWN_PID"
        [ -n "$_me" ] && echo "$_me" > "$VDDB_BOOT_RETRY" 2>/dev/null || exit 0
        vddb_log "the start at boot is not complete, trying again in the background"
        _w=5
        while :; do
            sleep "$_w"
            _w=$((_w * 2)); [ "$_w" -le 300 ] || _w=300
            vddb_lock || continue
            # Checked with the lock held: no start or stop by hand is half way through.
            [ "$(cat "$VDDB_BOOT_RETRY" 2>/dev/null)" = "$_me" ] || { vddb_unlock; exit 0; }
            vddb_load_config
            if vddb_is_running; then
                _m="$(vddb_missing_binds)"
                [ -n "$_m" ] || { vddb_unlock; break; }
                # Still absent: the daemon that is serving the other addresses is left alone.
                _vddb_addr_present "$_m" || { vddb_unlock; continue; }
            fi
            _vddb_start; _r=$?
            vddb_unlock
            { [ "$_r" = 1 ] || [ -n "$VDDB_MISSING" ]; } || break
        done
        [ "$(cat "$VDDB_BOOT_RETRY" 2>/dev/null)" = "$_me" ] && vddb_boot_retry_off
    ) </dev/null >/dev/null 2>&1 &
    return "$_rc"
}

# Put a config in place, carrying the secrets along when it selects the other store.
# A config the shell cannot read does not say which store that is: the DE store when only that one holds keys or
# passwords, or they would stay readable before the unlock, or be set aside. The CE store shows that once it is open.
_vddb_has_lists() { [ -s "$1/authorized_keys" ] || [ -s "$1/passwd" ]; }
vddb_install_config() { # new-file
    if [ "$VDDB_CONFIG_BAD" = 1 ] && _vddb_has_lists "$VDDB_DE_SECRET"; then
        vddb_ce_ready || return 2
        _vddb_has_lists "$VDDB_CE_SECRET" || START_IN_BFU=1
    fi
    _from="$(vddb_secret_dir)"
    START_IN_BFU="$(vddb_defaults; vddb_read_config "$1" >/dev/null 2>&1; echo "$START_IN_BFU")"
    _to="$(vddb_secret_dir)"
    if [ "$_from" != "$_to" ]; then
        vddb_ce_ready || return 2
        vddb_copy_secrets "$_from" "$_to" || return 3
    fi
    mv "$1" "$VDDB_CONFIG" 2>/dev/null || {
        [ "$_from" = "$_to" ] || vddb_undo_copy "$_from" "$_to"
        return 1
    }
    [ "$_from" = "$_to" ] || vddb_drop_secrets "$_from"
    return 0
}
