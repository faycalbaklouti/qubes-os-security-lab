#!/bin/bash
# Build qubes-core-dom0 from a v4.3.53-based worktree with the repository's own spec.
# usage (host):      build-rpm.sh <worktree> <release-tag> <outdir>
# usage (container): build-rpm.sh inner <release-tag>
set -e
N=qubes-core-dom0
if [ "$1" != inner ]; then
    WT=$1; TAG=$2; OUT=$3
    SELF=$(readlink -f "$0")
    cd "$WT"
    test -z "$(git status --porcelain)" || { echo "dirty tree: $WT"; exit 1; }
    V=$(cat version)
    mkdir -p "$OUT"
    git archive --prefix=$N-$V/ -o "$OUT/$N-$V.tar.gz" HEAD
    sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" \
        -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" \
        rpm_spec/core-dom0.spec.in > "$OUT/core-dom0.spec"
    git rev-parse HEAD > "$OUT/SOURCE-COMMIT"
    git rev-parse 'HEAD^{tree}' > "$OUT/SOURCE-TREE"
    exec nice -n 10 podman run --rm -v "$OUT":/out -v "$SELF":/build-rpm.sh:ro \
        localhost/qubes-test-f41 bash /build-rpm.sh inner "$TAG"
fi
TAG=$2
TOP=/root/rpmbuild
mkdir -p $TOP/SOURCES $TOP/SPECS
cp /out/$N-*.tar.gz $TOP/SOURCES/
cp /out/core-dom0.spec $TOP/SPECS/
dnf install -y -q dnf-plugins-core >/dev/null
dnf builddep -y -q --skip-unavailable $TOP/SPECS/core-dom0.spec >/dev/null
# python3-xen ships only in the Qubes dom0 repository and is not used at build time
NODEPS=
rpm -q python3-xen >/dev/null || NODEPS=--nodeps
rpmbuild -bb $NODEPS --define "dist .fc41" $TOP/SPECS/core-dom0.spec > /out/rpmbuild.log 2>&1 || {
    tail -40 /out/rpmbuild.log
    exit 1
}
cp $TOP/RPMS/noarch/$N-*.rpm /out/
cd /out && sha256sum *.rpm > SHA256SUMS && cat SHA256SUMS
tail -3 /out/rpmbuild.log
