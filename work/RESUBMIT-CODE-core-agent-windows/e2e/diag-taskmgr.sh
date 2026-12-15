#!/bin/bash
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
. $D/session.sh
R=$D/runs/diag; mkdir -p $R
ev() { echo "$(date -u +%FT%T.%3NZ) $*" | tee -a $R/events.log; }
wid=$(X "timeout 5 xdotool search --onlyvisible --name 'Windows Desktop'" | head -1)
ev "desktop window $wid"
X "timeout 5 xdotool windowactivate --sync $wid" ; sleep 1
ev "key ctrl+shift+Escape"; X "timeout 5 xdotool key ctrl+shift+Escape"; sleep 8
bash $D/shot.sh $R/taskmgr-1.png | tail -1
