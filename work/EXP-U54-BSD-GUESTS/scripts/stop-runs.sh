#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
for p in $(pgrep -f 'D-update\.sh|F-netqube-smoke\.sh'); do [ "$p" != "$$" ] && kill "$p" 2>/dev/null; done
sleep 2
for p in $(pgrep -f 'qvm-run -p -u root openbsd-8|qvm-start e2e-u54-onet|qvm-run .*e2e-u54-onet'); do kill "$p" 2>/dev/null; done
sleep 2
qvm-kill openbsd-8 < /dev/null 2>&1
qvm-kill e2e-u54-onet < /dev/null 2>&1
sleep 6
if qvm-check -q e2e-u54-onet 2>/dev/null; then qvm-remove -f e2e-u54-onet < /dev/null; echo "remove onet rc=$?"; fi
qvm-prefs e2e-u54-lin netvm e2e-u54-fw < /dev/null
qvm-firewall e2e-u54-lin reset < /dev/null
[ -f "$L/D-update.log" ] && mv "$L/D-update.log" "$L/D-update.aborted-load.log"
[ -f "$L/F-netqube-smoke.log" ] && mv "$L/F-netqube-smoke.log" "$L/F-netqube-smoke.aborted-load.log"
qvm-ls --raw-data --fields NAME,STATE | grep -E 'e2e-u54|openbsd'
xl list | grep -E 'u54|openbsd|Name'
ps -eo pid,etimes,args | grep -E '[D]-update|[F]-netqube|[q]vm-run|[q]vm-start' | cut -c1-120
cat /proc/loadavg; date -u +%T
echo STOP-DONE
