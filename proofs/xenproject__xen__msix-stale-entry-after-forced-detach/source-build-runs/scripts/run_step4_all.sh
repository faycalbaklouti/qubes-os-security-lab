#!/bin/bash
set -uo pipefail
B=<lab>
wait_cap() {
  while ! sh <lab>/scripts/lab-capacity.sh 4 >/dev/null 2>&1; do
    sleep 15
  done
  sh <lab>/scripts/lab-capacity.sh 4
}

for arm in stock-dbg c10fixed-dbg c10reverted-dbg stock-rel c10fixed-rel; do
  wait_cap
  bash "<lab>/run_step4_c10_09.sh" "$arm" 24554
done
echo "STEP4_ALL_DONE $(date -u +%FT%TZ)"
