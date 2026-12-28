#!/bin/bash
# Builds xfwm4 4.20.0 with the sanitizers, as released and with the 4.20.0
# variant of patch 0010 (the one that does not add the break 4.20.0 has). The
# Qubes patches are not applied: they do not touch the Alt+Tab code.
set -u

C="podman exec w8-1-01-xfwm4-build"
LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab
T=/work/work/xfwm4-4.20.0.tar.bz2

$C /work/tests/build-asan.sh u420-base "$T" /work/repo > "$LANE/build/u420-base-build.out" 2>&1 &
$C /work/tests/build-asan.sh u420-fixed "$T" /work/repo /work/work/0010-4.20.0-variant.diff > "$LANE/build/u420-fixed-build.out" 2>&1 &
wait
cat "$LANE/build/u420-base-build.out" "$LANE/build/u420-fixed-build.out"
