#!/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Tests of the start logic: the roll back, the boot retry, the lock, the log and the environment.
#
#  Copyright (C) 2026  VD171
#  SPDX-License-Identifier: Apache-2.0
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
# Usage: sh tools/rollback-test.sh    exit 0 = all passed, 1 = a failure
cd "$(dirname "$0")/.." || exit 2
fail=0
MODDIR=$PWD/module; getprop() { echo x86_64; }; . module/common/vddropbear.sh; T=$(mktemp -d) || exit 2; trap 'rm -rf "$T"' EXIT; VDDB_CONFIG=$T/new; VDDB_GOOD=$T/good
t() { # name | good | new | expected "pw pk lf rf gw tries all addr"
  printf "$2" | tr ' ' '\n' > $VDDB_GOOD; printf "$3" | tr ' ' '\n' > $VDDB_CONFIG; _vddb_merged_config > $T/m
  r=$(VDDB_CONFIG=$T/m; vddb_load_config; echo "$PASSWORD_AUTH $PUBKEY_AUTH $ALLOW_LOCAL_FORWARD $ALLOW_REMOTE_FORWARD $GATEWAY_PORTS $MAX_AUTH_TRIES $LISTEN_ALL ${LISTEN_ADDRESSES:--}"); [ "$r" = "$4" ] && echo "ok   $1" || echo "FAIL $1: [$r] want [$4]"; [ "$r" = "$4" ] || fail=1; }
W="LISTEN_ALL=1 LISTEN_LOOPBACK=0"; N="LISTEN_ALL=0 LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=203.0.113.9"
t "wide+key only, new: one address with password" "$W PASSWORD_AUTH=0 PUBKEY_AUTH=1" "$N PASSWORD_AUTH=1 PUBKEY_AUTH=1" "0 1 0 0 0 3 1 -"
t "key only, new password only: a way in is kept" "$W PASSWORD_AUTH=0 PUBKEY_AUTH=1" "$N PASSWORD_AUTH=1 PUBKEY_AUTH=0" "0 1 0 0 0 3 1 -"
t "password only, new key only: new choice kept" "$W PASSWORD_AUTH=1 PUBKEY_AUTH=0" "$N PASSWORD_AUTH=0 PUBKEY_AUTH=1" "0 1 0 0 0 3 1 -"
t "password just turned off stays off" "$W PASSWORD_AUTH=1 PUBKEY_AUTH=1" "$N PASSWORD_AUTH=0 PUBKEY_AUTH=1" "0 1 0 0 0 3 1 -"
t "both logins turned off stay off" "$W PASSWORD_AUTH=1 PUBKEY_AUTH=1" "$N PASSWORD_AUTH=0 PUBKEY_AUTH=0" "0 0 0 0 0 3 1 -"
t "forwarding needs both" "$W ALLOW_LOCAL_FORWARD=1 GATEWAY_PORTS=0" "$N ALLOW_LOCAL_FORWARD=1 ALLOW_REMOTE_FORWARD=1 GATEWAY_PORTS=1" "0 1 1 0 0 3 1 -"
t "fewest tries win" "$W MAX_AUTH_TRIES=2" "$N MAX_AUTH_TRIES=9" "0 1 0 0 0 2 1 -"
t "fewest tries win, other way" "$W MAX_AUTH_TRIES=9" "$N MAX_AUTH_TRIES=0" "0 1 0 0 0 3 1 -"
t "forwarding just turned off stays off" "$W ALLOW_LOCAL_FORWARD=1 ALLOW_REMOTE_FORWARD=1 GATEWAY_PORTS=1" "$N" "0 1 0 0 0 3 1 -"

ck() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: [$2] want [$3]"; fail=1; }; }
VDDB_STATE=$T; VDDB_DATA=$T; VDDB_BOOT_RETRY=$T/boot-retry; VDDB_LOG=$T/log; VDDB_LOCK=$T/lock; VDDB_PIDFILE=$T/pid

