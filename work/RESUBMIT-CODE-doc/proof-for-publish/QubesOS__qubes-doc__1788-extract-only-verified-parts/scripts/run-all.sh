#!/bin/bash
W=$(cd "$(dirname "$0")/.." && pwd); cd $W
mkdir -p logs
rm -rf trials ref-c ref-n ref-b s6
bash scripts/10-restore.sh > logs/10-restore.txt 2>&1
mkdir -p s6 && cp $(ls c/qubes-2* | head -1) s6/backup
bash scripts/20-step8-flips.sh c > logs/20-flips-compressed.txt 2>&1 &
bash scripts/20-step8-flips.sh n > logs/21-flips-uncompressed.txt 2>&1 &
bash scripts/30-step6-flips.sh > logs/30-step6.txt 2>&1 &
wait
echo "after all runs:"; sha256sum c/qubes-2* n/qubes-2* b/qubes-2* | diff - sums-before.txt && echo "all three backup files are identical to the sums taken before the runs"
echo "[[ALL-RESTORE-END $(date -u +%FT%TZ)]]"
