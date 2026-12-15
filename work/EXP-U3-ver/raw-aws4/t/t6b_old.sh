#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 6b: same custom-dir boot (BootCurrent 000B), old efibootmgr-16 + efivar-37 output"
OLD=6.11.4-301.fc41.x86_64; C=/boot/efi/EFI/QubesOS
for s in shipped fixed; do
  cp /root/custom.cfg.pristine $C/xen.cfg; rm -f $C/vmlinuz-$OLD $C/initramfs-$OLD.img
  PATH=/root/old/f35/bin:$PATH sh -x /root/t/$s-90-xen-efi.install add $OLD /boot/efi/x /lib/modules/$OLD/vmlinuz > /tmp/tr 2>&1; rc=$?
  e=$(grep -m1 '^+ EFI_DIR=' /tmp/tr)
  if grep -q "^\[$OLD\]" $C/xen.cfg && [ -e $C/vmlinuz-$OLD ]; then res="UPDATED"; else res="NOT updated"; fi
  printf '%-8s exit=%s %s -> EFI/QubesOS/xen.cfg %s\n' $s $rc "$e" "$res"
done
cp /root/custom.cfg.pristine $C/xen.cfg; rm -f $C/vmlinuz-$OLD $C/initramfs-$OLD.img
