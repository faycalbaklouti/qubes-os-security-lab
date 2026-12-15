#!/bin/bash
cd /root/e2e/w2c
{
echo "PHASE1B-START $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
mv logs/backup-stock1.log logs/backup-stock0-first-script.log
mv logs/backup-stock1-S3-sampler.log logs/backup-stock0-first-script-S3-sampler.log
timeout 2400 bash /root/e2e/w2c/backup.sh stock1 full > /dev/null 2>&1; echo "backup stock1 rc=$? $(date -u +%T)"
timeout 2400 bash /root/e2e/w2c/block.sh stock1 full > /dev/null 2>&1; echo "block stock1 rc=$? $(date -u +%T)"
echo "PHASE1B-END $(date -u +%FT%TZ)"
} >> /root/e2e/w2c/logs/run.log 2>&1
