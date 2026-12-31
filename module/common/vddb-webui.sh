#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  WebUI backend: the verbs index.html drives through ksu.exec().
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
# Contract: every verb prints machine-readable output and exits 0 on success,
# non-zero on failure (with an "err: <reason>" line). Data that may contain any
# byte (config values, key lines, password hashes) crosses the ksu.exec boundary
# base64-encoded, so nothing is ever interpreted by the shell command string.
#
#   status                 -> k=v lines (running/pid/port/mode/ce_ready/abi/...)
#   get-config             -> KEY<TAB>base64(value as written in the config) lines; CONFIG_BAD when the
#                             shell cannot read the file (the values are the defaults then)
#   set-config   < b64     -> write whitelisted KEY=VALUE pairs (values re-quoted); a KEY alone keeps the
#                             value the config has at that moment, also one the server cannot use (only what
#                             the save changes is judged), a key that is not named gets its default
#   start | restart        -> (re)start the listener, then print status. Open sessions survive.
#                             "err: disabled" / "err: start failed" when it is not up,
#                             "err: previous settings restored" when it only starts without the last save
#   stop                   -> stop the listener and close every open session, then print status
#   list-keys              -> idx<TAB>base64(authorized_keys line)
#   add-key      < b64     -> append one public key
#   del-key <idx> [b64]    -> remove the key at that 1-based index; with b64 (the line as list-keys
#                             gave it) only while that line still reads so. "-": b64 comes on stdin (the page
#                             always sends it so: arguments can be read by others)
#   list-pw                -> base64(username) lines
#   set-pw  <user> < b64   -> upsert "<user>:<pbkdf2 spec>" (spec made by the WebUI); refused for system
#   del-pw  <user>         -> remove that account's line

