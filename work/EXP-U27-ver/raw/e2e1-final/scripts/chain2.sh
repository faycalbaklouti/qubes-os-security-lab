#!/bin/bash
# EXP-U27-ver on e2e1: after the patched rerun, run the reverted arm (stock package again);
# the workaround (qvm-firewall --reload) is applied 100 s after the resume
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain2 waits for the patched rerun"
for i in $(seq 1 400); do grep -q "arm patched2 done" $W/logs/arm-patched2.log 2>/dev/null && break; sleep 5; done
bash $W/scripts/arm.sh reverted stock 100 300 405 40 45 300
echo "== $(date -u +%FT%TZ) chain2 done"
