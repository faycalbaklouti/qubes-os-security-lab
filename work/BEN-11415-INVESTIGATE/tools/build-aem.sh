#!/bin/bash
# BEN-11415-INVESTIGATE: build anti-evil-maid from a git ref the way the spec does, in a Fedora 41 container.
# Usage: build-aem.sh <git-url> <ref> <dist-tag> <outdir>
set -euo pipefail
URL=${1:?url}; REF=${2:?ref}; DIST=${3:?dist}; OUT=${4:?outdir}
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) url=$URL ref=$REF dist=$DIST"
rm -rf "$OUT"; mkdir -p "$OUT"
git clone -q "$URL" "$OUT/src"
git -C "$OUT/src" checkout -q "$REF"
echo "commit=$(git -C "$OUT/src" rev-parse HEAD) tree=$(git -C "$OUT/src" rev-parse 'HEAD^{tree}')"
V=$(cat "$OUT/src/version")
git -C "$OUT/src" archive --prefix="anti-evil-maid-$V/" -o "$OUT/anti-evil-maid-$V.tar.gz" HEAD
sed -e "s/@VERSION@/$V/" -e "s/@CHANGELOG@//" "$OUT/src/anti-evil-maid.spec.in" > "$OUT/anti-evil-maid.spec"
podman run --rm -v "$OUT:/w:Z" registry.fedoraproject.org/fedora:41 bash -c \
  "dnf -y -q install rpm-build redhat-rpm-config >/dev/null && rpmbuild -bb --define '_topdir /w/rpmbuild' --define '_sourcedir /w' --define 'dist $DIST' /w/anti-evil-maid.spec 2>&1 | tail -3"
RPM=$(ls "$OUT"/rpmbuild/RPMS/noarch/anti-evil-maid-*.rpm)
echo "rpm=$RPM"
mkdir -p "$OUT/x" && (cd "$OUT/x" && rpm2cpio "$RPM" | cpio -idm --quiet ./etc/grub.d/19_linux_xen_tboot)
sha256sum "$OUT/x/etc/grub.d/19_linux_xen_tboot"
echo "BUILD_DONE"
