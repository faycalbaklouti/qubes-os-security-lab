#!/bin/bash
set -euo pipefail
W=/srv/lanes/USBIP-YL-V2/w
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
echo "== make base start $(date -u +%T)"
time nice -n 10 make -j16 bzImage modules >$W/logs/make-base.log 2>&1 || { echo MAKE_FAILED; tail -40 $W/logs/make-base.log; exit 1; }
mkdir -p $W/k/base
cp arch/x86/boot/bzImage $W/k/base/; cp .config $W/k/base/kernel.config; make -s kernelrelease > $W/k/base/kernel.release
rm -rf $W/k/base/mods; make -s INSTALL_MOD_PATH=$W/k/base/mods INSTALL_MOD_STRIP=1 modules_install
sha256sum vmlinux arch/x86/boot/bzImage | tee $W/k/base/sha256.txt
KREL=$(cat $W/k/base/kernel.release)
echo "-- base vermagic=$(modinfo -F vermagic $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/vhci-hcd.ko)"
(cd $W/k/base/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
echo "== base done $(date -u +%FT%TZ) release=$KREL"
git checkout -q -B v2 base
if ! git am -q $W/patches-v2.mbox; then echo GIT_AM_FAILED; git am --abort || true; exit 1; fi
rm -rf $W/k/v2; mkdir -p $W/k/v2
git log --format='%h %an: %s' -3 > $W/k/v2/git-log.txt
git diff base --stat > $W/k/v2/diffstat.txt
cat $W/k/v2/git-log.txt $W/k/v2/diffstat.txt
nice -n 10 make -j16 KERNELRELEASE=$KREL modules >$W/logs/make-v2.log 2>&1 || { echo "MAKE_FAILED v2"; tail -30 $W/logs/make-v2.log; exit 1; }
make -s KERNELRELEASE=$KREL INSTALL_MOD_PATH=$W/k/v2/mods INSTALL_MOD_STRIP=1 modules_install
echo "-- v2 vermagic=$(modinfo -F vermagic $W/k/v2/mods/lib/modules/$KREL/kernel/drivers/usb/usbip/vhci-hcd.ko)"
(cd $W/k/v2/mods/lib/modules/$KREL/kernel/drivers/usb/usbip && md5sum *.ko)
if make KERNELRELEASE=$KREL W=1 drivers/usb/usbip/usbip_common.o drivers/usb/usbip/vhci_rx.o >$W/logs/w1-v2.log 2>&1; then echo "W1 build ok"; else echo "W1 build failed rc=$?"; fi
grep -E "warning|error" $W/logs/w1-v2.log | head -20 || true
if ./scripts/checkpatch.pl --strict $W/patches-v2.mbox >$W/logs/checkpatch-v2.log 2>&1; then echo "checkpatch ok"; else echo "checkpatch rc=$?"; fi
tail -5 $W/logs/checkpatch-v2.log
make -C $W/linux M=$W/harness/isosg KERNELRELEASE=$KREL modules > $W/logs/make-isosg.log 2>&1 || { echo ISOSG_BUILD_FAILED; tail -20 $W/logs/make-isosg.log; exit 1; }
echo "-- isosg vermagic=$(modinfo -F vermagic $W/harness/isosg/isosg_test.ko)"
git checkout -q base
mkdir -p $W/harness/bin
for b in vattach uvccap uaccap; do gcc -O2 -static -Wall -o $W/harness/bin/$b $W/harness/$b.c; done
ls -l $W/harness/bin
for t in base v2; do $W/harness/mk_initramfs.sh $t; done
echo "== all done $(date -u +%FT%TZ)"
