#!/bin/sh
# Island "Power save" (Prefs keys still say sleep): screens off + the power-saver profile; the first key / mouse move
# (or opening the lid) runs `sleep.sh wake`, which puts the old profile back. Never hibernate or suspend here:
#   suspend: this laptop doesn't wake from it (s2idle, 2026-10-24)
#   hibernate: the RX 6700S refuses to freeze (mode1 reset -22) — failed 3/3 (12-09 ×2, 12-11), and on 2026-12-11 the
#   GPU couldn't recover afterwards → black screen until a forced power off
LOG="$HOME/.local/state/island/power.log"
SAVED="${XDG_RUNTIME_DIR:-/tmp}/island-power-save"       # the profile to restore; gone after a reboot
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
if [ "$1" = wake ]; then
    [ -f "$SAVED" ] || exit 0
    p=$(cat "$SAVED"); rm -f "$SAVED"
    [ -n "$p" ] && powerprofilesctl set "$p" 2>/dev/null && log "power save off → $p"
    exit 0
fi
sleep 2
if [ ! -f "$SAVED" ]; then                                 # already saved = power save is on, keep the first profile
    powerprofilesctl get > "$SAVED" 2>/dev/null || rm -f "$SAVED"
fi
powerprofilesctl set power-saver 2>/dev/null
log "power save: screens off, power-saver (was $(cat "$SAVED" 2>/dev/null || echo ?))"
exec sh "$(dirname "$0")/screen-off.sh"
