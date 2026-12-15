#!/bin/bash
# setarg.sh on|off: add or remove rd.qubes.lvm_device= in GRUB_CMDLINE_LINUX the way a Salt state appends an
# option, then regenerate grub.cfg
set -euo pipefail
sed -i '/rd.qubes.lvm_device=/d' /etc/default/grub
if [ "$1" = on ]; then
  echo "GRUB_CMDLINE_LINUX=\"\$GRUB_CMDLINE_LINUX $(cat /root/r255/lvm-device-args.txt)\"" >> /etc/default/grub
fi
grep -n '^GRUB_CMDLINE_LINUX' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg > /dev/null 2>&1
echo "grub.cfg lines with rd.qubes.lvm_device=: $(grep -c 'rd.qubes.lvm_device=' /boot/grub2/grub.cfg || true)"
[ -e /dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_r255esp-part1 ] && bash /root/r255/espfix.sh
