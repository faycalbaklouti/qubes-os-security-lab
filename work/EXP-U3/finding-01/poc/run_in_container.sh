#!/bin/bash
# Runs inside fedora:41. Exercises the shipped (or fixed) 90-xen-efi.install
# against a fake efibootmgr that prints the real output formats of
# efibootmgr 17 (File(...)) and efibootmgr 18 (as shipped in R4.3.2 dom0).
set -u
SCRIPT=$1   # path to the 90-xen-efi.install under test
KVER=6.18.99-1.qubes.fc41.x86_64
rc_all=0
for fmt in efibootmgr17 efibootmgr18 efibootmgr18-optdata; do
  rm -rf /boot /fakebin; mkdir -p /boot/efi/EFI/qubes /fakebin
  echo kernel > /boot/vmlinuz-$KVER; echo initrd > /boot/initramfs-$KVER.img
  cat > /boot/efi/EFI/qubes/xen.cfg <<'CFG'
[global]
default=6.18.64-1.qubes.fc41.x86_64

[6.18.64-1.qubes.fc41.x86_64]
options=loglvl=all dom0_mem=min:1024M dom0_mem=max:4096M
kernel=vmlinuz-6.18.64-1.qubes.fc41.x86_64 root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-x rhgb
ramdisk=initramfs-6.18.64-1.qubes.fc41.x86_64.img
CFG
  case $fmt in
    efibootmgr17) path='/File(\EFI\qubes\xen.efi)' ;;
    efibootmgr18) path='/\EFI\qubes\xen.efi' ;;
    efibootmgr18-optdata) path='/\EFI\qubes\xen.efi0000424f' ;;
  esac
  {
    printf 'BootCurrent: 0000\nTimeout: 1 seconds\nBootOrder: 0000,0004\n'
    printf 'Boot0000* Qubes OS\tHD(1,GPT,431a8862-f938-4bc2-8e5a-12a44be8abfe,0x800,0x12c000)%s\n' "$path"
    printf '      dp: 04 01 2a 00 01 00 00 00 / 7f ff 04 00\n'
    printf 'Boot0004* UEFI OS\tHD(1,GPT,431a8862-f938-4bc2-8e5a-12a44be8abfe,0x800,0x12c000)/\\EFI\\BOOT\\BOOTX64.EFI0000424f\n'
  } > /fakebin/efibootmgr.out
  printf '#!/bin/sh\ncat /fakebin/efibootmgr.out\n' > /fakebin/efibootmgr; chmod +x /fakebin/efibootmgr
  echo "----- [$fmt] efibootmgr -v line:"; grep '^Boot0000' /fakebin/efibootmgr.out | cat -A | sed 's/\$$//'
  PATH=/fakebin:$PATH sh -x "$SCRIPT" add "$KVER" 2>trace.txt; rc=$?
  grep -m1 "EFI_DIR=" trace.txt
  echo "exit=$rc"
  if grep -q "^\[$KVER\]" /boot/efi/EFI/qubes/xen.cfg && grep -q "^default=$KVER" /boot/efi/EFI/qubes/xen.cfg \
     && [ -e /boot/efi/EFI/qubes/vmlinuz-$KVER ]; then
    echo "RESULT[$fmt]: PASS new kernel section added and made default"
  else
    echo "RESULT[$fmt]: FAIL xen.cfg NOT updated (still: $(grep ^default= /boot/efi/EFI/qubes/xen.cfg)); ESP files: $(ls /boot/efi/EFI/qubes | tr '\n' ' ')"
    rc_all=1
  fi
done
exit $rc_all
