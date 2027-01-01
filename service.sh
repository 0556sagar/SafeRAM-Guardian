#!/system/bin/sh
MODDIR=${0%/*}
COUNT=0
while [ "$COUNT" -lt 60 ]; do
    [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ] && break
    sleep 5
    COUNT=$((COUNT + 1))
done
(
    sleep 30
    while true; do
        "$MODDIR/system/bin/saferam.sh" check
        . "$MODDIR/config/settings.conf" 2>/dev/null
        INTERVAL=${CHECK_INTERVAL:-300}
        case "$INTERVAL" in ''|*[!0-9]*) INTERVAL=300 ;; esac
        [ "$INTERVAL" -lt 60 ] && INTERVAL=60
        sleep "$INTERVAL"
    done
) >/dev/null 2>&1 &
exit 0
