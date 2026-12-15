#!/bin/bash
exec 2>&1
echo "=== EXP-U51 list-logs $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
ls -1 /root/completion-20261212/EXP-U51/logs/
