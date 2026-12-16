#!/bin/bash
cd /root/e2e/RV3DLC84 || exit 1
mkdir -p logs
nohup flock -w 7200 /root/e2e/LOCK bash run.sh > logs/run.log 2>&1 < /dev/null &
echo "queued pid $! at $(date -u +%FT%TZ) on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
