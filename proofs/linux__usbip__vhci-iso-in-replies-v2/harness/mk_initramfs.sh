#!/bin/bash
# mk_initramfs.sh TAG: build the guest initramfs for kernel variant TAG
set -euo pipefail
W=/srv/lanes/USBIP-YL-V2/w
TAG=$1
K=$W/k/$TAG
KREL=$(cat $W/k/base/kernel.release)
WORK=$(mktemp -d $W/initramfs-$TAG.XXXX)
mkdir -p $WORK/{bin,sbin,usr/bin,usr/sbin,usr/local/bin,usr/local/lib,etc,proc,sys,dev,tmp,run,lib/modules}
cp /usr/bin/busybox $WORK/bin/busybox
for app in $($WORK/bin/busybox --list); do [ "$app" = busybox ] || ln -sf /bin/busybox $WORK/bin/$app; done
cp $W/harness/bin/vattach $W/harness/bin/uvccap $W/harness/bin/uaccap $WORK/usr/local/bin/
cp $W/harness/isosg/isosg_test.ko $WORK/usr/local/lib/
cp -a $K/mods/lib/modules/$KREL $WORK/lib/modules/
rm -f $WORK/lib/modules/$KREL/build $WORK/lib/modules/$KREL/source
depmod -b $WORK $KREL
cp $W/harness/guest-init.sh $WORK/init
chmod +x $WORK/init
(cd $WORK && find . -print0 | cpio --null -o --format=newc 2>/dev/null | gzip -1 > $K/initramfs.cpio.gz)
rm -rf $WORK
ls -l $K/initramfs.cpio.gz
