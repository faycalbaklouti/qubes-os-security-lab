#!/bin/bash
# usage: build-core-dom0.sh <git-ref> <tag> -> rpms/core/<tag>/qubes-core-dom0-*.rpm
# Same method as the earlier #1006 proof: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41 container.
set -euo pipefail
W=/srv/lanes/REBASE-1006/work
REF=$1; TAG=$2
cd $W/upstream
VER=$(git show $REF:version)
B=$W/rpmbuild/$TAG; rm -rf $B; mkdir -p $B/SOURCES $B/SPECS $W/rpms/core/$TAG
git archive --prefix=qubes-core-dom0-$VER/ -o $B/SOURCES/qubes-core-dom0-$VER.tar.gz $REF
git show $REF:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" \
  -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" > $B/SPECS/core-dom0.spec
if grep -n '@[A-Z_]*@' $B/SPECS/core-dom0.spec; then echo "unexpanded placeholder"; exit 1; fi
echo "$REF $(git rev-parse $REF)" > $W/rpms/core/$TAG/SOURCE_COMMIT
podman exec rb1006-fc41 rpmbuild -bb -D "_topdir /w/rpmbuild/$TAG" -D "dist .fc41" /w/rpmbuild/$TAG/SPECS/core-dom0.spec \
  > $W/rpms/core/$TAG/build.log 2>&1 || { tail -30 $W/rpms/core/$TAG/build.log; exit 1; }
cp $B/RPMS/noarch/qubes-core-dom0-$VER-*.rpm $W/rpms/core/$TAG/
rm -rf $B
cd $W/rpms/core/$TAG && sha256sum *.rpm
