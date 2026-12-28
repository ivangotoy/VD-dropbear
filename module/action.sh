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
MODDIR=${0%/*}
. "$MODDIR/common/vddropbear.sh"

vddb_load_config

_report() {
    echo "  pid    : $(vddb_pid)"
    echo "  port   : $PORT"
    echo "  listen : $(vddb_listen_summary)"
    echo "  mode   : $([ "$START_IN_BFU" = 1 ] && echo 'BFU (secrets on DE storage)' || echo 'AFU (secrets on CE storage)')"
    # the host-key fingerprint, to compare with the one an SSH client shows at its first connection
    _fp="$("$VDDB_KEYGEN" -y -f "$(vddb_hostkey_path)" 2>/dev/null | grep -i fingerprint | sed 's/^[^:]*: *//')"
    echo "  hostkey: ${_fp:--}"
}

# A daemon switched off in the config is an intentional state, not a failure.
if [ "$ENABLED" != "1" ]; then
    echo "VD Dropbear is disabled in the config (ENABLED=0). Nothing to launch."
    exit 0
fi

# The Action button only STARTS a stopped daemon. If it is already up, report it and
# leave it running: a restart here would drop every open SSH session.
if vddb_is_running; then
    echo "VD Dropbear is already running."
    _report
    exit 0
fi

echo "VD Dropbear: starting the daemon..."
vddb_start

# The daemon starts in its own session, so it may take a moment to appear in the
# process table. Poll a short, bounded window instead of racing the first check:
# a premature check used to report FAILED while the daemon was still coming up.
_i=0
while [ "$_i" -lt 25 ] && ! vddb_is_running; do
    _i=$((_i + 1))
    "$VDDB_TOYBOX" sleep 0.2 2>/dev/null
done

if vddb_is_running; then
    echo "VD Dropbear is running."
    _report
    exit 0
fi

echo "FAILED: the daemon did not come up within the grace window."
echo "  see the log: $VDDB_LOG"
# the reason is usually in the last log lines (no host key, the server's own error)
_tail="$(tail -n 5 "$VDDB_LOG" 2>/dev/null | tr -d '\r')"
[ -n "$_tail" ] && { echo "  last log lines:"; printf '%s\n' "$_tail" | sed 's/^/    /'; }
exit 1
