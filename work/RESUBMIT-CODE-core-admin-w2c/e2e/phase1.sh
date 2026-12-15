#!/bin/bash
cd /root/e2e/w2c
{
echo "PHASE1-START $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash /root/e2e/w2c/setup.sh > /dev/null 2>&1; echo "setup rc=$? $(date -u +%T)"
timeout 1800 bash /root/e2e/w2c/backup.sh stock1 full > /dev/null 2>&1; echo "backup stock1 rc=$? $(date -u +%T)"
echo "PHASE1-END $(date -u +%FT%TZ)"
} >> /root/e2e/w2c/logs/run.log 2>&1
