#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[l]ongpause.sh L2dbg' >/dev/null; do sleep 5; done
SCREEN=1920x1200 bash scripts/sweep.sh E2fwd normal e2e-tbf-dvm 2 "--hold --clock-step 120 --hook-after-delay {}" 0 2 5
echo "CHAIN11DONE" | tee -a logs/all.out
