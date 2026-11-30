#!/bin/bash
set -u
S=/srv/qubes-lab/runs/2026-11-30-hostile2/improve/qubes-linux-kernel/scratch; I=$(dirname $S); L=$I/logs
KREL=7.3.5-1.qubes.x86_64
OBJS="drivers/xen/xen-pciback/conf_space.o drivers/net/xen-netback/netback.o drivers/block/xen-blkback/xenbus.o drivers/xen/evtchn.o drivers/xen/gntalloc.o"
DIRS="drivers/xen/ drivers/net/xen-netback/ drivers/block/xen-blkback/"
SETUP="--enable CONFIG_DEBUG_INFO_NONE --disable CONFIG_DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT --disable CONFIG_DEBUG_INFO"
for side in main final; do
  KB=$S/rpm-$side/BUILD/kernel-latest-7.3.5
  cd $KB/linux-obj
  # the %prep steps after gen-config (kernel.spec.in lines 205-208)
  ../linux-7.3.5/scripts/config --set-str CONFIG_LOCALVERSION -1.qubes.x86_64 $SETUP
  ../linux-7.3.5/scripts/config --set-str CONFIG_BUILD_SALT "$KREL" $SETUP
  M="make -C $KB/linux-7.3.5 O=$KB/linux-obj KERNELRELEASE=$KREL -j32"
  { echo "# command: $M prepare scripts"; $M prepare scripts 2>&1; echo "# exit status: $?"; } > $L/build-prepare-$side.log
  echo "$side kernelrelease: $($M -s kernelrelease 2>/dev/null)"
  { echo "# $(gcc --version | head -1)"; echo "# config: $KB/linux-obj/.config"; echo "# command: $M $OBJS"; $M $OBJS 2>&1; echo "# exit status: $?"; } > $L/build-touched-objects-$side.log
  { echo "# command: $M $DIRS"; $M $DIRS 2>&1; echo "# exit status: $?"; } > $L/build-xen-driver-dirs-$side.log
  { echo "# command: $M W=1 $OBJS"; $M W=1 $OBJS 2>&1; echo "# exit status: $?"; } > $L/build-touched-objects-W1-$side.log
  for f in build-prepare build-touched-objects build-xen-driver-dirs build-touched-objects-W1; do echo "$side $f: $(tail -1 $L/$f-$side.log) warnings=$(grep -c 'warning:' $L/$f-$side.log) errors=$(grep -c 'error:' $L/$f-$side.log)"; done
  echo "$side module objects: $(cd $KB/linux-obj && ls drivers/xen/xen-evtchn.o drivers/xen/xen-gntalloc.o drivers/xen/xen-pciback/xen-pciback.o drivers/net/xen-netback/xen-netback.o drivers/block/xen-blkback/xen-blkback.o 2>&1 | tr '\n' ' ')"
done
{ echo "# key options of the generated .config (final branch)"; grep -n -E '^CONFIG_(XEN_NETDEV_BACKEND|XEN_BLKDEV_BACKEND|XEN_PCIDEV_BACKEND|XEN_DEV_EVTCHN|XEN_GRANT_DEV_ALLOC|XEN_PRIVCMD|PREEMPT|PANIC_ON_OOPS|LOCALVERSION|DEBUG_INFO_NONE)=|XEN_VIRTIO|XEN_PRIVCMD_EVENTFD|GCC_PLUGIN' $S/rpm-final/BUILD/kernel-latest-7.3.5/linux-obj/.config; echo "# grep XEN_PRIVCMD_EVENTFD .config: $(grep -c XEN_PRIVCMD_EVENTFD $S/rpm-final/BUILD/kernel-latest-7.3.5/linux-obj/.config) lines"; } > $L/build-config-check.log
cmp -s $S/rpm-main/BUILD/kernel-latest-7.3.5/linux-obj/.config $S/rpm-final/BUILD/kernel-latest-7.3.5/linux-obj/.config && echo "configs identical (main vs final)" || echo "configs differ"
echo BUILD2_DONE
