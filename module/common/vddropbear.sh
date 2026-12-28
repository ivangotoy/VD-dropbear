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

VDDB_NAME="vddropbear"
VDDB_PROC="vddropbear"          # process name (comm) of the daemon (status/stop match this exactly)

# --- locations -------------------------------------------------------------
# MODDIR is passed by the caller when known; fall back to the standard module path.
[ -n "$MODDIR" ] || MODDIR="/data/adb/modules/$VDDB_NAME"
# Pick the binary dir for this device/emulator ABI. ro.product.cpu.abi already
# reports one of arm64-v8a / armeabi-v7a / x86_64 / x86, which are exactly our dir
# names; fall back to armeabi-v7a if that ABI was not shipped.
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
VDDB_STATE="$VDDB_DATA/state"
VDDB_LOG="$VDDB_STATE/daemon.log"
VDDB_DE_SECRET="$VDDB_DATA/secret"          # used only when START_IN_BFU=1

# Credential-encrypted store: the secure default home for secrets (AFU only).
VDDB_CE_SECRET="${VDDB_ROOT:-}/data/misc_ce/0/$VDDB_NAME/secret"

# --- small helpers ---------------------------------------------------------
vddb_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" 2>/dev/null >> "$VDDB_LOG"; }

# True once user 0's credential-encrypted storage is available (i.e. after unlock).
vddb_ce_ready() { [ "$(getprop sys.user.0.ce_available 2>/dev/null)" = "true" ]; }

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
    # of the loopback/all binds; specific addresses carry their own family and may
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

