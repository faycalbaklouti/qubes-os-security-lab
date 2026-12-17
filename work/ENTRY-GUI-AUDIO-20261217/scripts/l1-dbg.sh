#!/bin/bash
# ENTRY-GUI-AUDIO-20261217, lead L1 debug: does a synthetic Ctrl+Shift+C reach
# qubes-guid? Run in dom0 as root under /root/e2e/LOCK; one throwaway qube.
set -u
LANE=ENTRY-GUI-AUDIO-20261217
W=/root/e2e/$LANE
DBG=e2e-ega-dbg
export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
LOG=$W/l1-dbg.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%Y-%m-%dT%H:%M:%S.%3NZ; }
log() { echo "[$(ts)] $*"; }
cleanup() {
    qvm-check -q "$DBG" 2>/dev/null && { qvm-kill "$DBG" 2>/dev/null; sleep 2; qvm-remove -f "$DBG"; }
    log "e2e-ega-* qubes left: $(qvm-ls --raw-list | grep -c '^e2e-ega-')"
    echo "$(ts) $LANE END: debug qube $DBG removed, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
}
trap cleanup EXIT
echo "$(ts) $LANE START: debug qube $DBG (AppVM, debug=True, no netvm), xdotool key test on :0, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= "$DBG" || exit 1
qvm-prefs "$DBG" debug True
qvm-start "$DBG" || exit 1
sleep 5
pgrep -af "^/usr/bin/qubes-guid .*-N $DBG " | sed 's/^/  /'
qvm-run -q "$DBG" 'xfce4-terminal --title=egadbg -x sleep 600' &
WIN=$(python3 "$W/lswin.py" wait "$DBG" egadbg 90 | awk '{print $1}')
log "window $WIN"
[ -n "$WIN" ] && [ "$WIN" != TIMEOUT ] || exit 1
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/  /'

asuser() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
log "try 0: as the session user, windowactivate + key (method of the #190 proof)"
asuser timeout 15 xdotool windowactivate --sync "$WIN"
sleep 0.5
asuser timeout 5 xdotool key --clearmodifiers ctrl+shift+c
sleep 3
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/  /'
grep -n -i -E "clipboard|secure|special" "/var/log/qubes/guid.$DBG.log" | tail -8 | sed 's/^/  log: /'
log "try 1: windowactivate + XTest key"
timeout 15 xdotool windowactivate --sync "$WIN"
sleep 1
log "focus $(printf '0x%x' "$(xdotool getwindowfocus)"), pointer: $(xdotool getmouselocation)"
timeout 5 xdotool key --clearmodifiers ctrl+shift+c
sleep 2
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/  /'
grep -n -i -E "clipboard|secure|keypress|special" "/var/log/qubes/guid.$DBG.log" | tail -8 | sed 's/^/  log: /'

log "try 2: move the pointer into the window, XTest keydown/keyup one by one"
eval "$(xdotool getwindowgeometry --shell "$WIN")"
timeout 5 xdotool mousemove $((X + WIDTH / 2)) $((Y + HEIGHT / 2))
sleep 0.5
timeout 5 xdotool keydown Control_L keydown Shift_L
sleep 0.2
timeout 5 xdotool key c
sleep 0.2
timeout 5 xdotool keyup Shift_L keyup Control_L
sleep 2
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/  /'
grep -n -i -E "clipboard|secure|keypress|special" "/var/log/qubes/guid.$DBG.log" | tail -8 | sed 's/^/  log: /'
log "guid log tail:"
tail -15 "/var/log/qubes/guid.$DBG.log" | sed 's/^/  /'
log "== done"
