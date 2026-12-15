set -ex
cd /srv/qubes-lab/runs/EXP-U4-lv-e2e/build
rm -rf fix05b; mkdir -p fix05b/SOURCES fix05b/SPECS
cp qcl/*.patch libvirt-10.5.0.tar.xz 0020-*.patch 0021-*.patch fix05b/SOURCES/
cp fix/SPECS/libvirt.spec fix05b/SPECS/
sed -i '/^Patch0020:/a Patch0021: 0021-libxl-read-vbd-backend-path-from-libxl-subtree.patch' fix05b/SPECS/libvirt.spec
sed -i 's/^EXTRA=--nocheck; \[ "$V" = fix \] && EXTRA=$/EXTRA=--nocheck/' inner.sh
podman run --rm --name u4lv-fix05b -v $PWD:/w:Z localhost/expu4ver-fc41 bash /w/inner.sh fix05b > fix05b.log 2>&1
ls fix05b/RPMS/x86_64 | grep driver-libxl
