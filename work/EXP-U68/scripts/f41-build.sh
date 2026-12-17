#!/bin/bash
set -eu
dnf -q -y install gcc make python3 bison flex binutils diffutils findutils gzip >/dev/null 2>&1 || { echo "dnf failed"; exit 1; }
gcc --version | head -1
for arm in qbuild-4.19.6-9 qbuild-4.19.6-9-rev538; do
  cd /src/$arm
  cp /src/q43-4.19.6-9.config xen/.config
  make -s -C xen olddefconfig >/dev/null
  make -s -C xen -j12 >/w/build-$arm.log 2>&1 || { echo "BUILD-FAIL $arm"; tail -20 /w/build-$arm.log; exit 1; }
  cp xen/xen /w/boot-build/xen-$arm
  grep -E "^CONFIG_(DEBUG|SHADOW_PAGING|HVM|AMD|INTEL|PV)=" xen/.config | tr '\n' ' '; echo
  echo "BUILT $arm $(sha256sum xen/xen | cut -c1-64)"
done
