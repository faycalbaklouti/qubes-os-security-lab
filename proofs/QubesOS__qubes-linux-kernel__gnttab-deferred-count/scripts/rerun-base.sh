#!/bin/bash
# dom0 (testhost): after the final-tree regression, run the corrected
# regression list on the official 7.3.9-1 too, so both use the same script.
set -u
D=/root/gnttab-test
until grep -q FINAL_DONE $D/arms-status.log 2>/dev/null; do sleep 10; done
echo "$(date -u +%FT%TZ) regression base (corrected script) start" >> $D/arms-status.log
bash $D/regression.sh 7.3.9-1.fc41 $D/runs/R1b-regression-base
qvm-shutdown --wait --timeout 60 caller
echo "$(date -u +%FT%TZ) regression base (corrected script) done" >> $D/arms-status.log
echo R1B_DONE >> $D/arms-status.log
