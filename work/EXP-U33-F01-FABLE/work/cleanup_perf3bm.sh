#!/bin/bash
set -u
QUBES="e2e-u33f-win e2e-u33f-win-snap e2e-u33f-blk e2e-u33f-mgmt"
B=$(cat /proc/sys/kernel/random/boot_id)
K=$(cat /sys/kernel/mm/ksm/run)
exec 9>>/root/e2e/LOCK
flock -w 900 9 || { echo "LOCK_TIMEOUT"; exit 3; }
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE START: cleanup, removing the lane's halted throwaway qubes $QUBES (no package swap, no qube depends on them), holding LOCK (boot_id $B, KSM run=$K)" >> /root/e2e/SWAP.log
for q in $QUBES; do
  state=$(qvm-ls --raw-data --fields NAME,STATE | awk -F'|' -v n="$q" '$1==n {print $2}')
  echo "$q state=$state"
done
qvm-remove -f $QUBES
rc=$?
left=$(qvm-ls --raw-list | grep -c '^e2e-u33f' || true)
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE END: qvm-remove exit $rc, e2e-u33f qubes left: $left, LOCK released (boot_id $B, KSM run=$K)" >> /root/e2e/SWAP.log
echo "RC=$rc LEFT=$left BOOT_ID=$B KSM=$K"
