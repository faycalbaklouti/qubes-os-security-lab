#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[s]weep.sh E2back' >/dev/null; do sleep 5; done
SCREEN=1920x1200 bash scripts/longpause.sh L1dbg-net-p720 e2e-tbf-dbg-dvm 4 720 --wait-sdwdate 150 --settle 10 --keep-frozen
if grep -q KEEPING_FROZEN logs/all.out; then echo "CHAIN3 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; fi
SCREEN=1920x1200 bash scripts/sweep.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
echo "CHAIN3DONE" | tee -a logs/all.out
