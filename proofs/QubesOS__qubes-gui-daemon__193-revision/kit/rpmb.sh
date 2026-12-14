#!/bin/bash
# rpmb.sh <ref> <tag>: build the RPMs from rpm_spec/gui-daemon.spec.in for one ref (inside the container, /w = lane scratch)
set -euo pipefail
ref=$1 tag=$2
out=/w/rpms/$tag; rm -rf "$out"; mkdir -p "$out"
top=$(mktemp -d); mkdir -p $top/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cd /w/qubes-gui-daemon
ver=$(git show "$ref":version | tr -d '\n ')
git archive --prefix=qubes-gui-daemon-$ver/ "$ref" | gzip > $top/SOURCES/qubes-gui-daemon-$ver.tar.gz
git show "$ref":rpm_spec/gui-daemon.spec.in | sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/1.$tag/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" \
   -e "s/^\(Release:[[:space:]]*\)1%/\11.$tag%/" > $top/SPECS/p.spec
dnf builddep -y -q $top/SPECS/p.spec > /w/logs/builddep-$tag.log 2>&1 || true
rpmbuild --define "_topdir $top" -bb $top/SPECS/p.spec > /w/logs/rpmbuild-$tag.log 2>&1 || { tail -30 /w/logs/rpmbuild-$tag.log; exit 1; }
find $top/RPMS -name '*.rpm' -exec cp {} "$out"/ \;
echo "$ref $(git rev-parse "$ref") -> $(ls "$out" | tr '\n' ' ')" | tee -a /w/rpms/BUILT.txt
rm -rf $top
