#!/bin/bash
# Waits for CAPACITY OK on aws4 (re-check every 10 minutes, as the lane rules ask), then runs
# run-all.sh once in /srv/e2e/runs/EXP-U35-F07-FABLE-r5: the harness, then the CI jobs, each in the project's CI image.
set -u
while true; do
  o=$(timeout 90 ssh -o BatchMode=yes -o ConnectTimeout=15 aws4 'sh /srv/e2e/scripts/lab-capacity.sh 8' 2>&1 | head -1)
  case "$o" in "CAPACITY OK"*) echo "START $(date -u +%FT%TZ) $o"; break;; esac
  echo "WAITING $(date -u +%FT%TZ) $o"
  sleep 600
done
timeout 7200 ssh -o BatchMode=yes -o ServerAliveInterval=30 aws4 'cd /srv/e2e/runs/EXP-U35-F07-FABLE-r5 && nice -n 10 bash ./run-all.sh /srv/e2e/runs/EXP-U35-F07-FABLE-r5; echo "run-all exit=$?"; cat HOSTINFO; tail -100 logs/harness-run.log'
echo "GATED-DONE $(date -u +%FT%TZ)"
