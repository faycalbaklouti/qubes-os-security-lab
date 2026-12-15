#!/bin/bash
# build the test disk on the lab-host host: unencrypted VG "qubes_dom0" (root + swap LVs) with a test /sbin/init on root,
# the same layout a qube with a second disk attached via qvm-block can write (qubes-issues#11407)
set -eux
W=/srv/qubes-lab/runs/REV-255-UKI
echo "host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) $(lvm version | head -1)"
cd $W/build
rm -f td.raw; truncate -s 1G td.raw
LOOP=$(sudo losetup -f --show td.raw)
sudo pvcreate --devices $LOOP -y $LOOP
sudo vgcreate --devices $LOOP qubes_dom0 $LOOP
sudo lvcreate --devices $LOOP -y -L 128M -n root qubes_dom0
sudo lvcreate --devices $LOOP -y -L 32M -n swap qubes_dom0
sudo mkfs.ext4 -q -L r255testroot /dev/qubes_dom0/root
sudo mkswap -L r255testswap /dev/qubes_dom0/swap
M=$(mktemp -d)
sudo mount /dev/qubes_dom0/root $M
sudo mkdir -p $M/sbin $M/proc $M/dev $M/sys $M/run $M/etc $M/usr/lib
sudo install -m 0755 $W/build/r255-test-init $M/sbin/init
printf 'NAME="r255 test root"\nID=r255test\nPRETTY_NAME="REV-255-UKI test root on the second disk"\n' | sudo tee $M/usr/lib/os-release > /dev/null
sudo ln -s ../usr/lib/os-release $M/etc/os-release
sudo ls -la $M/etc $M/usr/lib
sudo ls -la $M/sbin
sudo umount $M; rmdir $M
sudo pvs --devices $LOOP -o pv_name,pv_uuid,vg_name,vg_uuid
sudo lvs --devices $LOOP -o lv_name,vg_name,lv_size qubes_dom0
sudo vgchange --devices $LOOP -an qubes_dom0
sudo losetup -d $LOOP
qemu-img convert -f raw -O qcow2 td.raw testdisk-qubes_dom0.qcow2
rm -f td.raw
sha256sum testdisk-qubes_dom0.qcow2 build/r255-test-init 2>/dev/null || sha256sum testdisk-qubes_dom0.qcow2
echo TESTDISK_IMAGE_DONE
