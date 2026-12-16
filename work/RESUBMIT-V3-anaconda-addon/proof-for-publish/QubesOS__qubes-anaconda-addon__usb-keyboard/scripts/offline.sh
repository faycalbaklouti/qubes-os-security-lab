#!/bin/bash
# offline.sh <overlay.qcow2> <script-to-run-with-root-at-$MNT> : open the LUKS+LVM dom0 root of a stopped i3 disk
# and run a host-side script with MNT set. Read-only unless the script writes.
set -euo pipefail
DISK=$1; SCRIPT=$2
NBD=/dev/nbd7
export MNT=/mnt/i3root
LVMCFG='devices{filter=["a|^/dev/mapper/i3luks$|","r|.*|"] use_devicesfile=0}'
cleanup() {
  set +e
  mountpoint -q /mnt/i3boot && sudo umount /mnt/i3boot
  mountpoint -q $MNT && sudo umount $MNT
  sudo vgchange --config "$LVMCFG" -an >/dev/null 2>&1
  [ -e /dev/mapper/i3luks ] && sudo cryptsetup close i3luks
  sudo qemu-nbd -d $NBD >/dev/null
}
trap cleanup EXIT
sudo qemu-nbd -f qcow2 -c $NBD "$DISK"
sleep 2; sudo partprobe $NBD || true; sleep 1
printf qubeslab | sudo cryptsetup open ${NBD}p3 i3luks -d -
sudo vgscan --config "$LVMCFG" >/dev/null
sudo vgchange --config "$LVMCFG" -ay qubes_dom0 >/dev/null
sudo mkdir -p $MNT
sudo mount /dev/qubes_dom0/root $MNT
export BOOTMNT=/mnt/i3boot
sudo mkdir -p $BOOTMNT && sudo mount -o ro ${NBD}p2 $BOOTMNT
bash "$SCRIPT"
sync
