#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[s]weep.sh E2back' >/dev/null; do sleep 5; done
SCREEN=1920x1200 bash scripts/longpause.sh L1-net-p720 e2e-tbf-dvm-net 4 720 --wait-sdwdate 150 --settle 10
SCREEN=1920x1200 bash scripts/sweep.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
echo "CHAIN2DONE" | tee -a logs/all.out
