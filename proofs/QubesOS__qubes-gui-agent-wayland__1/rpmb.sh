#!/bin/bash
# usage: rpmb.sh <repo-dir> <ref> <spec.in> <tarname> <tag>   (inside container, /w = lane dir)
set -euo pipefail
repo=$1 ref=$2 specin=$3 tarname=$4 tag=$5
out=/w/rpms/$tag; mkdir -p $out
top=$(mktemp -d); mkdir -p $top/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cd /w/src/$repo
git config --global --add safe.directory '*'
ver=$(git show $ref:version | tr -d '\n ')
git archive --prefix=$tarname-$ver/ $ref | gzip > $top/SOURCES/$tarname-$ver.tar.gz
git show $ref:$specin | sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/1.$tag/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" \
   -e "s/^\(Release:[[:space:]]*\)1%/\11.$tag%/" > $top/SPECS/p.spec
[ -n "${PRE:-}" ] && dnf install -y -q $PRE >/dev/null 2>&1
dnf builddep -y -q $top/SPECS/p.spec >/dev/null 2>&1 || true
rpmbuild --define "_topdir $top" -bb $top/SPECS/p.spec > /w/logs/build-$tag-$(basename $specin .spec.in).log 2>&1 || { tail -30 /w/logs/build-$tag-$(basename $specin .spec.in).log; exit 1; }
find $top/RPMS -name '*.rpm' -exec cp {} $out/ \;
echo "$repo $ref $(git rev-parse $ref) -> $(ls $out | tr '\n' ' ')" | tee -a /w/rpms/BUILT.txt
rm -rf $top
