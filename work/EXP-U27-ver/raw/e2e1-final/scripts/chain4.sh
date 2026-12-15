#!/bin/bash
# EXP-U27-ver on e2e1: after the patched variants and the revert, the remaining stock comparison cases (stock files are installed again by then)
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain4 waits for chain3"
for i in $(seq 1 1200); do grep -q "chain3 done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
bash $W/f2-seq2.sh stock2
echo "== $(date -u +%FT%TZ) chain4 done"