MODDIR=${0%/*/*}
. "$MODDIR/common/vddropbear.sh"
umask 077   # what is written here is configuration and credentials
vddb_load_config

b64()   { printf '%s' "$1" | base64 2>/dev/null | tr -d '\n'; }
unb64() { base64 -d 2>/dev/null; }
die()   { vddb_unlock; echo "err: $1"; exit 1; }

# the settings as they stand in a config file, over the defaults: nothing replaced (vddb_load_config does that)
_as_written() { vddb_defaults; VDDB_CONFIG_BAD=0; [ ! -f "$1" ] || vddb_read_config "$1"; }

# Secret store: make sure it exists with tight perms before writing to it.
_secret_ready() {
    _d="$(vddb_secret_dir)"
    mkdir -p "$_d" 2>/dev/null || return 1
    chmod 700 "$_d" 2>/dev/null
    echo "$_d"
}

# Replace a secret file with its rewritten temp copy: 0600 before it takes the
# real name; on failure the temp file is removed and the verb fails.
_install() {
    chmod 600 "$1" 2>/dev/null
    mv -f "$1" "$2" 2>/dev/null || { rm -f "$1"; die "install failed"; }
}

# One change of the lists at a time, over the start lock, given back on every way out. A save may have
# switched the store meanwhile, so the config is read again once the lock is held.
_lock() { vddb_lock || die "busy"; trap vddb_unlock EXIT; vddb_load_config; }

# --- config whitelist ------------------------------------------------------
# Only these keys may be written. Everything else from the UI is dropped.
VDDB_KEYS="ENABLED START_IN_BFU PORT LISTEN_LOOPBACK LISTEN_ALL LISTEN_IPV4 \
LISTEN_IPV6 LISTEN_ADDRESSES HIDE_IDENT IDENT_STRING PASSWORD_AUTH PUBKEY_AUTH \
MAX_AUTH_TRIES LOGIN_SHELL HOME_DIR EXTRA_ENV PASS_ENV IDLE_TIMEOUT KEEPALIVE \
ALLOW_LOCAL_FORWARD ALLOW_REMOTE_FORWARD GATEWAY_PORTS RECEIVE_WINDOW HOSTKEY_TYPE"

_is_key() { for _k in $VDDB_KEYS; do [ "$1" = "$_k" ] && return 0; done; return 1; }

# an authorized_keys line the server reads as a key (svr-authpubkey.c): not blank, no '#' after the leading
# blanks (a comment), and a line that starts with blanks carries an option list before its key: there the
# server takes the first word as the option list, so a bare key after blanks is skipped
_keyline() {
    _kl="${1#"${1%%[! 	]*}"}"
    case "$_kl" in ''|\#*) return 1 ;; esac
    [ "$_kl" = "$1" ] && return 0
    case "$_kl" in ssh-*|ecdsa-sha2-*|sk-*) return 1 ;; esac
    return 0
}

# single-quote a value so the config stays safe to `.` (source): ' -> '\''
# (the dot keeps the line ends at the end of a value, which a command substitution drops)
_sq() { _q="$(printf '%s.' "$1" | sed "s/'/'\\\\''/g")"; printf "'%s'" "${_q%.}"; }

# a KEY that came alone in the save ($_in): its value stays as it is and is not judged, the server goes on with its default
_kept() { case "
$_in
" in *"
$1
"*) return 0 ;; esac; return 1; }

# why the server would not run with what the save changes in the settings now loaded, as the user means it; nothing when
# it would
_refusal() {
    # a port the daemon cannot bind is refused here (empty = the 2222 default)
    _kept PORT || [ -z "$PORT" ] || { vddb_uint "$PORT" && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; } || { echo "bad PORT"; return; }
    # and so is every other number vddb_load_config would replace by its default (empty = the default)
    for _k in MAX_AUTH_TRIES IDLE_TIMEOUT KEEPALIVE RECEIVE_WINDOW; do
      ! _kept "$_k" || continue
      eval "_v=\$$_k"
      case "$_k:$_v" in
        *:) ;;
        RECEIVE_WINDOW:*[!0-9]*) echo "bad $_k"; return ;;
        RECEIVE_WINDOW:*) ;;
        *) { vddb_uint "$_v" && { [ "$_k" != MAX_AUTH_TRIES ] || [ "$_v" -gt 0 ]; }; } || { echo "bad $_k"; return; } ;;
      esac
    done
    # with HIDE_IDENT=1 (the default) an identity the server would not send (patch 0001's rule) is
    # refused here, also when only one of the two is changed; empty = the neutral SSH-2.0-ssh
    { _kept HIDE_IDENT && _kept IDENT_STRING; } || [ "$HIDE_IDENT" != 1 ] || [ -z "$IDENT_STRING" ] || vddb_ident_ok "$IDENT_STRING" || { echo "bad IDENT_STRING"; return; }
    # an entry without an address would open every interface
    _kept LISTEN_ADDRESSES || vddb_addresses >/dev/null || { echo "bad LISTEN_ADDRESSES"; return; }
    # a login shell no session could run is refused here (empty = the account's own shell)
    _kept LOGIN_SHELL || ! vddb_shell_unusable "$LOGIN_SHELL" || echo "bad LOGIN_SHELL"
}

case "$1" in
# ---------------------------------------------------------------- status ----
  status)
    _run=0; _pid="$(vddb_pid)"; [ -n "$_pid" ] && _run=1
    _mode=AFU; [ "$START_IN_BFU" = "1" ] && _mode=BFU
    _ce=0; vddb_ce_ready && _ce=1
    echo "running=$_run"
    echo "pid=${_pid:-}"
    echo "enabled=$ENABLED"
    echo "port=$PORT"
    echo "mode=$_mode"
    echo "ce_ready=$_ce"
    echo "abi=$VDDB_ABI"
    echo "secret_dir=$(vddb_secret_dir)"
    echo "password_auth=$PASSWORD_AUTH"
    echo "pubkey_auth=$PUBKEY_AUTH"
    # listen: while stopped the configured binds, else without those that are missing (all, when nobody can tell)
    if [ "$_run" = 1 ]; then
      # a server from before vddb_addresses can still hold an entry without an address on every interface: named until it ends
      _lo="$(tr '\0' '\n' 2>/dev/null < "/proc/$_pid/cmdline" | sed -n '/^-p$/{n;p;}' | grep -E '^(\[\])?:' | tr '\n' ',')"
      [ -z "$_lo" ] || LISTEN_ADDRESSES="${LISTEN_ADDRESSES:+$LISTEN_ADDRESSES,}${_lo%,}"
      _lm="$(vddb_missing_binds)" && _ln="$_lm" || _ln=
      _ln="$(vddb_listen_summary "$_ln")"
    else _lm=""; _ln="$(vddb_listen_summary)"; fi
    echo "listen_missing=$_lm"
    echo "version=$(grep '^version=' "$MODDIR/module.prop" 2>/dev/null | cut -d= -f2)"
    # one line: a hand-edited value may hold CR/LF
    echo "listen=$(printf '%s' "$_ln" | tr '\r\n' '  ')"
    # host-key fingerprint (informational; empty if not generated yet)
    _hk="$(vddb_hostkey_path)"
    if [ -s "$_hk" ]; then
      echo "hostkey_fp=$("$VDDB_KEYGEN" -y -f "$_hk" 2>/dev/null | grep -i fingerprint | sed 's/^[^:]*: *//')"
    else
      echo "hostkey_fp="
    fi
    # while stopped: the last 3 daemon.log lines on one line (" | "), they usually name why a
    # start failed; CRs dropped so the value stays one key=value line
    _ll=
    if [ "$_run" = 0 ]; then
      _nl='
'
      _t="$(tail -n 3 "$VDDB_LOG" 2>/dev/null | tr -d '\r')"
      while [ -n "$_t" ]; do
        case "$_t" in
          *"$_nl"*) _ll="$_ll${_t%%"$_nl"*} | "; _t="${_t#*"$_nl"}" ;;
          *) _ll="$_ll$_t"; _t= ;;
        esac
      done
    fi
    echo "last_log=$_ll"
    ;;
