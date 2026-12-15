#!/bin/bash
set -euo pipefail
W=/srv/lanes/USBIP-YL-V3/w
cd $W
exec >>$W/logs/build.log 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if [ ! -d linux/.git ]; then
  git init -q linux
  git -C linux fetch -q --depth 1 https://github.com/torvalds/linux.git 09a36f3815fa2b8b490d085bd52abe1817fe9b25
  git -C linux checkout -q FETCH_HEAD
  git -C linux checkout -q -b base
  git -C linux config user.name lab; git -C linux config user.email lab@localhost
fi
cd linux
git log -1 --format='HEAD %H %s'
cp $W/kernel.config.published .config
make olddefconfig >/dev/null
if cmp -s $W/kernel.config.published .config; then echo "CONFIG identical to the published v1-run .config"; else echo "CONFIG differs:"; diff $W/kernel.config.published .config | head -40; fi
KREL=$(cat $W/k/base/kernel.release)
M=$W/linux/drivers/usb/usbip
echo "== modules_prepare start $(date -u +%T) KREL=$KREL"
nice -n 10 make -j8 KERNELRELEASE=$KREL modules_prepare >$W/logs/make-prepare.log 2>&1 || { echo PREPARE_FAILED; tail -30 $W/logs/make-prepare.log; exit 1; }
build_usbip() {
  local out=$1
  nice -n 10 make -j8 KERNELRELEASE=$KREL KBUILD_MODPOST_WARN=1 M=$M modules >$W/logs/make-usbip-$out.log 2>&1 || { echo "MAKE_FAILED $out"; tail -30 $W/logs/make-usbip-$out.log; exit 1; }
  rm -rf $W/k/inst-$out
  make -s KERNELRELEASE=$KREL M=$M INSTALL_MOD_PATH=$W/k/inst-$out INSTALL_MOD_DIR=kernel/drivers/usb/usbip INSTALL_MOD_STRIP=1 modules_install >$W/logs/install-$out.log 2>&1 || { echo "INSTALL_FAILED $out"; tail -20 $W/logs/install-$out.log; exit 1; }
  echo "-- $out vermagic=$(modinfo -F vermagic $W/k/inst-$out/lib/modules/$KREL/kernel/drivers/usb/usbip/vhci-hcd.ko)"
  (cd $W/k/inst-$out/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
}
build_usbip mainline-rebuild
echo "-- md5 of the base kit modules (V2 lane full-tree build):"
(cd $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
for f in usbip-core.ko usbip-host.ko vhci-hcd.ko; do
  if cmp -s $W/k/inst-mainline-rebuild/lib/modules/$KREL/kernel/drivers/usb/usbip/$f $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/$f; then echo "IDENTICAL $f"; else echo "DIFFERENT $f"; fi
done
echo "== mainline usbip rebuild done $(date -u +%T)"
git checkout -q -B v3 base
if ! git am -q $W/patches/v3.mbox; then echo GIT_AM_FAILED; git am --abort || true; exit 1; fi
git log --format='%h %an: %s' -3 | tee $W/k/git-log-yl-v3.txt
git diff base --stat | tee $W/k/diffstat-yl-v3.txt
build_usbip yl-v3
rm -rf $W/k/yl-v3; mkdir -p $W/k/yl-v3
cp -a $W/k/base/mods $W/k/yl-v3/mods
cp $W/k/inst-yl-v3/lib/modules/$KREL/kernel/drivers/usb/usbip/*.ko $W/k/yl-v3/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/
(cd $W/k/yl-v3/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && echo "-- yl-v3 kit:" && md5sum *.ko)
if make KERNELRELEASE=$KREL W=1 drivers/usb/usbip/usbip_common.o drivers/usb/usbip/vhci_rx.o >$W/logs/w1-v3.log 2>&1; then echo "W1 build ok"; else echo "W1 build failed rc=$?"; fi
grep -E "warning|error" $W/logs/w1-v3.log | head -20 || true
if ./scripts/checkpatch.pl --strict $W/patches/v3.mbox >$W/logs/checkpatch-v3.log 2>&1; then echo "checkpatch ok"; else echo "checkpatch rc=$?"; fi
tail -8 $W/logs/checkpatch-v3.log
git checkout -q base
echo "== all done $(date -u +%FT%TZ)"
