#!/bin/bash
# EXP-U27 chain 8: Whonix gateway kill/shutdown again with a workstation that survives the netfront warning
set -u
D0=/srv/e2e/u27/d0; R=/root/completion-20261212/EXP-U27/runs; T=/root/completion-20261212/EXP-U27/tools
LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
step() { echo "$(date -u +%FT%TZ) STEP $*" >> $LOG; }
until grep -q 'STEP chain7 done' $LOG; do sleep 30; done
step "chain8 start: Whonix gateway kill/shutdown with kernel.warn_limit=0 in the workstation"
timeout 60 $D0 "cd /root/completion-20261212/EXP-U27; setsid nohup $T/batchW2.sh > runs/batchW2.sh.out 2>&1 < /dev/null & echo started-batchW2" < /dev/null >> $LOG 2>&1
t0=$(date +%s)
until timeout 30 $D0 "grep -q 'PHASE-W2 DONE' $R/progress.log" < /dev/null; do [ $(( $(date +%s) - t0 )) -gt 1500 ] && { echo "TIMEOUT waiting for PHASE-W2 DONE" >> $LOG; break; }; sleep 30; done
step "chain8 done"
