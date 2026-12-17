#!/bin/bash
# Build qubes-gpg-split VM RPMs from one commit of the checkout, the way the
# package ships (rpm_spec/gpg-split.spec.in), in a fedora:44 container.
# Usage: build-rpm.sh <checkout> <commit> <arm-label> <outdir>
set -euo pipefail
checkout=$1 commit=$2 arm=$3 out=$4
version=$(git -C "$checkout" show "$commit:version")
work=$(mktemp -d)
mkdir -p "$work"/{SOURCES,SPECS} "$out"
git -C "$checkout" archive --prefix="qubes-gpg-split-$version/" "$commit" \
    | gzip -n > "$work/SOURCES/qubes-gpg-split-$version.tar.gz"
# The only spec change: a release tag that tells the builds apart.
git -C "$checkout" show "$commit:rpm_spec/gpg-split.spec.in" \
    | sed -e "s/@VERSION@/$version/" \
          -e "s/^Release:\t1%{dist}/Release:\t1.sg11398$arm%{dist}/" \
          -e "s/@CHANGELOG@/* Thu Dec 17 2026 lane build - $version-1.sg11398$arm\n- build of $commit for the end-to-end test/" \
    > "$work/SPECS/gpg-split.spec"
grep -E '^(Version|Release):' "$work/SPECS/gpg-split.spec"
podman run --rm -v "$work:/build:Z" sg11398-f44-build \
    rpmbuild --define '_topdir /build' -ba /build/SPECS/gpg-split.spec \
    > "$out/rpmbuild-$arm.log" 2>&1 || { tail -30 "$out/rpmbuild-$arm.log"; exit 1; }
find "$work/RPMS" "$work/SRPMS" -name '*.rpm' -exec cp {} "$out/" \;
echo "commit $commit" > "$out/BUILD-$arm.txt"
git -C "$checkout" rev-parse "$commit^{tree}" | sed 's/^/tree /' >> "$out/BUILD-$arm.txt"
(cd "$out" && sha256sum ./*"sg11398$arm"*.rpm) >> "$out/BUILD-$arm.txt"
cat "$out/BUILD-$arm.txt"
rm -rf "$work"
