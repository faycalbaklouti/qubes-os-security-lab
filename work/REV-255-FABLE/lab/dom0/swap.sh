#!/bin/bash
# swap.sh stock|patched|reverted: install that qubes-core-dom0-linux build, then rebuild the hostonly initramfs
set -euo pipefail
cd /root/pr255
KVER=$(uname -r)
case $1 in
    stock) P="qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm" ;;
    patched) P="qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.1.pr255.fc41.x86_64.rpm" ;;
    reverted) P="qubes-core-dom0-linux-4.3.26-1.2.pr255rev.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.2.pr255rev.fc41.x86_64.rpm" ;;
    *) echo "usage: swap.sh stock|patched|reverted"; exit 2 ;;
esac
echo "== swap to $1 (dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id))"
# shellcheck disable=SC2086
rpm -Uvh --oldpackage --replacepkgs $P 2>&1 | tail -3
rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*
dracut -f "/boot/initramfs-$KVER.img" "$KVER"
cp "/boot/initramfs-$KVER.img" "/root/pr255/initramfs-hostonly-$1.img"
echo "== hostonly initramfs for $KVER: $(sha256sum "/boot/initramfs-$KVER.img" | cut -d' ' -f1)"
lsinitrd "/boot/initramfs-$KVER.img" | grep -E "etc/lvm|qubes-lvm-devices" || echo "(no etc/lvm and no hook in the image)"