# ------------------------------------------------------------- get-config ----
  get-config)
    _as_written "$VDDB_CONFIG"
    [ "$VDDB_CONFIG_BAD" = 0 ] || printf 'CONFIG_BAD\t\n'
    for _k in $VDDB_KEYS; do
      eval "_v=\$$_k"
      printf '%s\t%s\n' "$_k" "$(b64 "$_v")"
    done
    ;;
# ------------------------------------------------------------- set-config ----
  set-config)
    _in="$(unb64)"
    # held from the read of the config to its replacement: no edit of another save falls in between, and no
    # start is half way through (it may be rolling this very file back)
    vddb_lock || die "busy"
    _as_written "$VDDB_CONFIG"
    _new="$VDDB_DATA/config.new.$$"
    mkdir -p "$VDDB_DATA" 2>/dev/null
    {
      echo "# VD Dropbear configuration, written by the WebUI. KEY='value'."
      # Read KEY=VALUE pairs (one per line) from the base64 stdin payload.
      printf '%s\n' "$_in" | while IFS= read -r _line || [ -n "$_line" ]; do
        _k=${_line%%=*}; _v=${_line#*=}
        _is_key "$_k" || continue
        case "$_line" in
          # strip any stray CR; a value sent never spans lines
          *=*) _v=$(printf '%s' "$_v" | tr -d '\r') ;;
          # kept as it is, lines included
          *) eval "_v=\$$_k" ;;
        esac
        printf '%s=%s\n' "$_k" "$(_sq "$_v")"
      done
    } 2>/dev/null > "$_new" || { rm -f "$_new"; die "write failed"; }
    # must contain at least one real key or we refuse to clobber the config
    grep -q '^[A-Z]' "$_new" || { rm -f "$_new"; die "no valid keys"; }
    # a file the shell cannot read has no values to keep
    [ "$VDDB_CONFIG_BAD" = 0 ] || ! printf '%s\n' "$_in" | grep -q '^[A-Z0-9_][A-Z0-9_]*$' || { rm -f "$_new"; die "config unreadable"; }
    # judged is what was changed, with what the config will hold: only one of two settings that belong together may be sent
    _bad="$(_as_written "$_new"; _refusal)"
    [ -z "$_bad" ] || { rm -f "$_new"; die "$_bad"; }
    chmod 600 "$_new" 2>/dev/null
    vddb_load_config   # for the move of the secrets: the store in use, also when the file could not be read
    vddb_install_config "$_new"; _rc=$?
    [ "$_rc" = 0 ] && rm -f "$VDDB_DATA/config.failed"   # a save replaces what a roll back had set aside
    vddb_unlock
    case "$_rc" in
      0) : ;;
      2) rm -f "$_new"; die "unlock the device first" ;;
      3) rm -f "$_new"; die "could not move the secrets" ;;
      *) rm -f "$_new"; die "install failed" ;;
    esac
    echo "ok"
    ;;
