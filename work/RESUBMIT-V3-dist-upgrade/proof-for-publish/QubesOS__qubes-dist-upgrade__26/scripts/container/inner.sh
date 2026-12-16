#!/bin/bash
# Runs in the container: the stage 5 block of each script, cut from the script itself, on an existing, empty devices file.
set -u
dnf -q -y install lvm2 > /dev/null 2>&1
rpm -q lvm2
printf 'devices {\n\tobtain_device_list_from_udev = 0\n}\nactivation {\n\tudev_sync = 0\n\tudev_rules = 0\n}\n' >> /etc/lvm/lvmlocal.conf
echo "## The device-mapper lines come from the container, which has no /dev/mapper/control; none of these commands needs it."
pvcreate -q --devicesfile "" "$PART" && vgcreate -q --devicesfile "" testvg "$PART" || exit 1
echo "## volume groups LVM finds when it ignores the devices file:"
vgs --devicesfile "" --noheadings -o vg_name,pv_name
for arm in main branch; do
    echo
    echo "=== $arm: stage 5 block, the devices file exists and is empty"
    mkdir -p /etc/lvm/devices
    : > /etc/lvm/devices/system.devices
    awk '/Creating LVM devices cache/{f=1} /Updating PCI device IDs/{f=0} f' "/work/$arm-qubes-dist-upgrade-r4.3.sh" > /tmp/block.sh
    echo "   block: $(grep -c '' /tmp/block.sh) lines cut from $arm-qubes-dist-upgrade-r4.3.sh"
    bash -x /tmp/block.sh 2>&1 | sed -e 's/^/   | /' -e 's/PRODUCT_UUID=[0-9a-f-]*/PRODUCT_UUID=<removed>/'
    echo "   entries in the devices file afterwards: $(grep -c '^IDTYPE=' /etc/lvm/devices/system.devices)"
    grep '^IDTYPE=' /etc/lvm/devices/system.devices | sed 's/^/      /'
done
