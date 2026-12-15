#!/bin/bash
# build_variants.sh: our RFC v2 series, Yongjin Lee's patch, and full reverts of each,
# built as module sets for the unchanged base kernel image.
set -euo pipefail
W=/srv/e2e/usbip-yl
cd $W/linux
exec >>$W/logs/build-variants.log 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
KREL=$(cat $W/k/base/kernel.release)
mk() {
  local tag=$1
  make -j26 KERNELRELEASE=$KREL modules >$W/logs/make-$tag.log 2>&1 || { echo "MAKE_FAILED $tag"; tail -30 $W/logs/make-$tag.log; exit 1; }
  rm -rf $W/k/$tag; mkdir -p $W/k/$tag
  make -s KERNELRELEASE=$KREL INSTALL_MOD_PATH=$W/k/$tag/mods INSTALL_MOD_STRIP=1 modules_install
  git log --format='%h %an: %s' -6 > $W/k/$tag/git-log.txt
  git diff base --stat > $W/k/$tag/diffstat.txt || true
  echo "-- $tag vermagic=$(modinfo -F vermagic $W/k/$tag/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/vhci-hcd.ko)"
  (cd $W/k/$tag/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
}
git checkout -q base
git checkout -q -B v2 base
git am -q $W/patches/v2/0001-*.patch $W/patches/v2/0002-*.patch $W/patches/v2/0003-*.patch $W/patches/v2/0004-*.patch
mk v2
git checkout -q -B v2-revert v2
git revert --no-edit HEAD~4..HEAD >/dev/null
git diff --quiet base -- drivers/usb/usbip && echo "v2-revert: drivers/usb/usbip identical to base"
mk v2-revert
git checkout -q -B yl base
git am -q $W/patches/yl/yl.mbox
mk yl
git checkout -q -B yl-revert yl
git revert --no-edit HEAD >/dev/null
git diff --quiet base -- drivers/usb/usbip && echo "yl-revert: drivers/usb/usbip identical to base"
mk yl-revert
git checkout -q base
make -j26 KERNELRELEASE=$KREL modules >$W/logs/make-base-again.log 2>&1
echo "-- base vermagic=$(modinfo -F vermagic $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/vhci-hcd.ko)"
(cd $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
sha256sum vmlinux arch/x86/boot/bzImage
cat $W/k/base/sha256.txt
make -C $W/linux M=$W/harness/isosg KERNELRELEASE=$KREL modules > $W/logs/make-isosg.log 2>&1 || { echo ISOSG_BUILD_FAILED; tail -20 $W/logs/make-isosg.log; exit 1; }
echo "-- isosg vermagic=$(modinfo -F vermagic $W/harness/isosg/isosg_test.ko)"
for t in base v2 v2-revert yl yl-revert; do $W/harness/mk_initramfs.sh $t; done
echo "== done $(date -u +%FT%TZ)"
