
# fork: VDLU feed and key on every flash (appended to customize.sh by .forgejo/module-ci.conf build())
# The shipped vdlu/config.default names the only feed and signing key this zip trusts, and a flash
# installs a whole tree: an existing VDLU config (an earlier install, or another build's feed and
# key) gets source= and key_id= from config.default and profile=hardened, loses tools_source= and
# pubkey_dir=, and keeps its other keys; any pending flashless transaction, a curl adopted by an
# earlier install (tools/) and current.json are dropped, current.json restarting from this zip's
# signed baseline.json when it has one. blobs/ is kept (every blob is hash-checked before use).
VDLU_DIR="${VDDB_ROOT:-}/data/adb/vddropbear/vdlu"
if [ -f "$VDLU_DIR/config" ] && [ -f "$MODPATH/vdlu/config.default" ]; then
    _src=$(sed -n 's/^source=//p' "$MODPATH/vdlu/config.default" | head -n 1)
    _kid=$(sed -n 's/^key_id=//p' "$MODPATH/vdlu/config.default" | head -n 1)
    { grep -v -E '^[[:space:]]*(source|key_id|profile|tools_source|pubkey_dir)[[:space:]]*=' "$VDLU_DIR/config"
      echo "source=$_src"
      [ -z "$_kid" ] || echo "key_id=$_kid"
      echo "profile=hardened"
    } > "$VDLU_DIR/config.new" && mv -f "$VDLU_DIR/config.new" "$VDLU_DIR/config"
    rm -rf "$VDLU_DIR/target.json" "$VDLU_DIR/plan.tsv" "$VDLU_DIR/plan.del" "$VDLU_DIR/journal.json" \
        "$VDLU_DIR/cancel" "$VDLU_DIR/staged" "$VDLU_DIR/.work" "$VDLU_DIR/tools" "$VDLU_DIR/current.json"
    [ ! -f "$MODPATH/vdlu/baseline.json" ] || cp -f "$MODPATH/vdlu/baseline.json" "$VDLU_DIR/current.json"
    ui_print "- VDLU updater: feed $_src"
fi

# fork: Dropbear takes a login only for an account whose shell /etc/shells lists, and with no such file
# only /bin/sh and /bin/csh. Android 7-10 give every account the shell /system/bin/sh (Android 11 on:
# /bin/sh), so where those releases have no /etc/shells every login is refused: on them a flash adds
# one (system overlay) naming the shells bionic gives, after the lines of an /etc/shells already there.
_api=${API:-$(getprop ro.build.version.sdk 2>/dev/null)}
case "$_api" in ''|*[!0-9]*) _api=30 ;; esac
if [ "$_api" -lt 30 ]; then
    mkdir -p "$MODPATH/system/etc"
    { cat "${VDDB_ROOT:-}/system/etc/shells" 2>/dev/null; printf '%s\n' /system/bin/sh /vendor/bin/sh /bin/sh; } \
        | awk 'NF && !seen[$0]++' > "$MODPATH/system/etc/shells"
    set_perm "$MODPATH/system/etc/shells" 0 0 0644
    ui_print "- Android API $_api: /etc/shells added for Dropbear's login check"
fi
