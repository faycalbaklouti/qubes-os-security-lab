#!/bin/bash
cd /root/e2e/EXP-U11
exec >> start.log 2>&1
echo "=== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
Q=/root/e2e/L7/qw
xl info | grep free_memory
$Q qvm-start e2e-u11-snd
$Q qvm-start e2e-u11-win
sleep 90
qvm-ls --raw-data --fields NAME,STATE | grep u11
timeout 120 qvm-run --pass-io e2e-u11-win 'whoami & ver & hostname' 2>&1 | tail -5
