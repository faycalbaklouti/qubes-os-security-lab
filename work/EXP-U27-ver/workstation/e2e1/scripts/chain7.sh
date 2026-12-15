#!/bin/bash
# EXP-U27-ver on e2e1: after the last finding-02 runs, two diagnostic suspend cycles (dom0 reboot first for a clean state)
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain7 waits for chain6"
for i in $(seq 1 1500); do grep -q "chain6 done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
bash $W/scripts/reboot-bringup.sh >> $W/logs/diag-spin.log 2>&1
bash $W/push-tools.sh >> $W/logs/diag-spin.log 2>&1
timeout 300 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null >> $W/logs/diag-spin.log 2>&1
bash $W/scripts/diag-run.sh none
python3 $W/diag-summary.py $W/out/diag-spin-none/dom0.log >> $W/logs/diag-spin.log 2>&1
awake=$(python3 $W/diag-summary.py $W/out/diag-spin-none/dom0.log 2>/dev/null | sed -n 's/^awake after the suspend request: \([0-9]*\) s.*/\1/p')
if [ -z "$awake" ] || [ "$awake" -gt 20 ]; then bash $W/scripts/reboot-bringup.sh >> $W/logs/diag-spin.log 2>&1; fi
bash $W/scripts/diag-run.sh stream
python3 $W/diag-summary.py $W/out/diag-spin-stream/dom0.log >> $W/logs/diag-spin.log 2>&1
echo "== $(date -u +%FT%TZ) chain7 done"
