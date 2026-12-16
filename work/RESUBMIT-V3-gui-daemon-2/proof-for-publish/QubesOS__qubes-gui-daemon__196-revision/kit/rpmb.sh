#!/bin/bash
# rpmb.sh <repo> <ref> <spec.in> <tag> [<tarball name>]: RPMs of one ref, built as the package ships (inside the container, /w = build dir)
set -euo pipefail
repo=$1 ref=$2 specin=$3 tag=$4 name=${5:-$1}
out=/w/rpms/$tag; rm -rf "$out"; mkdir -p "$out"
top=$(mktemp -d); mkdir -p "$top"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cd /w/$repo
ver=$(git show "$ref":version | tr -d '\n ')
git archive --prefix="$name-$ver/" "$ref" | gzip > "$top/SOURCES/$name-$ver.tar.gz"
git show "$ref:$specin" | sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/1.$tag/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" \
   -e "s/^\(Release:[[:space:]]*\)1%/\11.$tag%/" > "$top/SPECS/p.spec"
dnf builddep -y -q "$top/SPECS/p.spec" > "/w/logs/builddep-$tag.log" 2>&1 || true
rpmbuild --define "_topdir $top" -bb "$top/SPECS/p.spec" > "/w/logs/rpmbuild-$tag.log" 2>&1 || { tail -30 "/w/logs/rpmbuild-$tag.log"; exit 1; }
find "$top/RPMS" -name '*.rpm' ! -name '*debug*' -exec cp {} "$out"/ \;
echo "$repo $ref $(git rev-parse "$ref") -> $(ls "$out" | tr '\n' ' ')" | tee -a /w/rpms/BUILT.txt
rm -rf "$top"
