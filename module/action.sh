#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Manager "Action" button: start the daemon if stopped, report if already running.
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
# Never reads stdin (the KSU manager keeps it open and would hang here), and
# the daemon is spawned in its own session so the manager's action tree drains.

exec 0</dev/null
umask 022
# Magisk runs this as `cd <module dir> && sh ./action.sh`; a link to a tool (made when there is no room for a copy) needs the full path
MODDIR=$(cd "${0%/*}" && pwd)
. "$MODDIR/common/vddropbear.sh"

vddb_load_config

# Port and binds come from the daemon's own arguments (-p addr:port): the config may have been edited
# since it was started. The config is the fallback when they cannot be read. One the daemon does not hold is named
# only as missing.
_report() {
    _pid="$(vddb_pid)" _ports="" _listen="" _binds=""
    for _f in "${VDDB_ROOT:-}/proc/$_pid/cmdline" "/proc/$_pid/cmdline"; do
        [ -z "$_binds" ] && [ -r "$_f" ] || continue
        _binds="$(tr '\0' '\n' 2>/dev/null < "$_f" | sed -n '/^-p$/{n;p;}')"
    done
    _miss="$(LISTEN_ADDRESSES="${_binds:-$LISTEN_ADDRESSES}"; vddb_missing_binds)" || _miss=""
    set -f   # an IPv6 bind holds [ ]
    for _b in $_binds; do
        case ",$_miss," in *",$_b,"*) continue ;; esac
        _listen="${_listen:+$_listen, }$_b"
        case ", $_ports, " in *", ${_b##*:}, "*) ;; *) _ports="${_ports:+$_ports, }${_b##*:}" ;; esac
    done
    set +f
    [ -z "$_miss" ] || echo "It could not listen on $_miss: that address is not on the device right now."
    echo "  pid    : $_pid"
    echo "  port   : ${_ports:-$PORT}"
    echo "  listen : ${_listen:-$(vddb_listen_summary "$_miss")}"
    echo "  mode   : $([ "$START_IN_BFU" = 1 ] && echo 'BFU (secrets on DE storage)' || echo 'AFU (secrets on CE storage)')"
    # the host-key fingerprint, to compare with the one an SSH client shows at its first connection
    _fp="$("$VDDB_KEYGEN" -y -f "$(vddb_hostkey_path)" 2>/dev/null | grep -i fingerprint | sed 's/^[^:]*: *//')"
    echo "  hostkey: ${_fp:--}"
}

# The Action button only STARTS a stopped daemon. If it is already up, report it and leave it as it
# is, also when the config was switched off since. (A restart, from the WebUI, replaces the listener
# only and keeps open SSH sessions: see vddb_stop.)
if vddb_is_running; then
    echo "VD Dropbear is already running."
    [ "$ENABLED" = "1" ] || echo "It is disabled in the config (ENABLED=0): a restart stops it, the next boot does not start it."
    _report
    exit 0
fi

# A daemon switched off in the config is an intentional state, not a failure.
if [ "$ENABLED" != "1" ]; then
    echo "VD Dropbear is disabled in the config (ENABLED=0). Nothing to launch."
    exit 0
fi

echo "VD Dropbear: starting the daemon..."
# Another start can be on its way (boot, WebUI): look again once the lock is held, and leave its listener alone.
vddb_lock
vddb_load_config
if vddb_is_running; then _rc=0; else _vddb_start; _rc=$?; fi
vddb_unlock
case "$_rc" in
    0|3)
        [ "$_rc" = 3 ] && echo "The new port or addresses could not start: listening on the previous ones again."
        echo "VD Dropbear is running."
        _report
        exit 0 ;;
esac

echo "FAILED: the daemon did not come up within the grace window."
echo "  see the log: $VDDB_LOG"
# the reason is usually in the last log lines (no host key, the server's own error)
_tail="$(tail -n 5 "$VDDB_LOG" 2>/dev/null | tr -d '\r')"
[ -n "$_tail" ] && { echo "  last log lines:"; printf '%s\n' "$_tail" | sed 's/^/    /'; }
exit 1
