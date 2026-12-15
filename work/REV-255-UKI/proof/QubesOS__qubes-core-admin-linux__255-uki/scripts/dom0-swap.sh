#!/bin/bash
# swap.sh stock|patched|revert: install that qubes-core-dom0-linux build, then rebuild the hostonly initramfs
set -euo pipefail
cd /root/r255
case $1 in
  stock) P="qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm" ;;
  patched) P="qubes-core-dom0-linux-4.3.26-1.1.r255.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.1.r255.fc41.x86_64.rpm" ;;
  revert) P="qubes-core-dom0-linux-4.3.26-1.2.r255rev.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.2.r255rev.fc41.x86_64.rpm" ;;
  *) echo "usage: swap.sh stock|patched|revert"; exit 2 ;;
esac
echo "== swap to $1 (dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id))"
rpm -Uvh --oldpackage --replacepkgs $P 2>&1 | tail -3
rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*
dracut -f /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img 6.18.66-2.qubes.fc41.x86_64
echo "== hostonly initramfs 6.18.66-2: LVM and hook files"
lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img | grep -E "etc/lvm|qubes-lvm-devices" || echo "(none)"
