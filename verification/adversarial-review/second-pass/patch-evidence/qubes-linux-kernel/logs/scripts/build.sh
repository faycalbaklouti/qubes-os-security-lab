#!/bin/bash
set -u
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch; I=$(dirname $S); L=$I/logs
KREL=7.3.5-1.qubes.x86_64
OBJS="drivers/xen/xen-pciback/conf_space.o drivers/net/xen-netback/netback.o drivers/block/xen-blkback/xenbus.o drivers/xen/evtchn.o drivers/xen/gntalloc.o"
DIRS="drivers/xen/ drivers/net/xen-netback/ drivers/block/xen-blkback/"
for side in main final; do
  W=$S/wt-$side; T=$S/rpm-$side
  rm -rf $T; mkdir -p $T/SOURCES $T/SPECS $T/BUILD $T/RPMS $T/SRPMS
  for f in $W/*; do [ -f "$f" ] && [ ! -L "$f" ] && cp -a "$f" $T/SOURCES/; done
  ln -s $S/wt-main/linux-7.3.5.tar $T/SOURCES/linux-7.3.5.tar
  for m in dummy-psu dummy-backlight v4l2loopback; do tar -czf $T/SOURCES/$m.tar.gz -C $S/wt-main $m; done
  sed -e 's/@VERSION@/7.3.5/g' -e 's/@REL@/1/g' -e 's/@dummy-psu@/dummy-psu.tar.gz/' -e 's/@dummy-backlight@/dummy-backlight.tar.gz/' -e 's/@v4l2loopback@/v4l2loopback.tar.gz/' -e 's/^@CHANGELOG@$//' $W/kernel.spec.in > $T/SPECS/kernel.spec
  echo "STAGE rpmbuild-bp $side $(date -u +%T)"
  { echo "# spec: $W/kernel.spec.in ($(git -C $W log -1 --format='%h %s'))"; echo "# command: rpmbuild -bp --nodeps --define '_topdir $T' kernel.spec"; } > $L/rpmbuild-bp-$side.log
  rpmbuild -bp --nodeps --define "_topdir $T" $T/SPECS/kernel.spec >> $L/rpmbuild-bp-$side.log 2>&1
  echo "# exit status: $?" >> $L/rpmbuild-bp-$side.log
  tail -1 $L/rpmbuild-bp-$side.log
  KB=$T/BUILD/kernel-latest-7.3.5
  M="make -C $KB/linux-7.3.5 O=$KB/linux-obj KERNELRELEASE=$KREL -j32"
  echo "STAGE prepare $side $(date -u +%T)"
  $M prepare > $L/build-prepare-$side.log 2>&1; echo "# exit status: $?" >> $L/build-prepare-$side.log
  echo "STAGE objects $side $(date -u +%T)"
  { echo "# $(gcc --version | head -1)"; echo "# command: $M $OBJS"; $M $OBJS 2>&1; echo "# exit status: $?"; } > $L/build-touched-objects-$side.log
  { echo "# command: $M $DIRS"; $M $DIRS 2>&1; echo "# exit status: $?"; } > $L/build-xen-driver-dirs-$side.log
  { echo "# command: $M W=1 $OBJS"; $M W=1 $OBJS 2>&1; echo "# exit status: $?"; } > $L/build-touched-objects-W1-$side.log
  for f in build-touched-objects build-xen-driver-dirs build-touched-objects-W1; do echo "$side $f: $(tail -1 $L/$f-$side.log) warnings=$(grep -c 'warning:' $L/$f-$side.log)"; done
done
echo "BUILD_DONE $(date -u +%T)"
