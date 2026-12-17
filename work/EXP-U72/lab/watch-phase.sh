#!/bin/bash
phase=$1
cd /srv/e2e/EXP-U72/lab || exit 1
last=""
while true; do
    sleep 90
    out=$(python3 hvc.py run 40 "grep -E '^===|  exit:' /root/exp-u72/$phase.log | tail -n 6; pgrep -f 'e2e-u72.sh $phase' >/dev/null && echo RUNNING || echo PHASE_FINISHED" 2>&1)
    if [ "$out" != "$last" ]; then
        echo "$out" | sed "s/^/[$phase] /"
        last=$out
    fi
    case "$out" in *PHASE_FINISHED*) echo "PHASE_DONE $phase"; exit 0;; esac
done
