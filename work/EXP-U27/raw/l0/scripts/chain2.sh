#!/bin/bash
# EXP-U27 chain 2 (after run 3 was uninformative): longer temporary rules so the end falls inside S3. Log: chain.log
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
step "chain2 start L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (chain 1 stopped by hand: run 3's rule ended before S3)"
until grep -q 'T4 DONE' /srv/qubes-lab/runs/EXP-U27/t4/t4-s3-expire-3-stock-L0.log; do sleep 10; done
step "run 3 done; make sure the Whonix pair is down; drop c2 from Phase A (it hangs in early boot)"
timeout 200 $D0 'for q in e2e-u27-ws sys-whonix e2e-u27-c2; do qvm-check --running $q >/dev/null 2>&1 && timeout 60 qvm-kill $q; done; sed -i "s/ e2e-u27-c2 e2e-u27-vc$/ e2e-u27-vc/" /root/completion-20261212/EXP-U27/tools/batchA.sh; grep -n "t2b kill e2e-u27-fwa" /root/completion-20261212/EXP-U27/tools/batchA.sh; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr "\n" " "' < /dev/null; echo
step "S3 run 3b (stock)"; $S/t4-suspend3.sh s3-expire-3b-stock 430 10 360 330
step "swap to patched"; $S/swap-core-dom0.sh patched
step "S3 run 4 (patched)"; $S/t4-suspend3.sh s3-expire-4-patched 430 10 360 150
step "regression: plain expire (patched)"; d0run "t4_plain_expire 45" 400
step "swap back to stock"; $S/swap-core-dom0.sh stock
step "S3 run 5 (stock again = reverted arm; workaround at resume +60 s)"; $S/t4-suspend3.sh s3-expire-5-stock 430 10 360 150 60
step "Phase A"; dbatch batchA.sh "PHASE-A DONE" 3600
step "Phase B"; dbatch batchB.sh "PHASE-B DONE" 1800
step "Phase C"; dbatch batchC.sh "PHASE-C DONE" 4200
step "clock step back via a lying clockvm"; d0run "t4_clockback 3600 120" 700
step "chain2 done"
