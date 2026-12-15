#!/bin/bash
set -uo pipefail
B=/srv/qubes-lab/runs/exp-u55
wait_cap() {
  while ! sh /srv/e2e/scripts/lab-capacity.sh 4 >/dev/null 2>&1; do
    sleep 15
  done
  sh /srv/e2e/scripts/lab-capacity.sh 4
}

for arm in h3fixed-rel c10fixed-rel bothfixed-rel h3fixed-dbg c10fixed-dbg; do
  wait_cap
  bash "/dev/shm/exp-u55/run_step5_regression.sh" "$arm" 24555
done
echo "STEP5_ALL_DONE $(date -u +%FT%TZ)"
