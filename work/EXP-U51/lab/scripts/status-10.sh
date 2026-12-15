#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-10 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
sed -n '/variant: btrfs/,$p' /root/completion-20261212/EXP-U51/logs/71-secondary-guest-vg.log | cut -c1-200; ls /root/completion-20261212/EXP-U51/logs/71-secondary-guest-vg.done 2>/dev/null
