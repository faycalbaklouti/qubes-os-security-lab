#!/bin/bash
exec 2>&1
echo "=== EXP-U51 requeue-4 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
systemctl stop u51-101-kernels.service u51-13-custom-persist.service 2>&1; sleep 2; for u in u51-101-kernels u51-13-custom-persist u51-83-vmupdate-restart; do echo "$u $(systemctl is-active $u.service)"; done
cd /root/completion-20261212/EXP-U51/logs && mv 101-kernels.log 101-kernels-stopped.log && mv 13-custom-persist.log 13-custom-persist-stopped.log 2>/dev/null; cat 101-kernels-stopped.log | cut -c1-200; rpm -q grub2-xen-pvh; qvm-ls --raw-data -O name | grep -c e2e-exp-u51-kerntpl
