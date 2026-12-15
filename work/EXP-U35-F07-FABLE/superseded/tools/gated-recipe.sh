#!/bin/bash
# Runs the README's "Running it yourself" commands, exactly as written, on aws4 once lab-capacity.sh says CAPACITY OK
# (re-check every 10 minutes).
set -u
while true; do
  o=$(timeout 90 ssh -o BatchMode=yes -o ConnectTimeout=15 aws4 'sh /srv/e2e/scripts/lab-capacity.sh 8' 2>&1 | head -1)
  case "$o" in "CAPACITY OK"*) echo "START $(date -u +%FT%TZ) $o"; break;; esac
  echo "WAITING $(date -u +%FT%TZ) $o"
  sleep 600
done
timeout 3600 ssh -o BatchMode=yes -o ServerAliveInterval=30 aws4 'cd /srv/e2e/runs/EXP-U35-F07-FABLE-recipe && nice -n 10 bash -e recipe.sh > recipe.out 2>&1; echo "recipe exit=$?"; grep -c "" recipe.out; grep -E "^=== |^  (main|patched) +(oversize-unmap |undersize-map-fixed|control-exact |fuzzer)|BUILD FAIL|^end=" recipe.out | cut -c1-230'
echo "RECIPE-DONE $(date -u +%FT%TZ)"
