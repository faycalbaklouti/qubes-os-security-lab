#!/bin/bash
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1
nohup flock -w 14400 /root/e2e/LOCK bash run2.sh > logs/run2.log 2>&1 < /dev/null &
echo "queued pid $! at $(date -u +%FT%TZ) on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
