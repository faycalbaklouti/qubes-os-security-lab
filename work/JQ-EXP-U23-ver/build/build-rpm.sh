#!/bin/bash
# usage: build-rpm.sh <git-ref> <tag>  (same method as L1-e2e-dom0/build/build-core-dom0.sh)
set -uo pipefail
J=/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U23-ver/build
REF=$1; TAG=$2
cd $J/qubes-core-admin
VER=$(git show $REF:version)
W=$J/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $J/rpms/$TAG
git archive --prefix=qubes-core-dom0-$VER/ -o $W/SOURCES/qubes-core-dom0-$VER.tar.gz $REF
git show $REF:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/core-dom0.spec
echo "$REF $(git rev-parse $REF)" > $J/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $W:/root/rpmbuild:Z localhost/lending-r9-offhost-build-builddeps-core-dom0 \
  rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/core-dom0.spec > $J/rpms/$TAG/build.log 2>&1
rc=$?
echo "RPMBUILD_RC=$rc" >> $J/rpms/$TAG/build.log
cp $W/RPMS/noarch/*.rpm $J/rpms/$TAG/ 2>/dev/null || true
rm -rf $W
exit $rc