vddb_load_config() {
    vddb_defaults
    # shellcheck disable=SC1090
    [ -f "$VDDB_CONFIG" ] && . "$VDDB_CONFIG"
    # Normalise the values that flow unquoted into the daemon argv. The numbers are checked by
    # their characters before any `[ -gt ]` sees them: mksh (Android's sh) evaluates a test operand
    # as arithmetic, so a value like 'a[$(cmd)]' ran cmd, and ' 22', '+22' or '1+1' passed and
    # reached the argv. A value that is not a number (or a port outside 1-65535) takes the default;
    # an empty MAX_AUTH_TRIES still leaves the server's own default.
    # VDDB_CFG_BAD keeps "KEY=default" for each value replaced here; a start logs them (vddb_start_locked),
    # a status read does not
    VDDB_CFG_BAD=""
    { vddb_uint "$PORT" && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; } || { PORT=2222; vddb_cfg_bad PORT 2222; }
    [ -z "$MAX_AUTH_TRIES" ] || vddb_uint "$MAX_AUTH_TRIES" || { MAX_AUTH_TRIES=3; vddb_cfg_bad MAX_AUTH_TRIES 3; }
    vddb_uint "$IDLE_TIMEOUT" || { IDLE_TIMEOUT=0; vddb_cfg_bad IDLE_TIMEOUT 0; }
    vddb_uint "$KEEPALIVE" || { KEEPALIVE=0; vddb_cfg_bad KEEPALIVE 0; }
    case "$HOSTKEY_TYPE" in ed25519|ecdsa) ;; *) HOSTKEY_TYPE=ed25519; vddb_cfg_bad HOSTKEY_TYPE ed25519 ;; esac
    case "$RECEIVE_WINDOW" in *[!0-9]*) RECEIVE_WINDOW=; vddb_cfg_bad RECEIVE_WINDOW ;; esac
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
vddb_cfg_bad() { VDDB_CFG_BAD="$VDDB_CFG_BAD $1=${2:-}"; }
# one daemon.log line per config value vddb_load_config replaced: the key and the value used, never the
# hand-edited value (a sourced value can span lines)
vddb_log_cfg_bad() {
    for _cb in $VDDB_CFG_BAD; do
        _cv="${_cb#*=}"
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

# Move the secrets (host keys, authorized_keys, passwd) from store $1 to store $2
# when START_IN_BFU is switched from the WebUI, in three steps so that a failure
# up to the config install changes nothing: vddb_stage_secrets copies every file
# that moves to a 0600 temp in $2 (on any failure the temps are removed and it
# returns 1); vddb_commit_secrets renames the temps to their names, the sources
# still in place (on a failed rename the files it renamed and the remaining temps
# are removed and it returns 1; vddb_unmove_secrets undoes a commit the same way);
# once the new config is installed, vddb_drop_sources removes the moved sources.
# A file that already exists in $2 is kept and its counterpart stays in $1.
# Only the names staged by this call are renamed or removed: a stale temp left by an
# earlier run whose pid this one reuses is never renamed over a kept file.
# VDDB_STAGED and VDDB_MOVED list file names as /name1/name2/ ("/" cannot occur in a name).
# Needs CE storage unlocked.
vddb_listed() { case "$1" in */"$2"/*) return 0 ;; esac; return 1; }
vddb_drop_temps() {
    for _s in "$1"/hostkey_* "$1/authorized_keys" "$1/passwd"; do
        vddb_listed "$VDDB_STAGED" "${_s##*/}" && rm -f "$2/${_s##*/}.tmp.$$" 2>/dev/null
    done
    VDDB_STAGED=/
}
vddb_stage_secrets() {
    VDDB_STAGED=/
    vddb_ce_ready || { vddb_log "secrets not moved: CE storage is locked"; return 1; }
    [ -d "$1" ] || return 0
    mkdir -p "$2" 2>/dev/null; chmod 700 "$2" 2>/dev/null
    for _s in "$1"/hostkey_* "$1/authorized_keys" "$1/passwd"; do
        [ -f "$_s" ] || continue
        _t="$2/${_s##*/}"
        if [ -e "$_t" ]; then vddb_log "secret store: kept $_t, left $_s"; continue; fi
        VDDB_STAGED="$VDDB_STAGED${_s##*/}/"
        cp "$_s" "$_t.tmp.$$" 2>/dev/null && chmod 600 "$_t.tmp.$$" 2>/dev/null && continue
        vddb_log "secret store: could not copy $_s to $2, nothing moved"
        vddb_drop_temps "$1" "$2"
        return 1
    done
}
vddb_commit_secrets() {
    VDDB_MOVED=/
    for _s in "$1"/hostkey_* "$1/authorized_keys" "$1/passwd"; do
        vddb_listed "$VDDB_STAGED" "${_s##*/}" || continue
        _t="$2/${_s##*/}"
        if mv -f "$_t.tmp.$$" "$_t" 2>/dev/null; then VDDB_MOVED="$VDDB_MOVED${_t##*/}/"; continue; fi
        vddb_log "secret store: could not rename $_t.tmp.$$, nothing moved"
        vddb_unmove_secrets "$2"
        vddb_drop_temps "$1" "$2"
        return 1
    done
    VDDB_STAGED=/
}
vddb_moved() { vddb_listed "$VDDB_MOVED" "$1"; }
vddb_unmove_secrets() {
    for _f in "$1"/hostkey_* "$1/authorized_keys" "$1/passwd"; do
        [ -f "$_f" ] && vddb_moved "${_f##*/}" && rm -f "$_f" 2>/dev/null
    done
    VDDB_MOVED=/
}
vddb_drop_sources() {
    for _f in "$1"/hostkey_* "$1/authorized_keys" "$1/passwd"; do
        [ -f "$_f" ] && vddb_moved "${_f##*/}" || continue
        if rm -f "$_f" 2>/dev/null; then vddb_log "secret store: moved $_f to $2/${_f##*/}"
        else vddb_log "secret store: copied $_f to $2/${_f##*/}, could not remove $_f"; fi
    done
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

# --- argument vector -------------------------------------------------------
# Emits the dropbear argv (one token per line) from the loaded config.
# The patched binary honours DROPBEAR_AUTHKEYS / DROPBEAR_PASSWD_FILE / DROPBEAR_IDENT
# via the environment (exported by vddb_export_env), so paths stay config-driven.
vddb_build_args() {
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
    printf '%s\n' -F -P "$VDDB_STATE/vddropbear.pid"
    # pass the server process environment on to login sessions (dropbear -e). A rooted ops
    # daemon is started by the module service with the platform environment set (on Android:
    # BOOTCLASSPATH, ANDROID_ROOT/DATA, etc.); tools launched over SSH that fork app_process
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
}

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

# Environment the daemon inherits (and passes to login sessions).
vddb_export_env() {
    _sdir="$(vddb_secret_dir)"
    vddb_unset_dropped_env
    export HOME="${HOME_DIR:-$MODDIR}"
    # Session HOME + starting dir come from DROPBEAR_HOME (dropbear patch 0004): an
    # absolute HOME_DIR overrides root's passwd home (/); blank keeps /. Absolute only.
    case "$HOME_DIR" in /*) export DROPBEAR_HOME="$HOME_DIR" ;; *) unset DROPBEAR_HOME ;; esac
    # the bundled tools (scp/rsync/sftp-server) live under the module's stable bin dir
    export PATH="$VDDB_DATA/bin:${PATH:-/system/bin:/system/xbin}"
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
# Dropbear forks one child per connection and the children keep the process name,
# so `pgrep -x vddropbear` also lists live SSH sessions. The listener is the pid
# recorded at spawn (VDDB_PIDFILE); a pid only counts while it is a live (not
# zombie) vddropbear process, or the launcher that wrote the record and has not
# exec'd the daemon yet. Parentage cannot tell the listener from a session
# orphaned by a dead listener, so there is no pgrep-based guess. Starts and stops
# run one at a time under start.lock (see vddb_lock); the launcher also creates the
# record exclusively, so a launcher that finds another start's record does not exec.
VDDB_PIDFILE="$VDDB_STATE/daemon.pid"
vddb_pid_alive() {
    _st="$(cat "/proc/$1/stat" 2>/dev/null)"; _st="${_st##*) }"
    case "$_st" in Z*|X*|'') return 1 ;; esac
    [ "$(cat "/proc/$1/comm" 2>/dev/null)" = "$VDDB_PROC" ] && return 0
    tr '\0' '\n' 2>/dev/null < "/proc/$1/cmdline" | grep -qxF "$VDDB_PIDFILE"
}
vddb_pid() {
    _p="$(cat "$VDDB_PIDFILE" 2>/dev/null)"
    case "$_p" in ''|*[!0-9]*) return 1 ;; esac
    vddb_pid_alive "$_p" && echo "$_p"
}
vddb_is_running() { [ -n "$(vddb_pid)" ]; }

# drop the record only while it still names $1 (another start may own it by now)
vddb_drop_record() { [ "$(cat "$VDDB_PIDFILE" 2>/dev/null)" = "$1" ] && rm -f "$VDDB_PIDFILE" 2>/dev/null; return 0; }

# Stop the listener only: open SSH sessions stay up, so a restart issued from an
# SSH session does not cut the session that issued it.
vddb_stop() {
    _r="$(cat "$VDDB_PIDFILE" 2>/dev/null)"
    _p="$(vddb_pid)"
    [ -n "$_p" ] || { [ -e "$VDDB_PIDFILE" ] && vddb_drop_record "$_r"; return 0; }
    vddb_log "stopping daemon pid $_p"
    kill "$_p" 2>/dev/null
    # give it a moment, then force
    _i=0; while [ "$_i" -lt 10 ] && vddb_pid_alive "$_p"; do _i=$((_i+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null; done
    vddb_pid_alive "$_p" && kill -9 "$_p" 2>/dev/null
    vddb_drop_record "$_p"
    ! vddb_pid_alive "$_p"
}

# Stop the listener and end every open SSH session (WebUI Stop).
vddb_stop_all() {
    vddb_lock
    vddb_stop
    pkill -x "$VDDB_PROC" 2>/dev/null
    vddb_unlock
    return 0
}

# --- start lock --------------------------------------------------------------
# One start or stop at a time: a stop compares the record and then removes it, so an
# overlapping start (Action, WebUI, boot) could remove the record of a daemon another start
# had just launched and launch a second one. start.lock holds "pid boot_id"; it is written
# whole to a temp file and linked into place (ln fails when the lock exists), so it is never
# seen empty. A lock whose holder is dead or from an earlier boot is taken over under
# start.lock.take, judged again inside it. A lock still held by the same holder after
# ~15 s (several times a start's longest hold) is taken over too (a reused pid), and no start
# waits more than ~30 s in all. A lock that cannot be written at all (a full disk) does not
# stop a start: it runs unlocked.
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
        if vddb_lock_dead "$VDDB_LOCK" || [ "$_li" -ge 75 ]; then
            if vddb_lock_put "$VDDB_LOCK.take"; then
                if vddb_lock_dead "$VDDB_LOCK" || { [ "$_li" -ge 75 ] && [ "$(cat "$VDDB_LOCK" 2>/dev/null)" = "$_lw" ]; }; then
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
        # never wait forever (a stuck takeover): after ~30 s in all, go on unlocked
        [ "$_la" -lt 150 ] || { vddb_log "start lock: still held after 30 s, going on unlocked"; return 0; }
        _li=$((_li+1)); _la=$((_la+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
    done
}
vddb_unlock() {
    [ -n "$VDDB_LOCKED" ] && [ "$(cat "$VDDB_LOCK" 2>/dev/null)" = "$VDDB_LOCK_ME" ] && rm -f "$VDDB_LOCK" 2>/dev/null
    VDDB_LOCKED=
    return 0
}

# A short human summary of where the daemon listens, for logs and the manager.
vddb_listen_summary() {
    _ls=""
    if [ "$LISTEN_ALL" = "1" ]; then
        _ls="all-interfaces"
    elif [ "$LISTEN_LOOPBACK" = "1" ]; then
        _ls="loopback"
    fi
    [ -n "$LISTEN_ADDRESSES" ] && _ls="${_ls:+$_ls,}$LISTEN_ADDRESSES"
    [ -n "$_ls" ] || _ls="loopback"
    printf '%s port %s' "$_ls" "$PORT"
}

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

# Launch the single daemon in its own session (so the KSU manager's action.sh does
# not block waiting for the process group to drain), detached from stdio and outside
# any app freezer cgroup (see vddb_escape_freezer).
vddb_spawn() {
    mkdir -p "$VDDB_STATE" 2>/dev/null
    vddb_escape_freezer
    # the daemon appends every connection and auth attempt: keep one old copy past 1 MiB
    [ -f "$VDDB_LOG" ] && [ "$(wc -c 2>/dev/null < "$VDDB_LOG")" -gt 1048576 ] 2>/dev/null \
        && mv -f "$VDDB_LOG" "$VDDB_LOG.1" 2>/dev/null
    # Word-splitting here is intentional: every token is a flag or a normalised
    # value (PORT, HOSTKEY_TYPE and RECEIVE_WINDOW are validated in
    # vddb_load_config; binds are addr:port), none of which contain whitespace.
    # set -f disables globbing first: IPv6 binds like [::1]:PORT contain [ ] which
    # would otherwise be glob-expanded against the cwd.
    # The argv and the log line are taken before vddb_export_env: an EXTRA_ENV pair
    # named like a config key (PORT=...) is for the sessions, not for the daemon's flags.
    set -f
    set -- $(vddb_build_args | tr '\n' ' ')
    set +f
    _spawned="port $PORT, listen $(vddb_listen_summary), mode $([ "$START_IN_BFU" = 1 ] && echo BFU || echo AFU)"
    # The launcher records its own pid (exec keeps it for the daemon). The record is
    # created exclusively (set -C): a launcher that finds another start's record
    # exits instead of starting a second daemon; one that cannot write it at all
    # (e.g. a full disk) still starts the daemon, as before. The launcher runs with the
    # session environment (EXTRA_ENV may set PATH), so it uses builtins only (read, not cat).
    # sh is looked up in this shell's PATH, as the launcher's exec would: `command -v sh` prints
    # just "sh" for a busybox applet in busybox ash's standalone mode
    _sh=sh _IFS="$IFS"; IFS=:; set -f
    for _d in $PATH; do [ -x "$_d/sh" ] && { _sh="$_d/sh"; break; }; done
    set +f; IFS="$_IFS"
    set -- "$VDDB_TOYBOX" setsid "$_sh" -c 'set -C; { echo "$$" > "$0"; } 2>/dev/null || { _o=; { read -r _o < "$0"; } 2>/dev/null; [ -n "$_o" ] && [ "$_o" != "$$" ] && exit 0; }; set +C; exec "$@"' "$VDDB_PIDFILE" "$VDDB_DROPBEAR" "$@"
    # The session environment (EXTRA_ENV may set PATH) is exported in a subshell for the
    # launcher only: the command above is complete before it, and this shell keeps its own.
    ( vddb_export_env; "$@" & ) </dev/null >>"$VDDB_LOG" 2>&1
    vddb_log "spawned daemon ($_spawned)"
}

# Expose the bundled file-transfer tools at a stable, ABI-correct path so the SFTP
# subsystem (SFTPSERVER_PATH) and the login PATH (DEFAULT_PATH) find them. This is
# what makes sftp, sftp-based scp and rsync work over the connection.
vddb_link_tools() {
    mkdir -p "$VDDB_DATA/bin" 2>/dev/null
    for _t in sftp-server scp rsync; do
        [ -e "$VDDB_BIN_DIR/$_t" ] && ln -sf "$VDDB_BIN_DIR/$_t" "$VDDB_DATA/bin/$_t" 2>/dev/null
    done
}

# The launcher runs in the background: wait (max ~3 s) until the recorded pid is the daemon
# itself or has exited, so the lock is held until the launch is settled and a report taken
# after the start is not taken mid-launch.
vddb_wait_spawned() {
    _i=0
    while [ "$_i" -lt 15 ]; do
        _p="$(cat "$VDDB_PIDFILE" 2>/dev/null)"
        case "$_p" in ''|*[!0-9]*) ;; *)
            [ "$(cat "/proc/$_p/comm" 2>/dev/null)" = "$VDDB_PROC" ] && return 0
            vddb_pid_alive "$_p" || return 0 ;;
        esac
        _i=$((_i+1)); "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
    done
    return 0
}

# The config is read after the lock is taken: a start that waited reads a save made meanwhile.
vddb_start() {
    vddb_lock
    vddb_start_locked; _vs_rc=$?
    vddb_unlock
    return "$_vs_rc"
}
# Full (re)start: ensure one instance, secrets present, then spawn.
vddb_start_locked() {
    vddb_load_config
    vddb_log_cfg_bad
    [ "$ENABLED" = "1" ] || { vddb_log "disabled (ENABLED=0), not starting"; vddb_stop; return 0; }
    vddb_stop
    vddb_ensure_hostkey || { vddb_log "FATAL: no host key, aborting"; return 1; }
    vddb_secure_authkeys
    vddb_link_tools
    vddb_spawn
    vddb_wait_spawned
}

vddb_restart() { vddb_start; }
