#!/bin/bash
# Build kernel-latest RPMs from a qubes-linux-kernel commit the way the
# builder's host-fc41 rpm stage does: kernel.spec generated from
# kernel.spec.in, the kernel.org tarball (signature-checked, uncompressed),
# submodule tarballs, then rpmbuild in a Fedora 41 container with the
# Qubes dom0 repo for qubes-kernel-vm-support.
#
# usage: build-variant.sh NAME REL COMMIT JOBS [EXTRA_PATCH]
#   REL differs per variant only so the test packages install next to the
#   official 7.3.9-1 packages. EXTRA_PATCH (diagnostic builds only) is added
#   as Patch90 after the last Patch line, so rpm applies it last.
set -euo pipefail
B=/srv/build
NAME=$1 REL=$2 COMMIT=$3 JOBS=$4 EXTRA=${5:-}
TOP=$B/rpmbuild-$NAME
LOG=$B/build-$NAME.log
exec >"$LOG" 2>&1
echo "build $NAME rel=$REL commit=$(git -C $B/qlk rev-parse "$COMMIT") extra=${EXTRA:-none} jobs=$JOBS start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sudo rm -rf "$TOP"
mkdir -p "$TOP"/{SOURCES,SPECS,BUILD,RPMS,SRPMS,BUILDROOT}
git -C $B/qlk archive "$COMMIT" | tar -x -C "$TOP/SOURCES"
cp $B/src/linux-7.3.9.tar "$TOP/SOURCES/"
SPEC_IN=$TOP/SOURCES/kernel.spec.in
for s in dummy-psu dummy-backlight v4l2loopback; do
    pinned=$(git -C $B/qlk ls-tree "$COMMIT" "$s" | awk '{print $3}')
    sha=$(git -C $B/qlk/$s rev-parse --short "$pinned")
    git -C $B/qlk/$s archive --prefix="$s/" "$pinned" | gzip -n > "$TOP/SOURCES/$s-$sha.tar.gz"
    sed -i "s#@$s@#$s-$sha.tar.gz#" "$SPEC_IN"
done
if [ -n "$EXTRA" ]; then
    cp "$EXTRA" "$TOP/SOURCES/diag.patch"
    sed -i 's#^Patch63: .*#&\nPatch90: diag.patch#' "$SPEC_IN"
fi
sed -e "s/@VERSION@/7.3.9/g" -e "s/@REL@/$REL/g" \
    -e "s/^@CHANGELOG@\$/* Thu Dec 17 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - 7.3.9-$REL\n- test build $NAME/" \
    "$SPEC_IN" > "$TOP/SPECS/kernel.spec"
grep -n -E '^Patch' "$TOP/SPECS/kernel.spec"
sha256sum "$TOP/SOURCES/linux-7.3.9.tar" "$TOP/SOURCES"/*.patch
rc=0
sudo podman run --rm --name "kbuild-$NAME" -v "$TOP:/root/rpmbuild:Z" localhost/kbuild-fc41 \
    bash -c "dnf -y -q builddep /root/rpmbuild/SPECS/kernel.spec && gcc --version | head -1 && rpmbuild -bb --define '_smp_mflags -j$JOBS' /root/rpmbuild/SPECS/kernel.spec" || rc=$?
echo "rpmbuild rc=$rc"
sudo chown -R "$(id -u):$(id -g)" "$TOP"
[ "$rc" -eq 0 ] || exit "$rc"
ls -la "$TOP/RPMS/x86_64/"
sha256sum "$TOP"/RPMS/x86_64/*.rpm
echo "end=$(date -u +%FT%TZ)"
echo BUILD_DONE
