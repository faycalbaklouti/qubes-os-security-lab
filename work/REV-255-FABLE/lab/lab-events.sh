#!/bin/bash
# lab-events.sh: print each new start, stop or unexpected-result line of the lab run, and exit when the run ends
LW=${LW:?}
seen=0
while sleep 20; do
    lines=$(cat "$LW/logs/lab-capacity.txt" "$LW/logs/lab-steps.txt" "$LW/logs/lab-summary.txt" 2>/dev/null | grep -E 'LAB-START|LAB-RUN-DONE|LAB-RUN-STOPPED|LAB-UEFI-DONE|LAB-UEFI-STOPPED|UNEXPECTED|LAB-NEVER|STOP:')
    count=$(printf '%s\n' "$lines" | grep -c .)
    if [ "$count" -gt "$seen" ]; then
        printf '%s\n' "$lines" | tail -n $((count - seen)) | sed 's/^/LABEVENT /'
        seen=$count
    fi
    case $lines in *"${LAB_END:-LAB-RUN-DONE}"*|*LAB-RUN-STOPPED*|*LAB-UEFI-STOPPED*|*LAB-NEVER*) exit 0 ;; esac
done