# ----------------------------------------------------- daemon lifecycle ----
  start|restart)
    vddb_start >/dev/null 2>&1
    case "$?" in
      0) : ;;
      2) [ "$1" = restart ] || die "disabled" ;;   # a restart with ENABLED=0 is how the UI switches it off
      3) die "previous settings restored" ;;
      *) die "start failed" ;;
    esac
    exec sh "$0" status
    ;;
  stop)    vddb_boot_retry_off; vddb_stop_all >/dev/null 2>&1; exec sh "$0" status ;;
# -------------------------------------------------------- authorized keys ----
  list-keys)
    _f="$(vddb_secret_dir)/authorized_keys"
    [ -f "$_f" ] || exit 0
    _i=0
    while IFS= read -r _line || [ -n "$_line" ]; do
      _i=$((_i+1))
      _keyline "$_line" || continue
      printf '%s\t%s\n' "$_i" "$(b64 "$_line")"
    done < "$_f"
    ;;
  add-key)
    _key="$(unb64)"
    # one key per line: a paste of several lines is refused whole, nothing is added (the command
    # substitution above already dropped a trailing newline)
    case "$_key" in *"
"*) die "one key per line" ;; esac
    # An optional restriction list before the key, as the server parses it (svr-authpubkeyoptions.c of
    # the shipped Dropbear): only the names it knows, comma-separated, in their canonical spelling. The
    # server ignores a line with any other option (from=, environment=, ...), so that key would not work.
    _o='(no-port-forwarding|no-agent-forwarding|no-X11-forwarding|no-pty|restrict|no-touch-required|verify-required|command="([^"\\]|\\.)*"|permitopen="[^" ]+:([0-9]+|[*])"|permitlisten="[0-9]+")'
    _rest="$(printf '%s' "$_key" | sed -E "s/^$_o(,$_o)* //")"
    case "$_rest" in
      ssh-ed25519\ *|ssh-rsa\ *|ecdsa-sha2-*\ *|sk-ssh-*\ *|sk-ecdsa-*\ *) : ;;
      *) case "$_key" in
           *\ ssh-ed25519\ *|*\ ssh-rsa\ *|*\ ecdsa-sha2-*\ *|*\ sk-ssh-*\ *|*\ sk-ecdsa-*\ *) die "unsupported key option" ;;
         esac
         die "not a public key" ;;
    esac
    if [ "$_rest" != "$_key" ]; then
      _opts="${_key%"$_rest"}"
      # The server finds the end of the option list first (svr-authpubkey.c): the first space or tab
      # outside quotes. Before patch 0006 every '"' flipped the quote state, an escaped \" in
      # command="..." too, and a server started before the update keeps that splitter until it is
      # restarted, so such lines are still refused here. Drop the "..." pairs from the left as that
      # splitter pairs them: a quote, space or tab left over ends its list early, and the server then
      # skips the whole line.
      _bare="$(printf '%s' "${_opts% }" | sed 's/"[^"]*"//g')"
      case "$_bare" in *\"*|*\ *|*"$(printf '\t')"*) die "unsupported key option" ;; esac
      [ "$(printf '%s' "$_opts" | grep -o 'command="' | wc -l)" -le 1 ] || die "unsupported key option"
      for _p in $(printf '%s' "$_opts" | grep -oE '(permitopen="[^"]*:|permitlisten=")[0-9]+"' | sed 's/.*[:"]\([0-9]*\)"$/\1/'); do
        { vddb_uint "$_p" && [ "$_p" -le 65535 ]; } || die "unsupported key option"
      done
    fi
    _blob="$(printf '%s' "$_rest" | cut -d' ' -f2)"
    [ -n "$_blob" ] || die "not a public key"
    # the blob is the key itself, base64 of SSH strings that start with the line's own key type: a
    # paste with broken base64 or another type's blob never authenticates. Decoded and encoded again it
    # must read the same (base64 -d of junk differs between toybox, busybox and GNU; the encoder's output
    # holds only base64 characters, so this also refuses any other character), and its leading whole
    # base64 groups must be those of <length><type>.
    _kt="${_rest%% *}"
    [ "$(printf '%s' "$_blob" | base64 -d 2>/dev/null | base64 2>/dev/null | tr -d '\n')" = "$_blob" ] || die "bad key data"
    _kp="$(printf "$(printf '\\000\\000\\000\\%03o' "${#_kt}")%s" "$_kt" | base64 2>/dev/null | tr -d '\n')"
    _kn=$(( (4 + ${#_kt}) / 3 * 4 ))
    [ "$(printf '%s' "$_blob" | cut -c1-"$_kn")" = "$(printf '%s' "$_kp" | cut -c1-"$_kn")" ] || die "bad key data"
    _lock
    _d="$(_secret_ready)" || die "secret dir"
    _f="$_d/authorized_keys"
    # the same line again is a no-op; the same key on another line is refused: the server takes the
    # first line that holds a key, so a second line (restricted or not) would never apply. Only lines
    # the server reads as keys count (_keyline; list-keys shows the same ones).
    _dup=
    if [ -f "$_f" ]; then
      while IFS= read -r _line || [ -n "$_line" ]; do
        _keyline "$_line" || continue
        [ "$_line" = "$_key" ] && { _dup=same; break; }
        case " $_line " in *" $_blob "*) _dup=blob ;; esac
      done < "$_f"
    fi
    [ "$_dup" = same ] && { echo "ok"; exit 0; }
    [ "$_dup" = blob ] && die "key already present (remove it first)"
    # written whole beside the list, then put in its place: a full disk leaves no half line. A last line
    # without a newline (a hand-edited file) gets one
    _tmp="$_f.tmp.$$"; _bad=
    {
      if [ -f "$_f" ]; then
        while IFS= read -r _line || [ -n "$_line" ]; do
          printf '%s\n' "$_line" || { _bad=1; break; }
        done < "$_f" || _bad=1
      fi
      [ -z "$_bad" ] && printf '%s\n' "$_key"
    } > "$_tmp" || { rm -f "$_tmp"; die "write failed"; }
    _install "$_tmp" "$_f"
    echo "ok"
    ;;
  del-key)
    _idx="$2"
    case "$_idx" in ''|*[!0-9]*) die "bad index" ;; esac
    # the line the page listed (base64): the file may have changed since list-keys numbered it (a hand
    # edit, or a second Remove before the list was read again), so line N goes only while it still reads so
    _chk= _want=
    if [ $# -ge 3 ]; then _chk=1; _want="$(if [ "$3" = - ]; then unb64; else printf '%s' "$3" | unb64; fi)"; fi
    _lock
    _f="$(vddb_secret_dir)/authorized_keys"
    [ -f "$_f" ] || die "no keys"
    # only a line list-keys shows (a key line) is removed: an index past the end, 0, or one that names a
    # blank or comment line is refused and nothing is written
    # _bad: a line that could not be written; the loop itself ends with the status of its last turn only
    _tmp="$_f.tmp.$$"; _i=0; _bad=; _hit=
    while IFS= read -r _line || [ -n "$_line" ]; do
      _i=$((_i+1))
      if [ "$_i" = "$_idx" ] && _keyline "$_line" && { [ -z "$_chk" ] || [ "$_line" = "$_want" ]; }; then
        _hit=1; continue
      fi
      printf '%s\n' "$_line" || { _bad=1; break; }
    done < "$_f" > "$_tmp" && [ -z "$_bad" ] || { rm -f "$_tmp"; die "write failed"; }
    [ -n "$_hit" ] || { rm -f "$_tmp"; [ -n "$_chk" ] && die "key list changed, reload"; die "no such key"; }
    _install "$_tmp" "$_f"
    echo "ok"
    ;;
# ----------------------------------------------------------- passwords ----
  list-pw)
    _f="$(vddb_secret_dir)/passwd"
    [ -f "$_f" ] || exit 0
    while IFS= read -r _line || [ -n "$_line" ]; do
      case "$_line" in ''|\#*) continue ;; esac
      printf '%s\n' "$(b64 "${_line%%:*}")"
    done < "$_f"
    ;;
  set-pw)
    _user="$2"
    case "$_user" in ''|*[!a-zA-Z0-9_]*) die "bad user" ;; esac
    ! printf '%s:\n' "$_user" | grep -qE "$VDDB_SYSTEM_PW" || die "no password login for system"
    _spec="$(unb64)"
    # Strict 4-field validation: pbkdf2-sha256$<iter>$<salthex>$<hashhex>. The per-field
    # charset checks (digits, hex) reject any embedded newline/CR or extra '$' field, so a
    # crafted spec cannot inject a second passwd line (e.g. a weak iter=1 account).
    case "$_spec" in pbkdf2-sha256\$*\$*\$*) : ;; *) die "bad hash spec" ;; esac
    _rest="${_spec#pbkdf2-sha256\$}"
    _iter="${_rest%%\$*}"; _rest="${_rest#*\$}"; _salt="${_rest%%\$*}"; _hash="${_rest#*\$}"
    case "$_iter" in ''|*[!0-9]*) die "bad hash spec" ;; esac
    case "$_salt" in ''|*[!0-9a-fA-F]*) die "bad hash spec" ;; esac
    case "$_hash" in ''|*[!0-9a-fA-F]*) die "bad hash spec" ;; esac
    _lock
    _d="$(_secret_ready)" || die "secret dir"
    _f="$_d/passwd"; _tmp="$_f.tmp.$$"; _bad=
    # drop any existing line for this user, then add the new one
    if [ -f "$_f" ]; then
      while IFS= read -r _line || [ -n "$_line" ]; do
        case "$_line" in "$_user":*) continue ;; esac
        printf '%s\n' "$_line" || { _bad=1; break; }
      done < "$_f" > "$_tmp" && [ -z "$_bad" ] || { rm -f "$_tmp"; die "write failed"; }
    else
      true > "$_tmp" || { rm -f "$_tmp"; die "write failed"; }
    fi
    printf '%s:%s\n' "$_user" "$_spec" >> "$_tmp" || { rm -f "$_tmp"; die "write failed"; }
    _install "$_tmp" "$_f"
    echo "ok"
    ;;
  del-pw)
    _user="$2"
    case "$_user" in ''|*[!a-zA-Z0-9_]*) die "bad user" ;; esac
    _lock
    _f="$(vddb_secret_dir)/passwd"; [ -f "$_f" ] || { echo "ok"; exit 0; }
    _tmp="$_f.tmp.$$"; _bad=
    while IFS= read -r _line || [ -n "$_line" ]; do
      case "$_line" in "$_user":*) continue ;; esac
      printf '%s\n' "$_line" || { _bad=1; break; }
    done < "$_f" > "$_tmp" && [ -z "$_bad" ] || { rm -f "$_tmp"; die "write failed"; }
    _install "$_tmp" "$_f"
    echo "ok"
    ;;
  *)
    die "unknown verb: ${1:-}"
    ;;
esac
