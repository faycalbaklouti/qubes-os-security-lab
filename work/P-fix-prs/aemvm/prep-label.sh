#!/bin/bash
# Give the AEM stick the label aem/../../../lib (ext4 labels may contain "/").
set -eu
S1=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0)
e2label "${S1}1" 'aem/../../../lib'; udevadm settle
lsblk -o NAME,LABEL,UUID "${S1}1"
