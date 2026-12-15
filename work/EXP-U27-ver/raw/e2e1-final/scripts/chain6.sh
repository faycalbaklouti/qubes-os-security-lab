#!/bin/bash
# EXP-U27-ver on e2e1: after the extra suspend run: stock dom0 package again, dom0 reboot, then the final finding-02
# variant (forwarding refused only when qubes-firewall is failed or waiting for a restart) and the revert after it
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain6 waits for chain5"
for i in $(seq 1 1500); do grep -q "chain5 done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
{
  echo "==== $(date -u +%FT%TZ) back to the stock dom0 package for the finding-02 runs"
  bash $W/scripts/swap.sh stock
} >> $W/logs/arm-stock-for-f2-final.log 2>&1
bash $W/f2-seq4.sh setup-existing final reverted2
echo "== $(date -u +%FT%TZ) chain6 done"
