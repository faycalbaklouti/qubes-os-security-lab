#!/bin/bash
# sriov-verify: fetch pristine kernels and build test kernels (build host). Logs: /srv/work/sriov-verify/logs/build-*.log
set -u
R=/srv/work/sriov-verify
mkdir -p $R/src $R/out $R/logs
cd $R/src
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
# 6.18.66 from cdn.kernel.org, checksum-verified
if [ ! -d linux-6.18.66 ]; then
  curl -s -f -m 600 -O https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.66.tar.xz || { echo FETCH_6_18_FAIL; exit 1; }
  curl -s -f -m 60 -o sha256sums.asc https://cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc
  grep ' linux-6.18.66.tar.xz$' sha256sums.asc > v618.sha256
  sha256sum -c v618.sha256 || { echo SHA_6_18_FAIL; exit 1; }
  tar -xf linux-6.18.66.tar.xz && rm -f linux-6.18.66.tar.xz
fi
# mainline from the GitHub mirror of torvalds/linux (shallow)
if [ ! -d linux-mainline ]; then
  git clone -q --depth 1 https://github.com/torvalds/linux.git linux-mainline || { echo CLONE_FAIL; exit 1; }
fi
( cd linux-mainline && echo "mainline HEAD $(git rev-parse HEAD) $(git log -1 --format=%cI) $(make -s kernelversion)" )
sha256sum linux-mainline/drivers/net/ethernet/intel/igb/igb_main.c linux-6.18.66/drivers/net/ethernet/intel/igb/igb_main.c
cat > $R/src/sriov-verify.config <<'EOF'
CONFIG_PCI_IOV=y
CONFIG_PCIEPORTBUS=y
CONFIG_NET_VENDOR_INTEL=y
CONFIG_PTP_1588_CLOCK=y
CONFIG_IGB=y
CONFIG_IGBVF=y
CONFIG_MACVLAN=y
CONFIG_VLAN_8021Q=y
CONFIG_VIRTIO=y
CONFIG_VIRTIO_PCI=y
CONFIG_VIRTIO_NET=y
CONFIG_PACKET=y
CONFIG_DEVTMPFS=y
CONFIG_DEVTMPFS_MOUNT=y
CONFIG_BLK_DEV_INITRD=y
CONFIG_RD_GZIP=y
CONFIG_SERIAL_8250=y
CONFIG_SERIAL_8250_CONSOLE=y
CONFIG_MAGIC_SYSRQ=y
CONFIG_IKCONFIG=y
CONFIG_IKCONFIG_PROC=y
EOF
kbuild() { # $1 tree dir, $2 build dir
  mkdir -p $2
  make -s -C $1 O=$2 defconfig >/dev/null
  $1/scripts/kconfig/merge_config.sh -m -O $2 $2/.config $R/src/sriov-verify.config >/dev/null
  make -s -C $1 O=$2 olddefconfig >/dev/null
  for o in PCI_IOV IGB IGBVF MACVLAN VIRTIO_NET PACKET; do grep -q "^CONFIG_$o=y" $2/.config || echo "CONFIG_MISSING $o in $2"; done
  nice -n 19 make -s -C $1 O=$2 -j14 bzImage
}
( kbuild $R/src/linux-6.18.66 $R/build/v6.18.66 > $R/logs/build-6.18.66.log 2>&1; echo "rc=$?" >> $R/logs/build-6.18.66.log; cp $R/build/v6.18.66/arch/x86/boot/bzImage $R/out/v6.18.66-stock.bzImage 2>/dev/null ) &
( kbuild $R/src/linux-mainline $R/build/mainline > $R/logs/build-mainline.log 2>&1; echo "rc=$?" >> $R/logs/build-mainline.log; cp $R/build/mainline/arch/x86/boot/bzImage $R/out/mainline-stock.bzImage 2>/dev/null ) &
wait
ls -la $R/out
echo BUILD_DONE
