#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Boot entry point (run by the module system at late_start).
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
# Starts exactly one daemon, honouring the BFU/AFU start policy.

umask 022
MODDIR=${0%/*}
. "$MODDIR/common/vddropbear.sh"

# Older versions created files here with the umask 0 of the manager: close them.
find "$MODDIR" "$VDDB_DATA" \( -type f -o -type d \) -perm /022 -exec chmod go-w {} + 2>/dev/null

# First boot: materialise the persistent, editable config from the shipped default.
if [ ! -f "$VDDB_CONFIG" ]; then
    mkdir -p "$VDDB_DATA" 2>/dev/null
    cp "$MODDIR/common/config.default" "$VDDB_CONFIG" 2>/dev/null
fi
chmod 600 "$VDDB_CONFIG" 2>/dev/null

vddb_load_config

# VDLU flashless updater: detached session + backgrounded so it can never stall boot
# or race the daemon start below. Runs before the ENABLED gate (a disabled daemon still
# gets updates), no-ops without a feed, and swaps nothing the running daemon holds open.
VDLU_DIR="$VDDB_DATA/vdlu"
if [ -f "$MODDIR/vdlu/update.sh" ]; then
    mkdir -p "$VDLU_DIR" 2>/dev/null
    [ -f "$VDLU_DIR/config" ] || cp -f "$MODDIR/vdlu/config.default" "$VDLU_DIR/config" 2>/dev/null
    # The config is created once: a key added to the default later never reaches an older
    # install, and an earlier WebUI could rewrite the file with only the key it touched. Put
    # back what the engine needs to update at all. fork: the values come from the config.default
    # of the flashed zip, which names this build's own feed. A value already there is never
    # changed, not even an empty one, and the auto_ switches are the user's choice.
    [ -n "$(tail -c 1 "$VDLU_DIR/config" 2>/dev/null)" ] && echo >> "$VDLU_DIR/config"
    for _k in source channel boot_retry_minutes; do
        grep -q "^$_k=" "$VDLU_DIR/config" 2>/dev/null && continue
        _kv="$(grep "^$_k=" "$MODDIR/vdlu/config.default" 2>/dev/null | head -n 1)"
        [ -n "$_kv" ] && echo "$_kv" >> "$VDLU_DIR/config" 2>/dev/null
    done
    # auto_on_reboot=0 only stops the search for updates. One already prepared (sepolicy.rule
    # needs a reboot) is always finished, or it would wait forever. A failed one waits for the user.
    if grep '"reboot_pending":true' "$VDLU_DIR/journal.json" 2>/dev/null | grep -qv '"state":"ERROR"' \
       || grep -q '^auto_on_reboot=1' "$VDLU_DIR/config" 2>/dev/null; then
        (
            export VDLU_DIR MODULE_DIR="$MODDIR" MODID="$VDDB_NAME"
            export PATH="$VDDB_BIN_DIR:/system/bin:/system/xbin:$PATH"
            "$VDDB_TOYBOX" setsid sh "$MODDIR/vdlu/update.sh" boot >>"$VDLU_DIR/boot.log" 2>&1
        ) </dev/null >/dev/null 2>&1 &
    fi
fi

[ "$ENABLED" = "1" ] || exit 0

if [ "$START_IN_BFU" = "1" ]; then
    # Secrets live on device-encrypted storage, readable now.
    vddb_boot_start
else
    # AFU only: wait (in the background, so we never stall boot) for the user's
    # credential-encrypted storage to unlock, then start with CE secrets.
    (
        # No upper limit: a device left locked for hours must still get its daemon.
        # Check less often after the first minutes. The wait is logged, so the WebUI status and
        # the Action output can say why the server is not running.
        vddb_ce_ready || vddb_log "AFU: waiting for the first unlock before starting"
        i=0; step=1
        while ! vddb_ce_ready; do
            sleep "$step"
            i=$((i + 1)); [ "$i" -ge 300 ] && step=5
        done
        vddb_boot_start
    ) &
fi
