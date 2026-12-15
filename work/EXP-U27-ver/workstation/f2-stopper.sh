#!/bin/bash
# EXP-U27-ver on aws4: stop the finding-02 sequence when it leaves the stock step (the patched variants run in the e2e1 lab)
W=/srv/qubes-lab/runs/EXP-U27-ver
while ! grep -q "step reviewed" $W/logs/f2-seq.log 2>/dev/null; do sleep 3; done
pkill -f "$W/f2-seq.sh"; pkill -f "$W/scripts/f2-launch.sh"
echo "==== $(date -u +%FT%TZ) sequence stopped after the stock step (patched variants run in the other lab)" >> $W/logs/f2-seq.log
