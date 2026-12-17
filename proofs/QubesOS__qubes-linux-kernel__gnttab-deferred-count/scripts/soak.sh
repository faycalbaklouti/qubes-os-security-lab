#!/bin/bash
# dom0 (testhost): after the natural run on 7.3.9-1 ends, run the same load
# for the same time on the clean fix build 7.3.9-102.
set -u
D=/root/gnttab-test
until grep -q RUN_DONE $D/runs/natural-stock-1/run.log 2>/dev/null; do sleep 10; done
qvm-shutdown --wait --timeout 60 caller-n
qvm-prefs caller-n kernel 7.3.9-102.fc41
bash $D/natural-run.sh caller-n peer-n 2700 $D/runs/natural-fix-1
