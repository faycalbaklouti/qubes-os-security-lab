#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
D=tools/run.sh
qvm-check --quiet --running e2e-11352o-c1 && timeout 120 qvm-shutdown --wait e2e-11352o-c1
qvm-prefs e2e-11352o-c1 netvm e2e-11352o-fw
for d in 0 0.3 0.6 0.9 1.2; do bash $D case_start_during_shutdown A4b-d$d $d; done
echo BATCH4-DONE
