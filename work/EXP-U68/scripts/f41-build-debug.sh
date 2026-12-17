#!/bin/bash
set -eu
dnf -q -y install gcc make python3 bison flex binutils diffutils findutils gzip >/dev/null 2>&1 || { echo "dnf failed"; exit 1; }
for arm in qbuild-4.19.6-9 qbuild-4.19.6-9-rev538; do
  cd /src/$arm
  cp /src/q43-4.19.6-9.config xen/.config
  sed -i 's/^# CONFIG_DEBUG is not set$/CONFIG_DEBUG=y/' xen/.config
  make -s -C xen olddefconfig >/dev/null
  grep -E "^CONFIG_DEBUG=" xen/.config
  make -s -C xen -j12 >/w/build-$arm-debug.log 2>&1 || { echo "BUILD-FAIL $arm"; tail -20 /w/build-$arm-debug.log; exit 1; }
  cp xen/xen /w/boot/xen-$arm-debug
  echo "BUILT $arm-debug $(sha256sum xen/xen | cut -c1-64)"
done
