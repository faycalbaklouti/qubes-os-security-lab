#!/bin/bash
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1; source ./lib.sh; ARM=$1; N=$2; DVM=e2e-rdw2-dvm
log "[$ARM] warm-up disposable (not timed): $(qvm-run -p --dispvm=$DVM -- hostname 2>&1)"; sleep 3
for i in $(seq 1 $N); do
  S0=$(date +%s); sleep 1
  t0=$(date +%s.%N)
  out=$(qvm-run -p --dispvm=$DVM -- hostname 2>&1 | while IFS= read -r l; do echo "$l $(date +%s.%N)"; done)
  t2=$(date +%s.%N); h=${out% *}; t1=${out##* }
  sleep 4
  log "[$ARM] timed run $i: $h: output after $(awk "BEGIN{printf \"%.2f\", $t1-$t0}") s, command done after $(awk "BEGIN{printf \"%.2f\", $t2-$t0}") s; $(counts $S0 "$h")"
  sleep 2
done
