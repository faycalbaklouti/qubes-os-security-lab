#!/bin/bash
# Same recipe as L1-e2e-dom0/build/build-core-dom0.sh, but from the core-admin-fix worktree (d6f47cb4 + fix diff).
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/FW44
TAG=fw44fix
cd $L/core-admin-fix
VER=$(cat version)
W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
tar --exclude=.git --exclude="*.egg-info" --exclude=__pycache__ --transform "s,^\.,qubes-core-dom0-$VER," -czf $W/SOURCES/qubes-core-dom0-$VER.tar.gz .
sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" rpm_spec/core-dom0.spec.in > $W/SPECS/core-dom0.spec
echo "d6f47cb426bfe65aff8cc444d37cde7e147d5c3d + fix-admin.diff (sha256 $(sha256sum $L/fix-admin.diff | cut -c1-16))" > $L/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $W:/root/rpmbuild:Z localhost/lending-r9-offhost-build-builddeps-core-dom0 rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/core-dom0.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
cp $W/RPMS/noarch/*.rpm $L/rpms/$TAG/
rm -rf $W
ls $L/rpms/$TAG
