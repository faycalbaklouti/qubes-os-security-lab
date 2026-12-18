#!/bin/bash
set -u
F=e2e-archxorg26-fix
BID=$(cat /proc/sys/kernel/random/boot_id)
sp=$(pgrep -u user -x xfce4-session | head -1)
eval "$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /')"
U() { su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY $1"; }
exec 9>/root/e2e/LOCK.display
flock -w 3600 9 || { echo "LOCK.display timeout"; exit 1; }
echo "$(date -u +%FT%TZ) LOCK.display taken"
echo "$(date -u +%FT%TZ) ARCH-XORG26-20261218 START: GUI diagnostic (one xev window in throwaway e2e-archxorg26-fix), holding LOCK.display, no dom0 package change (boot_id $BID)" >> /root/e2e/SWAP.log
SID=$(loginctl list-sessions --no-legend | awk '$3=="user" && $4=="seat0"{print $1}' | head -1)
LOCKED=0; U 'timeout 5 xfce4-screensaver-command -q' 2>&1 | grep -q "is active" && LOCKED=1
echo "session $SID, screensaver active at start: $LOCKED"
if [ "$LOCKED" = 1 ]; then loginctl unlock-session "$SID"; sleep 3; U 'timeout 5 xfce4-screensaver-command -d' > /dev/null 2>&1; sleep 2; fi
U 'timeout 5 xset s reset' > /dev/null 2>&1
echo "screensaver after unlock: $(U 'timeout 5 xfce4-screensaver-command -q' 2>&1 | head -1)"
timeout 300 qvm-start $F > /dev/null 2>&1; echo "$F: $(qvm-check --running $F 2>&1)"
sleep 15
echo "-- qubes-guid for $F:"; pgrep -af qubes-guid | grep -- "-N $F\b\|$F" | cut -c1-200 || echo "none"
echo "-- gui agent in $F: $(timeout 30 qvm-run -p -u root $F 'systemctl is-active qubes-gui-agent; pgrep -a Xorg | cut -c1-120')"
( timeout 120 qvm-run -q -u user $F 'xev -geometry 420x260+780+60 > /tmp/xev-diag.log 2>&1' > /tmp/diag-qvmrun.log 2>&1 & )
sleep 15
echo "-- qvm-run output: $(cat /tmp/diag-qvmrun.log 2>/dev/null)"
echo "-- windows on :0 (wmctrl -l -x):"; U 'timeout 10 wmctrl -l -x' 2>&1 | cut -c1-160
echo "-- xdotool search --name 'Event Tester': $(U "timeout 5 xdotool search --name 'Event Tester'" 2>&1 | tr '\n' ' ')"
echo "-- xdotool search --class '$F': $(U "timeout 5 xdotool search --class '$F'" 2>&1 | tr '\n' ' ')"
echo "-- in the qube: $(timeout 30 qvm-run -p -u user $F 'pgrep -a xev; head -5 /tmp/xev-diag.log' 2>&1)"
timeout 30 qvm-run -p -u user $F 'pkill -x xev; true'
timeout 300 qvm-shutdown --wait $F > /dev/null 2>&1
if [ "$LOCKED" = 1 ]; then loginctl lock-session "$SID"; sleep 2; echo "session locked again: $(U 'timeout 5 xfce4-screensaver-command -q' 2>&1 | head -1)"; fi
echo "$(date -u +%FT%TZ) ARCH-XORG26-20261218 END: GUI diagnostic done, window closed, $F shut down, LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
flock -u 9
echo "== diag done $(date -u +%FT%TZ)"
