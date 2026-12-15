#!/bin/bash
# refreshcheck.sh: how LVM treats an initramfs-style devices file (no HOSTNAME or PRODUCT_UUID line) whose entry's
# device is missing, like dom0's LUKS container before the passphrase is typed. A scratch loop device carries the PVID
# named in the entry. Scratch devices files only; /etc/lvm/devices/system.devices is not touched (hash before/after).
set -u
cd /root/r255
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q lvm2)"
sha256sum /etc/lvm/devices/system.devices
truncate -s 64M pvcopy.img
LOOP=$(losetup -f --show pvcopy.img)
pvcreate --devices "$LOOP" -y "$LOOP" 2>&1 | tail -1
PVID=$(pvs --devices "$LOOP" --noheadings -o pv_uuid "$LOOP" | tr -d ' ')
echo "scratch PV $LOOP PVID=$PVID"
ENTRY="IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef"
for v in withpvid nopvid; do
  f=/etc/lvm/devices/r255-$v.devices
  if [ $v = withpvid ]; then printf 'VERSION=1.1.1\n%s PVID=%s\n' "$ENTRY" "${PVID//-/}" > $f; else printf 'VERSION=1.1.1\n%s\n' "$ENTRY" > $f; fi
  echo "== devices file r255-$v.devices:"; cat $f
  echo "-- pvs --devicesfile r255-$v.devices"
  pvs --devicesfile r255-$v.devices -o pv_name,pv_uuid 2>&1
  echo "-- the file afterwards:"; grep -v '^#' $f
  rm -f $f
done
wipefs -a -q "$LOOP"; losetup -d "$LOOP"; rm -f pvcopy.img
sha256sum /etc/lvm/devices/system.devices
echo REFRESHCHECK_DONE
