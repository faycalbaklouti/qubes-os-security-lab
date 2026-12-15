#!/bin/bash
# EXP-U27-ver on e2e1: after the stock comparison cases: restart of qubes-network while qubes-firewall is stopped by hand
# (stock, then the changed files), a second run of the main case with the changed files, then the stock files again
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain4b waits for chain4"
for i in $(seq 1 1500); do grep -q "chain4 done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
grep -q "f2_netrestart()" $W/tools/lib2.sh || cat $W/tools4/lib2-netrestart.sh >> $W/tools/lib2.sh
bash -n $W/tools/lib2.sh && bash $W/push-tools.sh
bash $W/f2-seq3.sh stocknet reviewed2 restore
echo "== $(date -u +%FT%TZ) chain4b done"
