#!/system/bin/sh
MODDIR=${0%/*}
N=0
while [ "$N" -lt 60 ]; do [ "$(getprop sys.boot_completed 2>/dev/null)" = 1 ] && break; sleep 5; N=$((N+1)); done
[ "$(getprop sys.boot_completed 2>/dev/null)" = 1 ] || exit 0
( sleep 45; while true; do "$MODDIR/system/bin/saferam.sh" check; . "$MODDIR/config/settings.conf" 2>/dev/null; I=${CHECK_INTERVAL:-30}; case "$I" in ''|*[!0-9]*) I=30;; esac; [ "$I" -lt 15 ] && I=15; [ "$I" -gt 300 ] && I=300; sleep "$I"; done ) >/dev/null 2>&1 &
exit 0
