#!/bin/bash
exec 2>&1
echo "=== EXP-U51 requeue-1 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
systemctl stop u51-81-vmupdate-arms.service u51-100-kernels.service 2>&1; systemctl is-active u51-81-vmupdate-arms.service u51-100-kernels.service; ls /root/completion-20261212/EXP-U51/logs/81-vmupdate-arms.* /root/completion-20261212/EXP-U51/logs/100-kernels.* 2>/dev/null; rm -f /root/completion-20261212/EXP-U51/logs/81-vmupdate-arms.log /root/completion-20261212/EXP-U51/logs/100-kernels.log
