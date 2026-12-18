#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[c]hain4.sh' >/dev/null; do sleep 5; done
SCREEN=1920x1200 bash scripts/batch.sh M7-onecall-mm preload 4 30 --dvm e2e-tbf-dvm-nl --layout-mm "1920 1200 0 0 508 317" --layout-mm-delay 0.5 --settle 10
SCREEN=1920x1200 bash scripts/batch.sh M8-onecall-nomm preload 4 30 --dvm e2e-tbf-dvm-nl --layout-mm "1920 1200 0 0" --layout-mm-delay 0.5 --settle 10
for v in 0.0 0.5 1.5 2.0 2.5 3.0 4.0; do
  SCREEN=1920x1200 bash scripts/batch.sh M4-mmdelay-$v preload 3 30 --dvm e2e-tbf-dbg-dvm --layout-mm "1920 1200 0 0 518 324" --layout-mm-delay $v --settle 10 --keep-frozen
  grep -q "M4-mmdelay-$v KEEPING_FROZEN" logs/all.out && { echo "CHAIN7 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; }
  for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dbg-dvm" {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
done
SCREEN=1920x1200 bash scripts/sweep2.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
echo "CHAIN7DONE" | tee -a logs/all.out
