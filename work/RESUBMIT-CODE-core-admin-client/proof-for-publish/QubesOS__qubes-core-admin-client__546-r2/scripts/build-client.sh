#!/bin/bash
# usage: build-client.sh <git-ref> <tag>  ->  rpms/<tag>/*.rpm
# rpmbuild of rpm_spec/qubes-core-admin-client.spec.in in the Fedora 41 build
# image the other client lanes used (same steps as their build-client.sh).
set -euo pipefail
B=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-client/build
REF=$1; TAG=$2
cd $B/qubes-core-admin-client
VER=$(git show $REF:version)
WD=$B/work/$TAG; rm -rf $WD; mkdir -p $WD/SOURCES $WD/SPECS $B/rpms/$TAG
git archive --prefix=qubes-core-admin-client-$VER/ -o $WD/SOURCES/qubes-core-admin-client-$VER.tar.gz $REF
git show $REF:rpm_spec/qubes-core-admin-client.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@REL@/1/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" > $WD/SPECS/x.spec
echo "$REF $(git rev-parse $REF)" > $B/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $WD:/root/rpmbuild:Z localhost/l1-f41-build rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/x.spec > $B/rpms/$TAG/build.log 2>&1 || { tail -30 $B/rpms/$TAG/build.log; exit 1; }
find $WD/RPMS -name "*.rpm" -exec cp {} $B/rpms/$TAG/ \;
rm -rf $WD
cd $B/rpms/$TAG && sha256sum *.rpm
