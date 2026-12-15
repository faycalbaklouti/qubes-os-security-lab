#!/bin/bash
# lab-wait-start.sh: check lab capacity once a minute and start the lab run at the first OK (LW = work dir)
LW=${LW:?}
export LW
for _ in $(seq 1 150); do
    out=$(sh /srv/e2e/scripts/lab-capacity.sh 14 2>&1)
    echo "$(date -u +%T) $out" >> "$LW/logs/lab-capacity.txt"
    case $out in
        "CAPACITY OK"*)
            echo "LAB-START $(date -u +%FT%TZ)" >> "$LW/logs/lab-capacity.txt"
            exec bash "$LW/lab/lab-run.sh" > "$LW/logs/lab-run.out" 2>&1
            ;;
    esac
    sleep 60
done
echo "LAB-NEVER-STARTED $(date -u +%FT%TZ)" >> "$LW/logs/lab-capacity.txt"
