#!/bin/bash
# window-manager workers move to the builds with honest-agent mode (same corpora, same deadline)
W=/srv/qubes-lab/runs/completion-20261212/EXP-U22
export DEADLINE=$(cat $W/out/logs/deadline)
python3 $W/harness/mkseeds2.py $W/seeds
podman stop -t 3 u22-w1 u22-w4 > /dev/null 2>&1
sleep 1
. $W/harness/campaign.sh out 0 600
RUN_ENV="-e U22_WM=1 -e U22_CORPUS=main -e U22_BUILD_KIND=main"
run run-guid-worker2.sh 1 mainwm2 default utf8fs default traybg default trayborder verbose noovr ebuf hvm guivm deny traytint2
RUN_ENV="-e U22_WM=1 -e U22_CORPUS=r43 -e U22_BUILD_KIND=r43"
run run-guid-worker2.sh 4 r43wm2 default utf8fs default traybg trayborder verbose ebuf hvm guivm deny noovr traytint2
RUN_ENV=""
sleep 30; podman ps --format '{{.Names}} {{.Status}}' | grep u22-w
cd $W/out; ls -t crashes | head -8
for f in logs/fuzz-*.log; do printf "%s: " $f; grep -E "^#[0-9]+" $f | tail -1 | cut -c1-90; done
grep -h "U22-\|SUMMARY" logs/fuzz-*.log | sort | uniq -c | cut -c1-250
cat logs/*.events | grep "end " | grep -v "rc=0" | awk '$1 > "2026-12-13T01:27"' | tail -8
uptime
