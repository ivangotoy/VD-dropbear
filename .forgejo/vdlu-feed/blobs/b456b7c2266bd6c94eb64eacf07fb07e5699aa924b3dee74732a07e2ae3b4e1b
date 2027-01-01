#!/system/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Uninstall hook: stop the running daemon.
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
#
# The persistent config and the secret stores are intentionally LEFT in place so
# a reinstall keeps your settings and keys. To wipe them completely, remove by hand:
#   rm -rf /data/adb/vddropbear /data/misc_ce/0/vddropbear
pkill -x vddropbear 2>/dev/null
rm -rf "${VDDB_ROOT:-}/dev/vddropbear" 2>/dev/null   # tmpfs authorized_keys shim (gone on reboot anyway)
# State that only describes this install goes too: the log, the pid file, the retry marker.
rm -rf "${VDDB_ROOT:-}/data/adb/vddropbear/state" 2>/dev/null
# The copies of the module's own file-transfer tools.
rm -rf "${VDDB_ROOT:-}/data/adb/vddropbear/bin" 2>/dev/null

VDLU_DIR=/data/adb/vddropbear/vdlu
# >>> vdlu-uninstall >>>  (uninstall-lint: byte-identical to the canonical uninstall.sh)
# The update state belongs to this install, not to the user. Left behind, it keeps the rollback copies and the
# download cache on the device for good and hands a later install a transaction that is not its own. `config`
# holds the user's choices and stays.
# A state dir that is a link is left alone: what it points to is not this module's to empty.
case "${VDLU_DIR:-}" in
  /data/adb/?*/vdlu)
    if [ -d "$VDLU_DIR" ] && [ ! -L "$VDLU_DIR" ]; then
      for _v in "$VDLU_DIR"/* "$VDLU_DIR"/.[!.]* "$VDLU_DIR"/..?*; do
        [ -e "$_v" ] || [ -L "$_v" ] || continue
        [ "${_v##*/}" = config ] || rm -rf "$_v"
      done
    fi ;;
esac
# <<< vdlu-uninstall <<<
exit 0
