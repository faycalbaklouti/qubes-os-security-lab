#!/bin/bash
# Regression: default R4.3 UEFI install boots GRUB (\EFI\qubes\grubx64.efi);
# BIOS install has no efibootmgr data. Behaviour must not change.
set -u
SCRIPT=$1; KVER=6.18.99-1.qubes.fc41.x86_64
for case in grub-no-xencfg grub-with-leftover-xencfg legacy-bios; do
  rm -rf /boot /fakebin; mkdir -p /boot/efi/EFI/qubes /fakebin
  echo k > /boot/vmlinuz-$KVER; echo i > /boot/initramfs-$KVER.img
  if [ $case = legacy-bios ]; then
    printf '#!/bin/sh\necho "EFI variables are not supported on this system." >&2; exit 2\n' > /fakebin/efibootmgr
  else
    printf 'BootCurrent: 0001\nBoot0001* Qubes\tHD(1,GPT,431a8862-f938-4bc2-8e5a-12a44be8abfe,0x800,0x12c000)/\\EFI\\qubes\\grubx64.efi\n' > /fakebin/out
    printf '#!/bin/sh\ncat /fakebin/out\n' > /fakebin/efibootmgr
  fi
  chmod +x /fakebin/efibootmgr
  [ $case = grub-with-leftover-xencfg ] && printf '[global]\ndefault=old\n\n[old]\nkernel=vmlinuz-old x\nramdisk=initramfs-old.img\n' > /boot/efi/EFI/qubes/xen.cfg
  PATH=/fakebin:$PATH sh "$SCRIPT" add "$KVER"; rc=$?
  echo "RESULT[$case]: exit=$rc files=[$(ls /boot/efi/EFI/qubes | tr '\n' ' ')] default=[$(grep -s ^default= /boot/efi/EFI/qubes/xen.cfg)]"
done
