#!/bin/bash
set -u
LANE=/tmp/deep-races-20261227/fix-pr27-upstream
cd $LANE
C="podman exec pr27-xfwm4-build"
TARBALL=/work/work/xfwm4-4.18.0.tar.bz2
BASE="0001-Qubes-decoration.patch 0002-Qubes-decoration-custom-colors.patch 0003-Qubes-decoration-black-hack.patch 0004-Don-t-reset-client-struct.patch 0005-Qubes-decoration-handle-guivm-windows-prefix.patch 0006-Qubes-decoration-title-colors.patch 0007-Colors-overhaul.patch 0008-Fail-safe-when-displaying-colors.patch 0009-Keep-state-files-only-when-SaveOnExit-is-true.patch"
FIX=0010-client-Fix-use-after-free-in-terminateCloseDialog.patch
RPM=xfwm4-4.18.0-4.fc41.x86_64.rpm
mkdir -p out build
build() { local n=$1; shift; $C /work/tests/build-asan.sh "$n" "$TARBALL" /work/repo $BASE "$@" > build/$n-build.out 2>&1; echo "build $n rc=$?"; }
run() { local l=$1 b=$2 e=$3; shift 3; $C /work/tests/run-tests.sh "$l" "$b" "$e" /work/out "$@" > out/matrix-$l.txt 2>&1; echo "run $l rc=$?"; }
build base &
build patched "$FIX" &
wait
git -C repo show 4ff19c6:xfwm4.spec.in > work/xfwm4.spec.in.base
cp repo/xfwm4.spec.in work/xfwm4.spec.in.patched
$C /work/tests/build-rpm.sh patched /work/work/xfwm4.spec.in.patched "$TARBALL" /work/repo /work/repo/version /work/repo/rel > build/rpm-patched.out 2>&1; echo "rpm patched rc=$?"
$C /work/tests/build-rpm.sh base /work/work/xfwm4.spec.in.base "$TARBALL" /work/repo /work/repo/version /work/repo/rel > build/rpm-base.out 2>&1; echo "rpm base rc=$?"
for k in patched base; do rm -rf rpm-extract-$k; mkdir rpm-extract-$k; (cd rpm-extract-$k && rpm2cpio ../rpmbuild-$k/RPMS/x86_64/$RPM | cpio -idm --quiet); cp rpm-extract-$k/usr/bin/xfwm4 xfwm4-$k-fc41; done
sha256sum xfwm4-patched-fc41 xfwm4-base-fc41 > xfwm4-fc41.sha256
sha256sum rpmbuild-base/RPMS/x86_64/$RPM rpmbuild-patched/RPMS/x86_64/$RPM > rpm-fc41.sha256
run base-asan /work/build/base/src/xfwm4 uaf
run patched-asan /work/build/patched/src/xfwm4 clean
$C sh -c "rpm -Uvh --nodeps --force --quiet /work/rpmbuild-base/RPMS/x86_64/$RPM; sha256sum /usr/bin/xfwm4" > out/rpm-install-base.txt 2>&1
run base-rpm /usr/bin/xfwm4 clean
$C env STRACE=1 /work/tests/run-tests.sh base-rpm-strace /usr/bin/xfwm4 clean /work/out destroy unmap > out/matrix-base-rpm-strace.txt 2>&1
$C sh -c "rpm -Uvh --nodeps --force --quiet /work/rpmbuild-patched/RPMS/x86_64/$RPM; sha256sum /usr/bin/xfwm4 /usr/lib64/xfce4/xfwm4/helper-dialog" > out/rpm-install-patched.txt 2>&1
run patched-rpm /usr/bin/xfwm4 clean
$C env STRACE=1 /work/tests/run-tests.sh patched-rpm-strace /usr/bin/xfwm4 clean /work/out destroy unmap > out/matrix-patched-rpm-strace.txt 2>&1
echo ALLDONE
