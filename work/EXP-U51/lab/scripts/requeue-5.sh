#!/bin/bash
exec 2>&1
echo "=== EXP-U51 requeue-5 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
systemctl stop u51-83-vmupdate-restart.service u51-103-pvgrub.service u51-102-template-probe.service 2>&1; sleep 2
for u in u51-83-vmupdate-restart u51-103-pvgrub u51-102-template-probe; do echo "$u $(systemctl is-active $u.service)"; done
cd /root/completion-20261212/EXP-U51/logs && mv 83-vmupdate-restart.log 83-vmupdate-restart-u51.log; rm -f 103-pvgrub.log
qvm-ls --raw-data -O name,state | grep -v Halted; echo "--- template console since 13:54"; sed -n '/13:54:03/,$p' /var/log/xen/console/guest-fedora-44-xfce.log | head -5 | cut -c1-160; xl dmesg | tail -n 5 | cut -c1-160
