#!/bin/bash
# lab-chain.sh: wait for lab-run.sh to finish, then run lab-uefi-run.sh in the same lab (LW = work dir)
LW=${LW:?}
export LW
while sleep 15; do
    grep -q -E 'LAB-RUN-STOPPED|LAB-NEVER' "$LW/logs/lab-steps.txt" "$LW/logs/lab-capacity.txt" 2>/dev/null && exit 1
    grep -q 'LAB-RUN-DONE' "$LW/logs/lab-steps.txt" 2>/dev/null && break
done
exec bash "$LW/lab/lab-uefi-run.sh" > "$LW/logs/lab-uefi-run.out" 2>&1
