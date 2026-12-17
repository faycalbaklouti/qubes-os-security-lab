#!/bin/bash
# ENTRY-GUI-AUDIO-20261217, lead L1 debug 2: where does the synthetic
# Ctrl+Shift+C go? Run in dom0 as root under /root/e2e/LOCK; one throwaway qube.
set -u
LANE=ENTRY-GUI-AUDIO-20261217
W=/root/e2e/$LANE
DBG=e2e-ega-dbg
export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
LOG=$W/l1-dbg2.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%Y-%m-%dT%H:%M:%S.%3NZ; }
log() { echo "[$(ts)] $*"; }
asuser() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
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
XID=$(qvm-prefs "$DBG" xid)
log "guid config /var/run/qubes/guid-conf.$XID:"
sed 's/^/  /' "/var/run/qubes/guid-conf.$XID"
qvm-run -q "$DBG" 'xfce4-terminal --title=egadbg' &
WIN=$(python3 "$W/lswin.py" wait "$DBG" egadbg 90 | awk '{print $1}')
log "window $WIN"
[ -n "$WIN" ] && [ "$WIN" != TIMEOUT ] || exit 1
python3 "$W/keylisten.py" "$WIN" 25 > "$W/l1-dbg2-keys.txt" 2>&1 &
LPID=$!
sleep 1
asuser timeout 15 xdotool windowactivate --sync "$WIN"
sleep 1
log "focus $(printf '0x%x' "$(xdotool getwindowfocus)")"
log "type a command into the qube terminal"
asuser timeout 10 xdotool type --delay 50 'touch /tmp/egakeys'
asuser timeout 5 xdotool key Return
sleep 2
log "in the qube: $(qvm-run -p "$DBG" 'ls -la /tmp/egakeys 2>&1')"
log "send Ctrl+Shift+C"
asuser timeout 5 xdotool key --clearmodifiers ctrl+shift+c
sleep 3
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/  /'
grep -n -i -E "clipboard|secure" "/var/log/qubes/guid.$DBG.log" | tail -8 | sed 's/^/  log: /'
wait "$LPID"
log "key events seen by an independent X listener on $WIN:"
sed 's/^/  /' "$W/l1-dbg2-keys.txt" | tail -40
log "keymap: c=$(xmodmap -pke | awk '$4=="c"{print $2}' | head -1)"
log "== done"
