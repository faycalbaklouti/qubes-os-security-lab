#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-8 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
cat /root/completion-20261212/EXP-U51/logs/70-secondary-storage.log | cut -c1-220; ls /root/completion-20261212/EXP-U51/logs/70-secondary-storage.done 2>/dev/null
