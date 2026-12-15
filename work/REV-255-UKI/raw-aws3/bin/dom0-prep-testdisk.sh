#!/bin/bash
# test-disk setup from dom0 (fallback: qubes in this triple-nested lab took over 600 s to start). LVM sees only the
# test disk (--devices), and writes the same layout a qube with the disk attached via qvm-block would write: an
# unencrypted VG named qubes_dom0 with root and swap LVs, and a test /sbin/init on root.
set -eux
D=$(readlink -f /dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_r255testdisk)
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) test disk=$D"
sha256sum /etc/lvm/devices/system.devices
pvcreate --devices "$D" -ff -y "$D"
vgcreate --devices "$D" r255test "$D"
lvcreate --devices "$D" -y -L 128M -n root r255test
lvcreate --devices "$D" -y -L 32M -n swap r255test
mkfs.ext4 -q -L r255testroot /dev/r255test/root
mkswap -L r255testswap /dev/r255test/swap
mkdir -p /mnt/r255test && mount /dev/r255test/root /mnt/r255test
mkdir -p /mnt/r255test/sbin /mnt/r255test/proc /mnt/r255test/dev /mnt/r255test/sys /mnt/r255test/run
install -m 0755 /root/r255/r255-test-init /mnt/r255test/sbin/init
ls -la /mnt/r255test/sbin
umount /mnt/r255test
vgchange --devices "$D" -an r255test
vgrename --devices "$D" r255test qubes_dom0
pvs --devices "$D" -o pv_name,pv_uuid,vg_name,vg_uuid
lvs --devices "$D" -o lv_name,vg_name,lv_size qubes_dom0
set +x
echo "== system.devices after (must be unchanged):"; sha256sum /etc/lvm/devices/system.devices
echo "== dom0's normal LVM view (devices file in use):"; pvs -o pv_name,vg_name,pv_uuid
echo PREP_TESTDISK_DONE
