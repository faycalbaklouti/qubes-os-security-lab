#!/bin/bash
exec 2>&1
echo "=== EXP-U51 status-20 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
for n in 80-vmupdate 81-vmupdate-arms 12-custom-persist; do echo "== $n $(ls /root/completion-20261212/EXP-U51/logs/$n.done 2>/dev/null)"; [ -f /root/completion-20261212/EXP-U51/logs/$n.log ] && sed -n '2,$p' /root/completion-20261212/EXP-U51/logs/$n.log | cut -c1-200 | tail -n 16; done; ls /srv/formulas/base/update-formula/update/ 2>/dev/null; grep -rn -i "restart\|shutdown" /srv/formulas/base/update-formula/update/qubes-vm.sls 2>/dev/null | head -5
