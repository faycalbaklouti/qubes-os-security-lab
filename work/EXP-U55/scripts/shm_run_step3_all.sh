#!/bin/bash
set -uo pipefail
B=/srv/qubes-lab/runs/exp-u55
wait_cap() {
  while ! sh /srv/e2e/scripts/lab-capacity.sh 4 >/dev/null 2>&1; do
    sleep 15
  done
  sh /srv/e2e/scripts/lab-capacity.sh 4
}

# Fixed time budget: 180s per run x 4 runs = 12 min total unassisted budget across release & debug, e1000e (5 vecs) & xhci (16 vecs)
for spec in \
  "stock-rel:180:0000:00:04.0:m" \
  "stock-rel:180:0000:00:05.0:r" \
  "stock-dbg:180:0000:00:04.0:m" \
  "stock-dbg:180:0000:00:05.0:r"
do
  IFS=':' read -r tag budget b1 b2 b3 mode <<< "$spec"
  dev="${b1}:${b2}:${b3}"
  wait_cap
  bash "/dev/shm/exp-u55/run_step3_unassisted_08.sh" "$tag" 24553 "$budget" "$dev" "$mode"
done
echo "STEP3_ALL_DONE $(date -u +%FT%TZ)"
