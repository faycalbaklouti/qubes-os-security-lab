#!/bin/bash
set -uo pipefail
B=/srv/qubes-lab/runs/exp-u55
wait_cap() {
  while ! sh /srv/e2e/scripts/lab-capacity.sh 4 >/dev/null 2>&1; do
    sleep 15
  done
  sh /srv/e2e/scripts/lab-capacity.sh 4
}

for arm in stock-dbg c10fixed-dbg c10reverted-dbg stock-rel c10fixed-rel; do
  wait_cap
  bash "/dev/shm/exp-u55/run_step4_c10_09.sh" "$arm" 24554
done
echo "STEP4_ALL_DONE $(date -u +%FT%TZ)"
