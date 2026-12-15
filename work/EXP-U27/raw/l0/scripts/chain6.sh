#!/bin/bash
# EXP-U27 chain 6: finding-02 (qubes-network starts although qubes-firewall failed) stock confirmations, fix and regressions
set -u
D0=/srv/e2e/u27/d0; R=/root/completion-20261212/EXP-U27/runs; T=/root/completion-20261212/EXP-U27/tools
LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
step() { echo "$(date -u +%FT%TZ) STEP $*" >> $LOG; }
until grep -q 'STEP chain5 done' $LOG; do sleep 30; done
step "chain6 start: finding-02 confirmations, template drop-in fix, regressions"
timeout 60 $D0 "cd /root/completion-20261212/EXP-U27; setsid nohup $T/batchF.sh > runs/batchF.sh.out 2>&1 < /dev/null & echo started-batchF" < /dev/null >> $LOG 2>&1
t0=$(date +%s)
until timeout 30 $D0 "grep -q 'PHASE-F DONE' $R/progress.log" < /dev/null; do [ $(( $(date +%s) - t0 )) -gt 3000 ] && { echo "TIMEOUT waiting for PHASE-F DONE" >> $LOG; break; }; sleep 30; done
step "chain6 done"
