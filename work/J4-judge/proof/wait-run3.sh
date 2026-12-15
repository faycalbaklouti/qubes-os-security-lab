#!/bin/bash
# wait (max 4 h) until qubesd answers three times in a row, then run run3.sh, then remove the J4 throwaway qubes
cd /root/e2e/J4
ok=0
for i in $(seq 1440); do
  if timeout 20 qvm-ls --raw-list >/dev/null 2>&1; then ok=$((ok+1)); else ok=0; fi
  [ $ok -ge 3 ] && break
  sleep 10
done
echo "qubesd answering=$ok after $i checks at $(date -u)"
[ $ok -ge 3 ] && ./run3.sh
[ $ok -ge 3 ] && ./cleanup.sh 2>&1 | tee cleanup.log
date -u > DONE
