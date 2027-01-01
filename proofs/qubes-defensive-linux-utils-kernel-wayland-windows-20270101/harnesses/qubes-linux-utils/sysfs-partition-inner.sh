#!/bin/bash
# Runs inside a private mount namespace: attach a partitioned image to a loop
# device and print where the kernel lists the partition.
#
# usage: sysfs-partition-inner.sh IMAGE
set -o errexit -o nounset -o pipefail

mount -t tmpfs none /dev
mknod -m 666 /dev/null c 1 3
mknod /dev/loop-control c 10 237
for n in $(seq 0 63); do
   mknod "/dev/loop${n}" b 7 "${n}"
done

loopdev="$(losetup --find --show --partscan "$1")"
trap 'losetup -d "${loopdev}"' EXIT
part="${loopdev#/dev/}p1"
for _ in $(seq 1 50); do
   [ -e "/sys/class/block/${part}/partition" ] && break
   sleep 0.1
done
[ -e "/sys/class/block/${part}/partition" ] || exit 2
if [ -e "/sys/block/${part}" ]; then
   echo "in-sys-block"
else
   echo "not-in-sys-block"
fi
