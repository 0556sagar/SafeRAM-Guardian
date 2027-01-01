#!/system/bin/sh
MODDIR=$(CDPATH= cd -- "$(dirname "$0")/../.." 2>/dev/null && pwd)
CONFIG="$MODDIR/config/settings.conf"
APPS="$MODDIR/config/selected-apps.txt"
LOG="$MODDIR/saferam.log"
LOCK="/data/local/tmp/saferam_guardian.lock"
[ -r "$CONFIG" ] && . "$CONFIG"
TARGET_AVAILABLE_MB=${TARGET_AVAILABLE_MB:-2048}
MODE=${MODE:-smart}
GAME_PACKAGES=${GAME_PACKAGES:-"com.pubg.imobile com.tencent.ig"}
APP_KILL_ENABLED=${APP_KILL_ENABLED:-1}
LOG_ENABLED=${LOG_ENABLED:-1}
log_msg(){ [ "$LOG_ENABLED" = 1 ] || return 0; echo "$(date '+%F %T' 2>/dev/null) $*" >> "$LOG"; [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ] && tail -n 200 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"; }
avail(){ awk '$1=="MemAvailable:"{print int($2/1024);exit}' /proc/meminfo; }
total(){ awk '$1=="MemTotal:"{print int($2/1024);exit}' /proc/meminfo; }
fgpkg(){ dumpsys activity activities 2>/dev/null | grep -m1 -E 'mResumedActivity|topResumedActivity' | sed -n 's/.* u[0-9][0-9]* \([^ /}]*\)\/.*$/\1/p'; }
isgame(){ for g in $GAME_PACKAGES; do [ "$1" = "$g" ] && return 0; done; return 1; }
protected(){ case "$1" in
  android|com.android.*|com.google.android.gms|com.google.android.gsf|com.google.android.inputmethod.*|com.miui.*|com.xiaomi.*|com.mediatek.*|com.qualcomm.*|com.pubg.imobile|com.tencent.ig|com.topjohnwu.magisk|me.weishu.kernelsu|me.weishu.kernelsu.next|me.bmax.apatch|com.termux|com.termux.*|com.termux.api|com.termux.boot|com.termux.tasker) return 0;;
  esac
  return 1
}
third_party(){ pm list packages -3 2>/dev/null | grep -qx "package:$1"; }
valid(){ echo "$1" | grep -qE '^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$'; }
# Conservative global guard: if another shell interpreter is visibly running a .sh file,
# skip ALL app cleanup. This avoids force-stopping the app/session that launched a script.
active_manual_scripts(){
  COUNT=0
  for F in /proc/[0-9]*/cmdline; do
    [ -r "$F" ] || continue
    PID=${F#/proc/}; PID=${PID%/cmdline}
    [ "$PID" = "$$" ] && continue
    CMD=$(tr '\000' ' ' < "$F" 2>/dev/null)
    [ -n "$CMD" ] || continue
    case "$CMD" in *"$MODDIR/system/bin/saferam.sh"*) continue;; esac
    case "$CMD" in
      *".sh "*|*".sh"|*"/.sh "*) 
        COMM=$(cat "/proc/$PID/comm" 2>/dev/null)
        case "$COMM" in sh|bash|ash|dash|mksh|busybox) COUNT=$((COUNT+1));; esac
        ;;
    esac
  done
  echo "$COUNT"
}
showapps(){ [ -s "$APPS" ] && cat "$APPS" || echo "No apps selected (safe default)."; }
status(){
  T=$(total); A=$(avail); S=$(active_manual_scripts)
  echo "SafeRAM Guardian v1.2.1"
  echo "RAM: ${T:-unknown} MiB | Profile: 8192 MiB"
  echo "MemAvailable: ${A:-0} MiB | Target: $TARGET_AVAILABLE_MB MiB | Mode: $MODE"
  echo "Foreground: $(fgpkg)"
  echo "Manual shell scripts detected: $S (cleanup is paused while detected)"
  echo "Selected packages:"
  showapps
}
add(){
  valid "$2" || { echo "Invalid package name"; exit 2; }
  protected "$2" && { echo "Protected package; not allowed"; exit 2; }
  mkdir -p "$(dirname "$APPS")"; touch "$APPS"
  grep -qxF "$2" "$APPS" 2>/dev/null || echo "$2" >> "$APPS"
  echo "Added $2"
}
remove(){
  [ -f "$APPS" ] || exit 0
  grep -vxF "$2" "$APPS" > "$APPS.tmp"; mv "$APPS.tmp" "$APPS"; echo "Removed $2"
}
set_target(){
  echo "$2" | grep -qE '^[0-9]{3,4}$' || { echo "Target must be 512-4096 MiB"; exit 2; }
  [ "$2" -ge 512 ] && [ "$2" -le 4096 ] || { echo "Target must be 512-4096 MiB"; exit 2; }
  sed "s/^TARGET_AVAILABLE_MB=.*/TARGET_AVAILABLE_MB=$2/" "$CONFIG" > "$CONFIG.tmp" && mv "$CONFIG.tmp" "$CONFIG"
  echo "Target set to $2 MiB"
}
set_mode(){
  case "$2" in smart) ;; aggressive|manual) echo "Only Smart mode is enabled in this safe build"; exit 2;; *) echo "Mode must be smart"; exit 2;; esac
  sed "s/^MODE=.*/MODE=$2/" "$CONFIG" > "$CONFIG.tmp" && mv "$CONFIG.tmp" "$CONFIG"
  echo "Mode set to $2"
}
check(){
  S=$(active_manual_scripts)
  [ "$S" -gt 0 ] && { log_msg "PAUSE: $S manually running shell script(s) detected; cleanup skipped"; return; }
  A=$(avail); FG=$(fgpkg)
  isgame "$FG" || { log_msg "IDLE: no supported game foreground"; return; }
  [ "${A:-0}" -ge "$TARGET_AVAILABLE_MB" ] && { log_msg "OK: available=$A MiB"; return; }
  [ "$MODE" = smart ] && [ "$APP_KILL_ENABLED" = 1 ] || { log_msg "LOW: cleanup disabled"; return; }
  [ -s "$APPS" ] || { log_msg "LOW: no selected apps"; return; }
  log_msg "SMART: $A MiB below target while $FG active"
  while IFS= read -r P || [ -n "$P" ]; do
    P=$(echo "$P" | tr -d '\r' | sed 's/[[:space:]]//g')
    case "$P" in ''|\#*) continue;; esac
    valid "$P" || continue
    if protected "$P" || [ "$P" = "$FG" ] || ! third_party "$P"; then log_msg "SKIP protected/non-user app $P"; continue; fi
    # Re-check immediately before every force-stop to avoid racing with a new script.
    S=$(active_manual_scripts)
    [ "$S" -gt 0 ] && { log_msg "PAUSE: shell script appeared; stopping cleanup"; break; }
    if pm path "$P" >/dev/null 2>&1; then
      # The only termination operation in this module: Android force-stop for this
      # exact, explicitly selected third-party package. Never enumerate/kill PIDs,
      # never signal UID 0, and never touch /data/adb/modules or root daemons.
      am force-stop "$P" >/dev/null 2>&1
      sleep 2
      A=$(avail); log_msg "STOP selected $P; now $A MiB"
      [ "${A:-0}" -ge "$TARGET_AVAILABLE_MB" ] && break
    fi
  done < "$APPS"
}
case "$1" in
  status|"") status;;
  check) mkdir "$LOCK" 2>/dev/null && { check; rmdir "$LOCK"; };;
  apps) showapps;;
  installed) pm list packages -3 2>/dev/null | sed 's/^package://' | sort;;
  add) add "$@";;
  remove) remove "$@";;
  target) set_target "$@";;
  mode) set_mode "$@";;
  *) echo "Usage: saferam.sh {status|check|apps|installed|add package|remove package|target MiB|mode smart}"; exit 1;;
esac
exit 0
