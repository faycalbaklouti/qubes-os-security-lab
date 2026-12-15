#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/102-template-probe.log 2>&1
echo "=== EXP-U51 102-template-probe $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
for i in $(seq 1 120); do
  out=$(timeout 300 qvm-run --no-autostart -p --no-gui -u root fedora-44-xfce 'rpm -q kernel kernel-core grub2-pc grub2-tools qubes-kernel-vm-support; echo "--- /boot:"; ls /boot | head -12' 2>&1) && { echo "### fedora-44-xfce packages for an in-qube kernel (probe $i, $(date -u +%T))"; echo "$out"; break; }
  sleep 20
done

echo "=== END 102-template-probe $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/102-template-probe.done
