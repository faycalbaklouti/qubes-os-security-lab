#!/bin/bash
set -eu
ref=$1; tag=$2
W=/srv/lanes/EXP-U36-01-FABLE/work
R=$W/qubes-core-admin
B=$W/rpmbuild/$tag
OUT=$W/rpms/$tag
rm -rf "$B" "$OUT"; mkdir -p "$B/SOURCES" "$B/SPECS" "$OUT"
V=$(git -C "$R" show "$ref:version")
git -C "$R" rev-parse "$ref" > "$OUT/SOURCE_COMMIT"
git -C "$R" rev-parse "$ref^{tree}" > "$OUT/SOURCE_TREE"
git -C "$R" archive --prefix="qubes-core-dom0-$V/" -o "$B/SOURCES/qubes-core-dom0-$V.tar.gz" "$ref"
git -C "$R" show "$ref:rpm_spec/core-dom0.spec.in" | sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$tag%{dist}/" -e "s/@CHANGELOG@//" > "$B/SPECS/core-dom0.spec"
if grep -n '@[A-Z_]*@' "$B/SPECS/core-dom0.spec"; then echo "unexpanded placeholder"; exit 1; fi
podman run --rm --network=none -v "$B":/top localhost/rcca-f41-rpm bash -c 'rpm -q rpm-build python3 python3-sphinx | tr "\n" " "; rpmbuild --define "_topdir /top" --nodeps -bb /top/SPECS/core-dom0.spec > /top/rpmbuild.log 2>&1; echo "rpmbuild exit=$?"'
cp "$B/rpmbuild.log" "$OUT/"
cp "$B"/RPMS/noarch/qubes-core-dom0-[0-9]*.rpm "$OUT/"
(cd "$OUT" && sha256sum *.rpm > SHA256SUMS && cat SHA256SUMS)
echo "BUILD-DONE $tag commit $(cat $OUT/SOURCE_COMMIT) tree $(cat $OUT/SOURCE_TREE)"