# The listener is told apart by its sockets: an address of LISTEN_ADDRESSES it does not hold is named.
P=$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')
python3 -c 'import socket,sys,time;s=socket.socket();s.bind(("127.0.0.1",int(sys.argv[1])));s.listen();time.sleep(30)' "$P" & LP=$!
i=0; while [ $i -lt 50 ] && ! grep -q ":$(printf %04X "$P") .* 0A " /proc/net/tcp; do sleep 0.1; i=$((i+1)); done
echo $LP > $VDDB_PIDFILE; VDDB_PROC=$(cat /proc/$LP/comm); PORT=$P
LISTEN_ADDRESSES="127.0.0.1,203.0.113.9:$P,[fd00::1]:$P"; ck "an address the listener does not hold is named" "$(vddb_missing_binds)" "203.0.113.9:$P"
LISTEN_ADDRESSES="127.0.0.1:$P"; ck "every address held: nothing is missing" "$(vddb_missing_binds)" ""
# a config is recorded as good only when nothing is missing
echo x > $VDDB_CONFIG; rm -f $VDDB_GOOD; LISTEN_ADDRESSES="203.0.113.9"; _vddb_settle good; ck "a partial start is not recorded as good" "$([ -e $VDDB_GOOD ] && echo yes || echo no) $VDDB_MISSING" "no 203.0.113.9:$P"
LISTEN_ADDRESSES=""; _vddb_settle good; ck "a complete start is recorded as good" "$([ -e $VDDB_GOOD ] && echo yes || echo no)" yes
kill $LP 2>/dev/null; rm -f $VDDB_PIDFILE; VDDB_PROC=vddropbear

# The daemon's arguments are fixed before its environment: EXTRA_ENV reaches neither the settings nor the login policy.
printf '#!/bin/sh\nshift 2\necho "$*" > "%s/args"\nenv > "%s/env"\n' $T $T > $T/tb; chmod +x $T/tb
( VDDB_TOYBOX=$T/tb; vddb_escape_freezer() { :; }; vddb_authkeys_link() { echo "$1"; }; vddb_hostkey_path() { echo /hk; }; vddb_secret_dir() { echo /sec; }
  vddb_defaults; PORT=2222; EXTRA_ENV='PORT=42299;PASSWORD_AUTH=1;LISTEN_ALL=1;DROPBEAR_PASSWD_FILE=/evil;IFS=x;1BAD=1;FOO=bar'
  vddb_spawn; wait; echo "$PORT $PASSWORD_AUTH $LISTEN_ALL" > $T/parent )
ck "EXTRA_ENV does not change the arguments" "$(grep -c -- '-p 127.0.0.1:2222 .*-s' $T/args) $(grep -c '0.0.0.0\|42299' $T/args)" "1 0"
ck "EXTRA_ENV does not change the settings of the caller" "$(cat $T/parent)" "2222 0 0"
ck "EXTRA_ENV reaches the daemon, minus the login policy" "$(grep -c '^FOO=bar$' $T/env) $(grep '^DROPBEAR_PASSWD_FILE=' $T/env)" "1 DROPBEAR_PASSWD_FILE=/sec/passwd"
( vddb_authkeys_link() { echo "$1"; }; vddb_secret_dir() { echo /sec; }; vddb_defaults; readonly RO_NAME=1; EXTRA_ENV='RO_NAME=2;AFTER=ok'; vddb_export_env 2>/dev/null; echo "alive $AFTER" > $T/ro )
ck "a read-only name in EXTRA_ENV does not end the shell" "$(cat $T/ro 2>/dev/null)" "alive ok"

# A config with a syntax error does not end the shell, and nothing is started from it.
printf 'PORT=1\nif then (\n' > $T/bad; ck "a config with a syntax error is refused" "$(VDDB_CONFIG=$T/bad; vddb_load_config; echo "alive $VDDB_CONFIG_BAD $PORT")" "alive 1 2222"

