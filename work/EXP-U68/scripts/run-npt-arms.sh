#!/bin/sh
L=/srv/lanes/EXP-U68/live
for a in "npt-4.19.6-7 $L/root-4.19.6-7/boot/xen-4.19.6.gz 4.19.6-7" \
         "npt-4.19.6-9 $L/root-4.19.6-9/boot/xen-4.19.6.gz 4.19.6-9" \
         "npt-qbuild-4.19.6-9 $L/boot-build/xen-qbuild-4.19.6-9 4.19.6-9" \
         "npt-qbuild-4.19.6-9-rev538 $L/boot-build/xen-qbuild-4.19.6-9-rev538 4.19.6-9" \
         "npt-4.22.0-1.18 $L/root-4.22.0-1.18/boot/xen-4.22.0.gz 4.22.0-1.18"; do
  set -- $a
  sh $L/bochs-arm.sh $1 $2 $L/boot/initramfs-gfnb-$3.cpio.gz 1500
done
echo NPT-ALL-DONE
