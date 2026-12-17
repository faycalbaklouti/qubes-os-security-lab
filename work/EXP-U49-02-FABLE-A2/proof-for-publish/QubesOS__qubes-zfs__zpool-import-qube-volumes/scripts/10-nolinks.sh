#!/bin/bash
LABEL=${1:?label}
echo "### 10-nolinks $LABEL $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
LIB=$(rpm -ql libzfs7 | grep 'libzfs\.so\.7\.')
echo "$(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} built on %{BUILDHOST}' libzfs7); $(sha256sum $LIB | cut -c1-16)"
EXT=$(readlink -f /dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_EXTDISK)
echo "=== a disk that udev has processed, with no udev flags and no links: a local rule clears its links"
echo 'SUBSYSTEM=="block", ENV{ID_SERIAL}=="0QEMU_QEMU_HARDDISK_EXTDISK", SYMLINK=""' > /etc/udev/rules.d/99-test-nolinks.rules
udevadm control --reload
udevadm trigger --action=change --settle ${EXT} ${EXT}1
for d in ${EXT} ${EXT}1; do
  mm=$(cat /sys/class/block/$(basename $d)/dev)
  echo "$d: udev record $(test -e /run/udev/data/b$mm && echo present || echo missing); DEVLINKS=[$(udevadm info --query=property --name=$d | sed -n 's/^DEVLINKS=//p')] $(udevadm info --query=property --name=$d | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG)=' | paste -sd' ')"
done
rm -f /run/blkid/blkid.tab
echo "# zpool import"
zpool import 2>&1 | grep -E 'pool:|sdb|extpool' | head -8
echo "extpool offered: $(zpool import 2>/dev/null | grep -c 'pool: extpool')"
rm -f /etc/udev/rules.d/99-test-nolinks.rules
udevadm control --reload
udevadm trigger --action=change --settle ${EXT} ${EXT}1
echo "after removing the rule: $(ls /dev/disk/by-id/ | grep -c EXTDISK) by-id links to the disk"
echo "NOLINKS_DONE $LABEL"
