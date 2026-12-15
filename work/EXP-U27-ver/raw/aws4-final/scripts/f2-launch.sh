#!/bin/bash
# EXP-U27-ver on aws4: wait for lab u27w, then run the finding-02 sequence (stock, reviewed fix, EXP-U27's Requires= variant, stock again)
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver
for i in $(seq 1 240); do grep -q "SETUP_RC=0" $W/logs/boot-lab-u27w.log 2>/dev/null && break; sleep 5; done
grep -q "SETUP_RC=0" $W/logs/boot-lab-u27w.log || { echo "$(date -u +%FT%TZ) lab u27w did not come up" >> $W/logs/f2-seq.log; exit 1; }
bash $W/f2-seq.sh setup stock reviewed requires reverted
