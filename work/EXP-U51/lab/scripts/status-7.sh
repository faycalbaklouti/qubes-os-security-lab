#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-7 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
sed -n '/##### R3/,$p' /root/completion-20261212/EXP-U51/logs/22-gui-arms.log; ls /root/completion-20261212/EXP-U51/logs/22-gui-arms.done 2>/dev/null; qvm-ls --raw-data -O name,state | grep -E "Running" | tr '\n' ' '
