#!/bin/bash
# qubes-issues#9890 setup (lane IF1): one PCI and one block assignment on throwaway qubes that are never started
echo "### host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) (nested Qubes OS 4.3.2 lab if1 on lab host, KSM on at L0)"
rpm -q qubes-core-admin-client python3-qubesadmin
D=/root/completion-20261212/IF1; mkdir -p $D
set -x
qvm-check -q e2e-if1-pci 2>/dev/null || { qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-pci && qvm-prefs e2e-if1-pci virt_mode hvm && qvm-pci assign --required e2e-if1-pci dom0:00_1f.3; }
qvm-check -q e2e-if1-blk 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if1-blk
[ -f $D/blk.img ] || truncate -s 16M $D/blk.img
losetup -j $D/blk.img | grep -q . || losetup -f --show $D/blk.img
loop=$(losetup -j $D/blk.img | cut -d: -f1 | head -1); loop=${loop#/dev/}
for i in $(seq 30); do qvm-block ls dom0 | grep -q "dom0:$loop" && break; sleep 1; done
qvm-block ls dom0
qvm-block ls -s e2e-if1-blk | grep -q '\*' || qvm-block assign e2e-if1-blk dom0:$loop
set +x
qvm-pci ls -s e2e-if1-pci; qvm-block ls -s e2e-if1-blk
