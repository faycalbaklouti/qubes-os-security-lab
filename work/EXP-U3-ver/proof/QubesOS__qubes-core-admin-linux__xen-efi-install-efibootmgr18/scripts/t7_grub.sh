#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 7 regression: booted through GRUB (shim), no xen.efi as BootCurrent"
NEW=$(cat /root/t/NEWKVER); OLD=6.11.4-301.fc41.x86_64
efi_lines
echo "(a) ESP sdb1 at /boot/efi still has EFI/qubes/xen.cfg (existing fallback to /boot/efi/EFI/qubes applies to both versions)"
E=/boot/efi/EFI/qubes; cp $E/xen.cfg /root/r7.full
sed "/^\[$NEW\]/,/^ramdisk=/d; s/^default=.*/default=$OLD/" /root/r7.full > /root/r7.base
for s in shipped fixed; do
  cp /root/r7.base $E/xen.cfg; rm -f $E/vmlinuz-$NEW $E/initramfs-$NEW.img
  sh -x /root/t/$s-90-xen-efi.install add $NEW /boot/efi/x /lib/modules/$NEW/vmlinuz > /tmp/tr 2>&1; rc=$?
  printf '%-8s exit=%s EFI_DIR(awk)=%s result xen.cfg sha256=%s files=%s\n' $s $rc "$(grep -m1 '^+ EFI_DIR=' /tmp/tr)" "$(sha256sum < $E/xen.cfg | cut -c1-16)" "$(ls $E | tr '\n' ' ')"
done
cp /root/r7.full $E/xen.cfg
echo "(b) original Fedora ESP (sda2, no EFI/qubes) at /boot/efi: plugin must do nothing"
umount /boot/efi; mount /dev/sda2 /boot/efi; findmnt -no SOURCE /boot/efi
before=$(find /boot/efi -type f -exec sha256sum {} + | sort | sha256sum | cut -c1-16)
for s in shipped fixed; do
  for a in add remove; do
    sh /root/t/$s-90-xen-efi.install $a $NEW /boot/efi/x /lib/modules/$NEW/vmlinuz; rc=$?
    printf '%-8s %-6s exit=%s ESP tree hash %s -> %s\n' $s $a $rc $before $(find /boot/efi -type f -exec sha256sum {} + | sort | sha256sum | cut -c1-16)
  done
done
umount /boot/efi; mount /boot/efi; findmnt -no SOURCE /boot/efi
