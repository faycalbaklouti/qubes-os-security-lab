#!/bin/bash
# Builds the patched xfwm4 from the patch file in the repository: the
# sanitizer build and the Fedora 41 RPM, in parallel.
set -u

C="podman exec w8-1-01-xfwm4-build"
T=/work/work/xfwm4-4.18.0.tar.bz2
LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab
BASE="$(cat $LANE/work/base-patches.txt)"
FIX=0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch

cp "$LANE/repo/xfwm4.spec.in" "$LANE/work/xfwm4.spec.in.patched"
$C /work/tests/build-asan.sh patched "$T" /work/repo $BASE $FIX > "$LANE/build/patched-build.out" 2>&1 &
$C /work/tests/build-rpm.sh patched /work/work/xfwm4.spec.in.patched "$T" /work/repo /work/repo/version /work/repo/rel > "$LANE/build/rpm-patched.out" 2>&1 &
wait
cat "$LANE/build/patched-build.out" "$LANE/build/rpm-patched.out"
