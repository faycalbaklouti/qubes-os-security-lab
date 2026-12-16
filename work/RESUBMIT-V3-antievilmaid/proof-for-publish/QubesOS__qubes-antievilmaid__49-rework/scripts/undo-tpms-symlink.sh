#!/bin/bash
set -eu
S1=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0)
mkdir -p /mnt/s; mount "${S1}1" /mnt/s
echo "--- aem/tpms on the stick after the boot:"; ls -la /mnt/s/aem; file /mnt/s/aem/tpms
rm -rf /mnt/s/aem/tpms; mv /mnt/s/aem/tpms.real /mnt/s/aem/tpms; ls -la /mnt/s/aem; umount /mnt/s
