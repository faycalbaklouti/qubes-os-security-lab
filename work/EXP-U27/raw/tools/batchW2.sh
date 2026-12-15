#!/bin/bash
R=/root/completion-20261212/EXP-U27/runs; X=/root/completion-20261212/EXP-U27/tools/run2.sh
echo "$(date -u +%FT%TZ) PHASE-W2 START boot_id=$(cat /proc/sys/kernel/random/boot_id)" >> $R/progress.log
$X t2_ws2 kill
$X t2_ws2 shutdown
echo "$(date -u +%FT%TZ) PHASE-W2 DONE" >> $R/progress.log
