#!/bin/bash
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
. $D/session.sh
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows NOTE: throwaway qube e2e-rcaw-win: restarting its qubes-guid and the gui-agent inside the qube (no window since the qube restart at 13:26); no dom0 change" >> /root/e2e/SWAP.log
kill $(pgrep -f "qubes-guid -N e2e-rcaw-win ") 2>/dev/null; sleep 2
bash $D/wrun.sh SYSTEM $D/ps/gui-restart.ps1 | tr -d '\r' | grep -E '^(stopped|started|PROC)'
sleep 5
bash $D/guistart.sh
for i in $(seq 1 20); do w=$(X "timeout 5 wmctrl -l" | grep -i "e2e-rcaw-win"); [ -n "$w" ] && { echo "window: $w"; break; }; sleep 3; done
[ -z "$w" ] && { echo "no window yet"; tail -20 /tmp/rcaw-guid-e2e-rcaw-win.log; }
