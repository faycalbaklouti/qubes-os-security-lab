#!/bin/bash
# QubesOS/qubes-issues#11050 unlock test: run drive.py scenarios one after another; args are config:scenario:rep
cd /srv/e2e/t11050/run
LOG=batch.log
for r in "$@"; do
  cfg=${r%%:*}; rest=${r#*:}; sc=${rest%%:*}; rep=${rest#*:}
  echo "BATCH_RUN $cfg-$sc$rep start $(date -u +%T)" >> $LOG
  timeout 600 python3 drive.py run "$cfg" "$sc" "$rep" >> $LOG 2>&1
  echo "BATCH_RC $cfg-$sc$rep rc=$? $(date -u +%T)" >> $LOG
done
echo "BATCH_DONE $* $(date -u +%T)" >> $LOG
