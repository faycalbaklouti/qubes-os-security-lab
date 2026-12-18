#!/bin/bash
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) note: watchdog check (one preload of e2e-tbf-dvm paused 200 s, no window) and one gdb stack in a normal e2e-tbf-dbg-dvm disposable, between C4 and L2" >> logs/notes.txt
nohup bash scripts/wdcheck.sh e2e-tbf-dvm 200 > logs/wdcheck.out 2>&1 &
exec 8>/root/e2e/LOCK.display
flock -w 900 8 || { echo DISPLAYLOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START (gdbshot): one Tor Browser launch in a throwaway disposable from e2e-tbf-dbg-dvm, window on :0, gdb attach inside it, holding LOCK.display, no dom0 package change (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
bash scripts/gdbshot.sh e2e-tbf-dbg-dvm
left=$(qvm-ls --raw-data --fields name,class,template | grep -c '|DispVM|e2e-tbf-dbg-dvm|' || true)
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END (gdbshot): done, disposables left from e2e-tbf-dbg-dvm: $left, LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
echo GDBSHOTDONE