# The log keeps its newest part and whole lines, and is never replaced by an empty copy.
i=0; while [ $i -lt 13000 ]; do echo "line $i $(printf '%090d' 0)"; i=$((i+1)); done > $VDDB_LOG; vddb_trim_log
ck "the log is cut back to whole lines" "$([ "$(wc -c < $VDDB_LOG)" -le 262144 ] && echo small) $(head -1 $VDDB_LOG | cut -c1-5) $(tail -1 $VDDB_LOG | cut -d' ' -f2)" "small line  12999"
i=0; while [ $i -lt 13000 ]; do echo "line $i $(printf '%090d' 0)"; i=$((i+1)); done > $VDDB_LOG; ( sed() { :; }; vddb_trim_log ); ck "a cut that produced nothing leaves the log alone" "$([ "$(wc -c < $VDDB_LOG)" -gt 1000000 ] && echo kept)" kept

# One start or stop at a time, and a holder that died does not hold for ever.
mkdir $VDDB_LOCK; echo 999999999 > $VDDB_LOCK/pid; vddb_lock; ck "the lock of a dead holder is taken over" "$?" 0; vddb_unlock; ck "the lock is released" "$([ -e $VDDB_LOCK ] && echo held || echo free)" free

# The retry of a start at boot. _vddb_start follows a script: 0 1 2 3 = its result, m = up without one address.
# (a loop that would never end is cut after 40 waits and reported)
sleep() { [ -z "$HOOK" ] || { h=$HOOK; HOOK=; eval "$h"; }; z=$(($(cat $T/z) + 1)); echo $z > $T/z; [ $z -lt 40 ] || { echo runaway > $T/n; rm -f "$VDDB_BOOT_RETRY"; exit 0; }; }
vddb_is_running() { [ -e $T/up ]; }; vddb_missing_binds() { cat $T/miss 2>/dev/null; }; _vddb_addr_present() { [ -e $T/present ]; }
_vddb_start() { n=$(cat $T/n); echo $((n + 1)) > $T/n; set -- $SEQ; shift "$n"; VDDB_MISSING=; rm -f $T/up $T/miss
  case "$1" in m) touch $T/up; echo 203.0.113.9:1 > $T/miss; VDDB_MISSING=203.0.113.9:1; return 0 ;; 0|3) touch $T/up ;; esac; return "${1:-0}"; }
b() { # name | results in turn | what happens during the first wait | starts expected | waits expected
  SEQ=$2; HOOK=$3; echo 0 > $T/n; echo 0 > $T/z; rm -f $T/up $T/miss $T/present $VDDB_BOOT_RETRY; vddb_boot_start; wait
  ck "$1" "$(cat $T/n) $([ -e "$VDDB_BOOT_RETRY" ] && echo marker || echo clean) $([ -e $VDDB_LOCK ] && echo held || echo free)${5:+ $(cat $T/z) waits}" "$4 clean free${5:+ $5 waits}"; }
b "boot: a start that works is not repeated" "0" "" 1
b "boot: a disabled daemon is not retried" "2" "" 1
b "boot: retried until it starts" "1 1 1 0" "" 4
b "boot: a start with the previous settings ends the retry" "1 3" "" 2
b "boot: a stop by hand ends the retry" "1 0" 'vddb_boot_retry_off' 1
b "boot: a start by hand that fails leaves the retry running" "1 1 0" 'vddb_start' 3
b "boot: a daemon someone else brought up is left alone" "1 0" 'touch $T/up' 1
b "boot: up without one address, bound once the address exists" "m 0" 'HOOK="touch \$T/present"' 2 2
echo stale > $VDDB_BOOT_RETRY; SEQ=0; echo 0 > $T/n; echo 0 > $T/z; vddb_boot_start; ck "boot: a marker left by an earlier boot is cleared" "$([ -e $VDDB_BOOT_RETRY ] && echo marker || echo clean)" clean

# Who may end the retry: Stop does, a start does not. And the boot path uses the retry.
ck "service.sh starts through the boot retry" "$(grep -c 'vddb_boot_start' module/service.sh) $(grep -c '^ *vddb_start' module/service.sh)" "2 0"
ck "Stop ends the retry, Start and the Action button do not" "$(grep -c 'stop).*vddb_boot_retry_off; vddb_stop_all' module/common/vddb-webui.sh) $(grep -v 'stop)' module/common/vddb-webui.sh module/action.sh | grep -c vddb_boot_retry_off)" "1 0"
exit $fail
