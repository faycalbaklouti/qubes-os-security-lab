#!/bin/bash
# mkuki.sh <tag>: build the no-hostonly initramfs and the unified Xen image from the installed
# package, as the qubes-vmm-xen-unified spec does (no signature: there is no Qubes key here)
set -euo pipefail
TAG=${1:?tag}
KVER=$(uname -r)
D=/root/pr255/uki-$TAG
rm -rf "$D"; mkdir -p "$D"
{ echo "== unified image $TAG, dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0-linux dracut lvm2 xen-hypervisor; sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*; } | tee "$D/info.txt"
dracut --no-hostonly --kver "$KVER" "$D/initramfs.img" 2>&1 | tail -3
printf '[global]\n' > "$D/config"
/usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen.efi "$D/config" "/boot/vmlinuz-$KVER" "$D/initramfs.img" "$D/uki.efi"
{ sha256sum "$D/initramfs.img" "$D/uki.efi"; objdump -h "$D/uki.efi" | grep -E ' \.(config|kernel|ramdisk) '
  echo "== no-hostonly initramfs: LVM, hook, crypttab and hostname files"
  lsinitrd "$D/initramfs.img" | grep -E "etc/lvm|qubes-lvm-devices|etc/crypttab|etc/hostname" || echo "(none)"; } | tee -a "$D/info.txt"
df -h /root | tail -1
