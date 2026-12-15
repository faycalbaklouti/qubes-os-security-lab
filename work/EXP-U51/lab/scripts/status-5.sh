#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-5 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
tail -n 40 /root/completion-20261212/EXP-U51/logs/21-guiBC.log; ls /root/completion-20261212/EXP-U51/logs/21-guiBC.done 2>/dev/null
