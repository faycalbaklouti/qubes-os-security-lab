#!/bin/bash
# pool2.sh: add a second disk later, as a separate LVM thin pool the way the Qubes docs describe
set -eu
D=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_pool2disk
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"
pvcreate "$D"
vgcreate qubes_pool2 "$D"
lvcreate -y -T -l 90%FREE -n pool2 qubes_pool2
qvm-pool add pool2 lvm_thin -o volume_group=qubes_pool2 -o thin_pool=pool2
qvm-pool list
echo "== devices file after adding the disk"; cat /etc/lvm/devices/system.devices
vgs
