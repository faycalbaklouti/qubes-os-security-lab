#!/bin/bash
set -u
cd /srv/e2e/u36f
echo "GREPEAT START $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash run-step.sh swap-to-fix-2.sh 300 || { echo "GREPEAT FAILED swap"; exit 1; }
bash run-step.sh arm-2g-repeat.sh 1200 || { echo "GREPEAT FAILED arm"; exit 1; }
echo "GREPEAT DONE $(date -u +%FT%TZ)"
