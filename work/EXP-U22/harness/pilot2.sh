#!/bin/bash
rm -rf /srv/qubes-lab/runs/completion-20261212/EXP-U22/out-pilot2
. /srv/qubes-lab/runs/completion-20261212/EXP-U22/harness/campaign.sh out-pilot2 75 75
run 0 main default
run 1 main utf8fs
run 2 main hvm
run 3 r43 default
run 4 r43 traybg
run 5 main verbose
sleep 85
cd /srv/qubes-lab/runs/completion-20261212/EXP-U22/out-pilot2
ls crashes | sed 's/-[0-9a-f]\{40\}$//' | sort | uniq -c
for f in logs/fuzz-*.log; do echo "--- $f"; grep -E "^#[0-9]+" $f | tail -1 | cut -c1-110; grep -E "U22-|ERROR: |SUMMARY|stat::(number|slowest|average)" $f | sort | uniq -c | sort -rn | cut -c1-230 | head -8; done
cat logs/*.events | grep -c "rc=0"; cat logs/*.events | grep "rc=[1-9]" | head
