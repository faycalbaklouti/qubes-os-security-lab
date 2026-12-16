#!/bin/bash
# usage (inside the container, /w = this directory): rpmb.sh <branch> <release tag>
# Builds qubes-core-admin-client RPMs from <branch> of /w/bp.bundle the way the
# spec does, with Release 1.<release tag>.
set -euo pipefail
ref=$1 tag=$2
git config --global --add safe.directory '*'
[ -d /tmp/src ] || git clone -q /w/bp.bundle /tmp/src
cd /tmp/src && git checkout -q -f "origin/$ref" 2>/dev/null || git checkout -q -f "$ref"
out=/w/rpms/$tag; mkdir -p $out
top=$(mktemp -d); mkdir -p $top/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
ver=$(tr -d '\n ' < version)
git archive --prefix=qubes-core-admin-client-$ver/ HEAD | gzip > $top/SOURCES/qubes-core-admin-client-$ver.tar.gz
sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/1.$tag/g" -e "s/@CHANGELOG@//" \
    -e "s/^\(Release:[[:space:]]*\)1%/\11.$tag%/" rpm_spec/qubes-core-admin-client.spec.in > $top/SPECS/p.spec
dnf builddep -y -q $top/SPECS/p.spec > /w/logs/builddep-$tag.log 2>&1
rpmbuild --define "_topdir $top" -bb $top/SPECS/p.spec > /w/logs/build-$tag.log 2>&1 || { tail -30 /w/logs/build-$tag.log; exit 1; }
find $top/RPMS -name '*.rpm' -exec cp {} $out/ \;
echo "$ref $(git rev-parse HEAD) -> $(ls $out | tr '\n' ' ')" | tee -a /w/rpms/BUILT.txt
(cd $out && sha256sum *.rpm) | tee -a /w/rpms/SHA256SUMS
