#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
SCREEN=1920x1200 bash scripts/batch.sh M7b-onecall-mm preload 4 30 --dvm e2e-tbf-dvm-nl --layout-mm "1920 1200 0 0 508 317" --layout-mm-delay 0.5 --settle 10
SCREEN=1920x1200 bash scripts/batch.sh E3-cap25-net preload 6 30 --dvm e2e-tbf-dbg-dvm --cpu-cap 25 --wait-sdwdate 150 --settle 10 --wait-window 180 --keep-frozen
grep -q "E3-cap25-net KEEPING_FROZEN" logs/all.out && { echo "CHAIN9 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; }
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dbg-dvm" {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
SCREEN=1920x1200 bash scripts/sweep3.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
for v in 0.0 1.0 2.0 3.0 5.0; do
  SCREEN=1920x1200 bash scripts/batch.sh M9b-onecall-$v preload 3 30 --dvm e2e-tbf-dbg-dvm-nl --layout-mm "1920 1200 0 0 508 317" --layout-mm-delay $v --settle 10 --keep-frozen
  grep -q "M9b-onecall-$v KEEPING_FROZEN" logs/all.out && { echo "CHAIN9 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; }
  for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dbg-dvm-nl" {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
done
echo "CHAIN9DONE" | tee -a logs/all.out
