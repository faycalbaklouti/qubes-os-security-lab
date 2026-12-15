#!/bin/bash
cd /root/test
D=tools/run.sh
qvm-check --quiet --running client && timeout 120 qvm-shutdown --wait client
qvm-prefs client netvm firewall
for d in 0 0.3 0.6 0.9 1.2; do bash $D case_start_during_shutdown A4b-d$d $d; done
echo BATCH4-DONE
