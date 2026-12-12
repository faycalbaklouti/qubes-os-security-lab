#!/bin/bash
set -ex
W=/srv/test
mkdir -p $W/build && cd $W/build
hostname; cat /proc/sys/kernel/random/boot_id; date -u
[ -d qcl ] || git clone -q -b release4.3 https://github.com/QubesOS/qubes-core-libvirt qcl
git -C qcl log -1 --format='%H %s'
mv -f /tmp/lv-0020.patch $W/build/0020-libxl-fix-use-after-free-on-failed-device-detach.patch || true
[ -f libvirt-10.5.0.tar.xz ] || curl -sSfLO https://download.libvirt.org/libvirt-10.5.0.tar.xz
[ -f libvirt-10.5.0.tar.xz.asc ] || curl -sSfLO https://download.libvirt.org/libvirt-10.5.0.tar.xz.asc
sha256sum libvirt-10.5.0.tar.xz
for v in stock fix; do
  rm -rf $v; mkdir -p $v/SOURCES $v/SPECS
  cp qcl/*.patch libvirt-10.5.0.tar.xz $v/SOURCES/
  sed -e "s/@VERSION@/$(cat qcl/version)/" -e "s/@REL@/$(cat qcl/rel)/" qcl/libvirt.spec.in > $v/SPECS/libvirt.spec
done
cp 0020-libxl-fix-use-after-free-on-failed-device-detach.patch fix/SOURCES/
sed -i '/^Patch0019:/a Patch0020: 0020-libxl-fix-use-after-free-on-failed-device-detach.patch' fix/SPECS/libvirt.spec
diff stock/SPECS/libvirt.spec fix/SPECS/libvirt.spec || true
cat > inner.sh <<'IN'
set -ex
V=$1
cd /w/$V
dnf -y -q install dnf-plugins-core rpm-build git-core >/dev/null
dnf -y -q builddep SPECS/libvirt.spec >/dev/null 2>&1 || dnf -y builddep SPECS/libvirt.spec
git config --global user.email b@example.invalid; git config --global user.name b
EXTRA=--nocheck; [ "$V" = fix ] && EXTRA=
rpmbuild -bb $EXTRA --define "_topdir /w/$V" --define "_smp_mflags -j8" SPECS/libvirt.spec
IN
for v in stock fix; do
  podman run --rm --name lv-$v -v $W/build:/w:Z localhost/fc41-builder bash /w/inner.sh $v > $v.log 2>&1 &
done
wait
ls -la stock/RPMS/x86_64 fix/RPMS/x86_64 | grep driver-libxl
date -u
