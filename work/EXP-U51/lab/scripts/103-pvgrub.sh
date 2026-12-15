#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/103-pvgrub.log 2>&1
echo "=== EXP-U51 103-pvgrub $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
echo "### before"; rpm -q grub2-xen grub2-xen-pvh; ls /var/lib/qubes/vm-kernels/
run() { echo "+ $1"; T0=$(date +%s); timeout 2400 $1 > /root/test-d0u.out 2>&1; rc=$?; grep -v -E '^\s*$' /root/test-d0u.out | tail -8 | cut -c1-200; echo "rc=$rc after $(( $(date +%s) - T0 ))s"; }
echo "##### ARM 1: page as written"; run "qubes-dom0-update -y pvgrub2-pvh"; rpm -q grub2-xen-pvh; ls /var/lib/qubes/vm-kernels/
echo "##### ARM 2: patched page (PVH)"; run "qubes-dom0-update -y grub2-xen-pvh"; rpm -q grub2-xen-pvh; ls /var/lib/qubes/vm-kernels/
echo "##### ARM 3: page as written again, after removing the package"; dnf -y -q remove grub2-xen-pvh >/dev/null 2>&1; rpm -q grub2-xen-pvh
run "qubes-dom0-update -y pvgrub2-pvh"; rpm -q grub2-xen-pvh; ls /var/lib/qubes/vm-kernels/
rm -f /root/test-d0u.out

echo "=== END 103-pvgrub $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/103-pvgrub.done
