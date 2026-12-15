#!/bin/bash
# EXP-U27 chain 3: runs 3c, 4, 5 with the alarmtimer/RTC wake sources disabled, then phases A-C. Log: chain.log
set -u
S=/srv/qubes-lab/runs/EXP-U27/scripts; D0=/srv/e2e/u27/d0; R=/root/completion-20261212/EXP-U27/runs; T=/root/completion-20261212/EXP-U27/tools
LOG=/srv/qubes-lab/runs/EXP-U27/chain.log
exec >> $LOG 2>&1
step() { echo "$(date -u +%FT%TZ) STEP $*"; }
d0run() { timeout ${2:-900} $D0 "$T/run2.sh $1" < /dev/null; }
dbatch() { local b=$1 marker=$2 limit=$3
  timeout 60 $D0 "cd /root/completion-20261212/EXP-U27; setsid nohup $T/$b > runs/$b.out 2>&1 < /dev/null & echo started-$b" < /dev/null
  local t0=$(date +%s)
  until timeout 30 $D0 "grep -q '$marker' $R/progress.log" < /dev/null; do
    [ $(( $(date +%s) - t0 )) -gt $limit ] && { echo "TIMEOUT waiting for $marker"; return 1; }; sleep 30; done; }
step "chain3 start L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (runs 2, 3, 3b void: S3 woke at once)"
step "S3 run 3c (stock)"; $S/t4-suspend3.sh s3-expire-3c-stock 430 10 360 330
step "swap to patched"; $S/swap-core-dom0.sh patched
step "S3 run 4 (patched)"; $S/t4-suspend3.sh s3-expire-4-patched 430 10 360 150
step "regression: plain expire (patched)"; d0run "t4_plain_expire 45" 400
step "swap back to stock"; $S/swap-core-dom0.sh stock
step "S3 run 5 (stock again = reverted arm; workaround at resume +60 s)"; $S/t4-suspend3.sh s3-expire-5-stock 430 10 360 150 60
step "Phase A"; dbatch batchA.sh "PHASE-A DONE" 3600
step "Phase B"; dbatch batchB.sh "PHASE-B DONE" 1800
step "Phase C"; dbatch batchC.sh "PHASE-C DONE" 4200
step "clock step back via a lying clockvm"; d0run "t4_clockback 3600 120" 700
step "chain3 done"
