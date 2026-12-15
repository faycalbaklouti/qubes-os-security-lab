#!/bin/bash
# pool2.sh: add a second disk later, as a separate LVM thin pool the way the Qubes docs describe, and a qube on it
set -eu
D=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_r255pool2
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"
pvcreate "$D"
vgcreate qubes_pool2 "$D"
lvcreate -y -T -l 90%FREE -n pool2 qubes_pool2
qvm-pool add pool2 lvm_thin -o volume_group=qubes_pool2,thin_pool=pool2
qvm-create -P pool2 --class AppVM --template fedora-44-xfce --label blue --property netvm="" --property memory=600 --property maxmem=600 e2e-rev255-pool2vm
qvm-prefs e2e-rev255-pool2vm qrexec_timeout 1800
qvm-volume list e2e-rev255-pool2vm
echo "== devices file after adding the disk"; cat /etc/lvm/devices/system.devices
echo "== dracut --print-cmdline after adding the disk"; dracut --print-cmdline 2>&1
