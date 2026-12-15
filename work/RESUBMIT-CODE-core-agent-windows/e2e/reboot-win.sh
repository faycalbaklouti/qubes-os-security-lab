#!/bin/bash
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
. $D/session.sh
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows NOTE: throwaway qube e2e-rcaw-win: clean restart, because its GUI agent can't capture the desktop since the forced restart at 13:26 (CaptureInitialize failed); no dom0 change" >> /root/e2e/SWAP.log
g=$(pgrep -f "^/usr/bin/qubes-guid -N e2e-rcaw-win "); [ -n "$g" ] && kill $g
date -u +%T; qvm-shutdown --wait --timeout 240 e2e-rcaw-win || { echo "shutdown timed out, killing"; qvm-kill e2e-rcaw-win; }
date -u +%T; qvm-start e2e-rcaw-win; echo "start rc=$? at $(date -u +%T)"
bash $D/guistart.sh
for i in $(seq 1 40); do w=$(X "timeout 5 wmctrl -l" | grep -i "e2e-rcaw-win"); [ -n "$w" ] && { echo "window at $(date -u +%T): $w"; break; }; sleep 5; done
for i in $(seq 1 30); do timeout 20 qvm-run -u SYSTEM -p e2e-rcaw-win "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && { echo "qrexec answers at $(date -u +%T)"; break; }; sleep 10; done
bash $D/wrun.sh SYSTEM $D/ps/guilog.ps1 2>&1 | tr -d '\r' | grep -E "connected|Capture|resolution|LogInit: Log started" | tail -6
echo "lock holders: $(fuser /root/e2e/LOCK.display 2>/dev/null | wc -w)"
echo REBOOT_DONE
