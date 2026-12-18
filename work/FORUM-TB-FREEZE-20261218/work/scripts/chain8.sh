#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[c]hain7.sh' >/dev/null; do sleep 5; done
grep -q "CHAIN7 STOPPED ON FREEZE" logs/all.out && exit 0
for v in 0.0 0.25 1.0 1.5 2.0 3.0 5.0; do
  SCREEN=1920x1200 bash scripts/batch.sh M9-onecall-$v preload 3 30 --dvm e2e-tbf-dbg-dvm-nl --layout-mm "1920 1200 0 0 508 317" --layout-mm-delay $v --settle 10 --keep-frozen
  grep -q "M9-onecall-$v KEEPING_FROZEN" logs/all.out && { echo "CHAIN8 STOPPED ON FREEZE" | tee -a logs/all.out; exit 0; }
  for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dbg-dvm-nl" {print $1}'); do qvm-kill $d >/dev/null 2>&1; done
done
SCREEN=1920x1200 bash scripts/sweep3.sh E1guid normal e2e-tbf-dvm 3 "--hold --guid-late {}" 1 2 3 5 8
echo "CHAIN8DONE" | tee -a logs/all.out
