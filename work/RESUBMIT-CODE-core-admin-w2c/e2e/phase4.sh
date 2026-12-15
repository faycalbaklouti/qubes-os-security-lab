#!/bin/bash
cd /root/e2e/w2c
{
echo "PHASE4-START $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "lock holders before: [$(fuser /root/e2e/LOCK 2>&1 | tr '\n' ' ')]"
flock -w 1800 /root/e2e/LOCK bash /root/e2e/w2c/locked4.sh > /dev/null 2>&1; echo "locked phase rc=$? $(date -u +%T) installed: $(rpm -q qubes-core-dom0)"
timeout 2400 bash /root/e2e/w2c/backup.sh stock4 short > /dev/null 2>&1; echo "backup stock4 rc=$? $(date -u +%T)"
echo "PHASE4-END $(date -u +%FT%TZ)"
} >> /root/e2e/w2c/logs/run.log 2>&1
