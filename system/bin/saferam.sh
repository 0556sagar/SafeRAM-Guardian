#!/system/bin/sh
MODDIR=${0%/*}/../..
CONFIG="$MODDIR/config/settings.conf"
LOG="$MODDIR/saferam.log"
LOCK="/data/local/tmp/saferam_guardian.lock"

[ -r "$CONFIG" ] && . "$CONFIG"
MIN_AVAILABLE_MB=${MIN_AVAILABLE_MB:-512}
MIN_AVAILABLE_PERCENT=${MIN_AVAILABLE_PERCENT:-10}
RECLAIM_COOLDOWN=${RECLAIM_COOLDOWN:-900}
LOG_ENABLED=${LOG_ENABLED:-1}

log_msg() {
    [ "$LOG_ENABLED" = "1" ] || return 0
    mkdir -p "$(dirname "$LOG")" 2>/dev/null
    echo "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null) $*" >> "$LOG"
    if [ -f "$LOG" ] && [ "$(wc -c < "$LOG" 2>/dev/null)" -gt 65536 ]; then
        tail -n 200 "$LOG" > "$LOG.tmp" 2>/dev/null && mv "$LOG.tmp" "$LOG"
    fi
}

read_mem_kb() {
    awk -v key="$1" '$1 == key ":" {print $2; exit}' /proc/meminfo 2>/dev/null
}

status() {
    TOTAL=$(read_mem_kb MemTotal)
    AVAIL=$(read_mem_kb MemAvailable)
    [ -n "$TOTAL" ] || TOTAL=0
    [ -n "$AVAIL" ] || AVAIL=0
    if [ "$TOTAL" -gt 0 ]; then PCT=$((AVAIL * 100 / TOTAL)); else PCT=0; fi
    echo "SafeRAM Guardian v1.0.1"
    echo "MemAvailable: $((AVAIL / 1024)) MiB / $((TOTAL / 1024)) MiB (${PCT}%)"
    echo "Mode: conservative; reclaim allowed only with display confirmed off"
    echo "Action: clean page-cache reclaim only; no process killing"
}

# Return success only when the display is positively confirmed OFF.
# Unknown/unparseable display state is treated as unsafe and skipped.
display_confirmed_off() {
    command -v dumpsys >/dev/null 2>&1 || return 1
    POWER="$(dumpsys power 2>/dev/null)"
    [ -n "$POWER" ] || return 1
    echo "$POWER" | grep -qE 'mWakefulness=Asleep|mWakefulness=Dozing' || return 1
    echo "$POWER" | grep -qE 'Display Power: state=OFF|mDisplayPowerRequest=\{.*policy=OFF' || return 1
    return 0
}

do_check() {
    TOTAL=$(read_mem_kb MemTotal)
    AVAIL=$(read_mem_kb MemAvailable)
    [ -n "$TOTAL" ] && [ -n "$AVAIL" ] || { log_msg "SKIP: meminfo unavailable"; return 0; }
    [ "$TOTAL" -gt 0 ] || { log_msg "SKIP: invalid total memory"; return 0; }

    PCT=$((AVAIL * 100 / TOTAL))
    THRESHOLD_KB=$((MIN_AVAILABLE_MB * 1024))
    PERCENT_KB=$((TOTAL * MIN_AVAILABLE_PERCENT / 100))
    [ "$PERCENT_KB" -gt "$THRESHOLD_KB" ] && THRESHOLD_KB=$PERCENT_KB

    if [ "$AVAIL" -ge "$THRESHOLD_KB" ]; then
        log_msg "OK: available=$((AVAIL/1024))MiB (${PCT}%), no pressure"
        return 0
    fi

    if ! display_confirmed_off; then
        log_msg "SKIP: display is on or its off state cannot be confirmed"
        return 0
    fi

    NOW=$(date +%s 2>/dev/null)
    [ -n "$NOW" ] || NOW=0
    LAST=0
    [ -f "$MODDIR/last_reclaim" ] && LAST=$(cat "$MODDIR/last_reclaim" 2>/dev/null)
    case "$LAST" in ''|*[!0-9]*) LAST=0 ;; esac
    if [ "$NOW" -gt 0 ] && [ "$LAST" -gt 0 ] && [ $((NOW - LAST)) -lt "$RECLAIM_COOLDOWN" ]; then
        log_msg "SKIP: reclaim cooldown active"
        return 0
    fi

    if [ -w /proc/sys/vm/drop_caches ]; then
        if echo 1 > /proc/sys/vm/drop_caches 2>/dev/null; then
            [ "$NOW" -gt 0 ] && echo "$NOW" > "$MODDIR/last_reclaim"
            log_msg "RECLAIM: clean page-cache request; available-before=$((AVAIL/1024))MiB (${PCT}%)"
        else
            log_msg "SKIP: kernel rejected page-cache reclaim"
        fi
    else
        log_msg "SKIP: drop_caches unavailable or not writable"
    fi
}

case "$1" in
    status) status ;;
    check|"")
        if mkdir "$LOCK" 2>/dev/null; then
            do_check
            rmdir "$LOCK" 2>/dev/null
        fi
        ;;
    *) echo "Usage: saferam.sh [check|status]"; exit 1 ;;
esac
exit 0
