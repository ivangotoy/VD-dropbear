#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Install-time setup (sourced by the KSU/APatch/Magisk module installer).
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
SKIPUNZIP=0

VER=$(grep_prop version "$MODPATH/module.prop")
ui_print " "
ui_print "  VD Dropbear $VER"
ui_print " "
ui_print "  ********************* WARNING *********************"
ui_print "   A login defaults to a ROOT shell (every key login)."
ui_print "   Prefer keys over passwords. Keep the port off the"
ui_print "   public Internet. Configure it from the WebUI."
ui_print "  **************************************************"
ui_print " "

# Magisk does not look at the exit status of its unzip, which stops at the first damaged entry or failed write.
# What comes after it is missing together with its .sha256, and the gate itself may be cut short: unpack again, and look.
if [ -n "${ZIPFILE:-}" ] && ! unzip -o "$ZIPFILE" -x 'META-INF/*' -d "$MODPATH" >/dev/null; then
    abort "! The zip does not unpack (damaged, or storage full?). Flash aborted, re-download the zip."
fi

# Flash-time integrity gate: verify every shipped file against its
# .sha256 companion and ABORT on a mismatch (a corrupted or truncated download),
# before any install side-effect. Skips cleanly if the env has no `sha256sum -c`.
[ -f "$MODPATH/.vd/sha256-gate.sh" ] || abort "! The integrity gate is missing from this zip (cut short?). Flash aborted, re-download the zip."
. "$MODPATH/.vd/sha256-gate.sh"

# Executable bits on the shipped binaries and scripts.
set_perm_recursive "$MODPATH/bin" 0 0 0755 0755
set_perm "$MODPATH/service.sh"            0 0 0755
set_perm "$MODPATH/action.sh"             0 0 0755
set_perm "$MODPATH/common/vddropbear.sh"  0 0 0755
set_perm "$MODPATH/vdlu/update.sh"        0 0 0755
set_perm "$MODPATH/vdlu/vdlu-verify"      0 0 0755
[ -d "$MODPATH/vdlu/verify" ] && find "$MODPATH/vdlu/verify" -name ed25519-mini -exec chmod 0755 {} + 2>/dev/null

# Persistent data dir (lives outside the module so it survives updates/removal).
VDDB_DATA="${VDDB_ROOT:-}/data/adb/vddropbear"
mkdir -p "$VDDB_DATA/state" 2>/dev/null
if [ ! -f "$VDDB_DATA/config" ]; then
    cp "$MODPATH/common/config.default" "$VDDB_DATA/config"
    ui_print "- Default config written to $VDDB_DATA/config"
else
    ui_print "- Existing config kept ($VDDB_DATA/config)"
fi
chmod 700 "$VDDB_DATA" 2>/dev/null
chmod 600 "$VDDB_DATA/config" 2>/dev/null

# VDLU flashless updater: seed its config once (lives in Tier-2, survives updates/removal).
VDLU_DIR="$VDDB_DATA/vdlu"
mkdir -p "$VDLU_DIR" 2>/dev/null
if [ ! -f "$VDLU_DIR/config" ]; then
    cp "$MODPATH/vdlu/config.default" "$VDLU_DIR/config" 2>/dev/null
    ui_print "- VDLU updater seeded ($VDLU_DIR/config)"
fi

ui_print "- Done. Reboot, then open the WebUI to set the port and your keys."
