#!/bin/bash
# usage: build-core-dom0.sh <git-ref> <tag>  -> rpms/<tag>/qubes-core-dom0-*.rpm (method of the L1-e2e-dom0 lane)
set -euo pipefail
L=/srv/lanes/OPENQA-UPDATE-20261217/work
REF=$1; TAG=$2
cd $L/core-admin
VER=$(git show $REF:version)
W=$L/rpmwork/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
git archive --prefix=qubes-core-dom0-$VER/ -o $W/SOURCES/qubes-core-dom0-$VER.tar.gz $REF
git show $REF:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/core-dom0.spec
echo "$REF $(git rev-parse $REF) tree $(git rev-parse $REF^{tree})" > $L/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $W:/root/rpmbuild:Z localhost/oqu-f41-coredom0-build rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/core-dom0.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
cp $W/RPMS/noarch/*.rpm $L/rpms/$TAG/
rm -rf $W
ls $L/rpms/$TAG
