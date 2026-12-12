#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 6 test: booted from the custom-dir entry; plugin add of the other installed kernel"
NEW=$(cat /root/t/NEWKVER); OLD=6.11.4-301.fc41.x86_64
C=/boot/efi/EFI/QubesOS
efibootmgr -v | grep -E -A2 '^(BootCurrent|Boot....\* Qubes custom)'
PATH=/root/old/f35/bin:$PATH efibootmgr -v | grep -E '^Boot....\* Qubes custom' | sed 's/^/efibootmgr-16+efivar-37: /'
cp $C/xen.cfg /root/custom.cfg.pristine; sha256sum /boot/efi/EFI/qubes/xen.cfg > /root/qubes.cfg.sum
for s in shipped fixed; do
  cp /root/custom.cfg.pristine $C/xen.cfg; rm -f $C/vmlinuz-$OLD $C/initramfs-$OLD.img
  sh -x /root/t/$s-90-xen-efi.install add $OLD /boot/efi/x /lib/modules/$OLD/vmlinuz > /tmp/tr 2>&1; rc=$?
  e=$(grep -m1 '^+ EFI_DIR=' /tmp/tr)
  if grep -q "^\[$OLD\]" $C/xen.cfg && [ -e $C/vmlinuz-$OLD ]; then res="UPDATED"; else res="NOT updated"; fi
  printf '%-8s exit=%s %s -> EFI/QubesOS/xen.cfg %s (%s); EFI/qubes/xen.cfg %s\n' $s $rc "$e" "$res" "$(grep ^default= $C/xen.cfg)" "$(sha256sum -c --quiet /root/qubes.cfg.sum >/dev/null 2>&1 && echo untouched || echo CHANGED)"
done
esp_state $C
cp /root/custom.cfg.pristine $C/xen.cfg; rm -f $C/vmlinuz-$OLD $C/initramfs-$OLD.img
efibootmgr -q -n 0009; efibootmgr | grep -E '^Boot(Next|Order)'
