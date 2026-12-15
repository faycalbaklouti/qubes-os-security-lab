#!/bin/bash
exec 2>&1
echo "=== EXP-U51 requeue-3 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
systemctl stop u51-80-vmupdate.service u51-82-vmupdate-arms.service u51-12-custom-persist.service u51-100-kernels.service 2>&1; sleep 3
for u in u51-80-vmupdate u51-82-vmupdate-arms u51-12-custom-persist u51-100-kernels; do echo "$u $(systemctl is-active $u.service)"; done
pgrep -fc "qubes-vm-update" ; qvm-ls --raw-data -O name,state | grep -v Halted
cd /root/completion-20261212/EXP-U51/logs && mv 82-vmupdate-arms.log 82-vmupdate-arms-stopped.log 2>/dev/null; ls | grep -E "^(80|82|12|100)"
