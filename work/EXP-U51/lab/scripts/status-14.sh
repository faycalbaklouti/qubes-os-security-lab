#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-14 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
sed -n '1,/page: sudo qubes-dom0-update --clean/p' /root/completion-20261212/EXP-U51/logs/90-contrib.log | cut -c1-220
