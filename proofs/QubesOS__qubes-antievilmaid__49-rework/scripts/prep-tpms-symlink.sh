#!/bin/bash
# Replace aem/tpms on the AEM stick by a symlink (to /etc) before the next boot.
set -eu
S1=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0)
mkdir -p /mnt/s; mount "${S1}1" /mnt/s
mv /mnt/s/aem/tpms /mnt/s/aem/tpms.real; ln -s /etc /mnt/s/aem/tpms; ls -la /mnt/s/aem; umount /mnt/s
