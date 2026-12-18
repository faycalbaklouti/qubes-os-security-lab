#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[l]ongpause.sh L1dbg' >/dev/null; do sleep 5; done
if grep -q "L1dbg-net-p720 KEEPING_FROZEN" logs/all.out; then echo "CHAIN4 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; fi
SCREEN=1920x1200 bash scripts/batch.sh M3-nonet-mm preload 4 30 --dvm e2e-tbf-dvm --layout-mm "1920 1200 0 0 518 324" --layout-mm-delay 1.0 --settle 10
SCREEN=1920x1200 bash scripts/batch.sh M2-net-nomm preload 4 30 --dvm e2e-tbf-dvm-net --wait-sdwdate 150 --settle 10
SCREEN=1920x1200 bash scripts/sweep.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
echo "CHAIN4DONE" | tee -a logs/all.out
