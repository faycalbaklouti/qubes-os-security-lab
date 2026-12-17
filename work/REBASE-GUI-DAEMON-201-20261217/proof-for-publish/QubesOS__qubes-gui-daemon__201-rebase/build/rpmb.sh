#!/bin/bash
# rpmb.sh <ref> <tag>: RPMs of one qubes-gui-daemon ref, built from rpm_spec/gui-daemon.spec.in as the package ships (in the container, /w = work dir)
set -euo pipefail
ref=$1 tag=$2 name=qubes-gui-daemon
out=/w/rpms/$tag; rm -rf "$out"; mkdir -p "$out" /w/logs
top=$(mktemp -d); mkdir -p "$top"/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cd /w/qubes-gui-daemon
ver=$(git show "$ref":version | tr -d '\n ')
git archive --prefix="$name-$ver/" "$ref" | gzip -n > "$top/SOURCES/$name-$ver.tar.gz"
git show "$ref:rpm_spec/gui-daemon.spec.in" | sed -e "s/@VERSION@/$ver/g" -e "s/@REL@/1.$tag/g" -e "s/@BACKEND_VMM@/xen/g" -e "s/@CHANGELOG@//" \
   -e "s/^\(Release:[[:space:]]*\)1%/\11.$tag%/" > "$top/SPECS/p.spec"
rpmbuild --define "_topdir $top" -bb "$top/SPECS/p.spec" > "/w/logs/rpmbuild-$tag.log" 2>&1 || { tail -30 "/w/logs/rpmbuild-$tag.log"; exit 1; }
find "$top/RPMS" -name '*.rpm' ! -name '*debug*' -exec cp {} "$out"/ \;
find "$top/RPMS" -name 'qubes-gui-daemon-debugsource-*.rpm' -exec cp {} "$out"/../debugsource-$tag.rpm \; || true
echo "$ref $(git rev-parse "$ref") tree $(git rev-parse "$ref^{tree}") -> $(ls "$out" | tr '\n' ' ')" | tee "$out/BUILT"
echo "warnings in rpmbuild-$tag.log: $(grep -c -E 'warning:' /w/logs/rpmbuild-$tag.log || true)"
rm -rf "$top"
