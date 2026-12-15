#!/bin/bash
# mkuki.sh <tag>: build the no-hostonly initramfs and the unified Xen image as qubes-vmm-xen-unified's spec does
set -euo pipefail
TAG=${1:?tag}
KVER=6.18.66-2.qubes.fc41.x86_64
D=/root/r255/uki-$TAG
rm -rf "$D"; mkdir -p "$D"
{ echo "== UKI $TAG, dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0-linux dracut lvm2 xen-hypervisor; sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*; } | tee "$D/info.txt"
dracut --no-hostonly --kver $KVER "$D/initramfs.img" 2>&1 | tail -3
printf '[global]\n' > "$D/config"
/usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen.efi "$D/config" /boot/vmlinuz-$KVER "$D/initramfs.img" "$D/uki.efi"
rm -f /boot/uki-xen-signed-*.efi
cp "$D/uki.efi" /boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
{ sha256sum "$D/initramfs.img" "$D/uki.efi" /boot/uki-xen-signed-*.efi; objdump -h "$D/uki.efi" | grep -E ' \.(config|kernel|ramdisk) '
  echo "== no-hostonly initramfs: LVM and hook files"; lsinitrd "$D/initramfs.img" | grep -E "etc/lvm|qubes-lvm-devices|etc/hostname" || echo "(none)"; } | tee -a "$D/info.txt"
grub2-mkconfig -o /boot/grub2/grub.cfg > /dev/null 2>&1
grep -o "menuentry '[^']*Unified[^']*'.*\$menuentry_id_option '[^']*'" /boot/grub2/grub.cfg | head -3
df -h /boot | tail -1
