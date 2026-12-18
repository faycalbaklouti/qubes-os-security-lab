#!/bin/bash
# usage: run-locked.sh NAME SCRIPT - one live run holding LOCK.display, logged in SWAP.log
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
BID=$(cat /proc/sys/kernel/random/boot_id)
exec 8>/root/e2e/LOCK.display
flock -w 900 8 || { echo LOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START ($1): capture-kit check in one throwaway disposable from e2e-tbf-dvm, window on :0, holding LOCK.display, no dom0 package change (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
bash "$2"
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END ($1): done, disposables left from e2e-tbf-dvm: $(qvm-ls --raw-data --fields class,template | grep -c '^DispVM|e2e-tbf-dvm$'), LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
echo "RUN-DONE $1"
