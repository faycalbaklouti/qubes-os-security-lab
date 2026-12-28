#!/bin/bash
# The final round on the reviewed tree, run on the host, four arms at a time:
# the sanitizer arms (the base build, the patched build, "ub" which has only
# the break that xfwm4 4.20.0 contains, and the mutants m1 to m4 that lack one
# hunk of patch 0010 each), the installed Fedora 41 RPMs, and repeats of the
# two patched arms to show that the result does not change from run to run,
# and xfwm4 4.20.0 with and without the 4.20.0 variant of the patch.
# Each sanitizer arm names the scenarios that must fail in it; every other
# scenario must be clean.
set -u

LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab
cd "$LANE" || exit 2
RPMB=rpm:/work/rpmbuild-base/RPMS/x86_64/xfwm4-4.18.0-4.fc41.x86_64.rpm
RPMP=rpm:/work/rpmbuild-patched/RPMS/x86_64/xfwm4-4.18.0-4.fc41.x86_64.rpm
REMOVALS="multi_unmap multi_destroy multi_minimized single_last_unmap hovered_destroy remove_other remove_selected"

asan() {
    local label="$1" build="$2" uaf="$3" crit="$4"

    EXPECT_UAF="$uaf" EXPECT_CRIT="$crit" ./tests/run-arm.sh "$label" "/work/build/$build/src/xfwm4" clean > "out/matrix-$label.txt" 2>&1
    echo "$label rc=$?"
}

rpm() {
    local label="$1" target="$2" expect="$3"

    ./tests/run-arm.sh "$label" "$target" "$expect" > "out/matrix-$label.txt" 2>&1
    echo "$label rc=$?"
}

rm -f out/*-asan-* out/*-rpm-* out/matrix-* out/*-install.txt out/stat-* out/*wedged*

echo "== batch 1"
asan base-asan base "$REMOVALS flush_over_root" "" &
asan patched-asan patched "" "" &
asan ub-asan ub "single_last_unmap flush_over_root" "hovered_destroy" &
asan m1-asan m1 "single_last_unmap" "" &
wait
echo "== batch 2"
asan m2-asan m2 "" "hovered_destroy" &
asan m3-asan m3 "$REMOVALS" "" &
asan m4-asan m4 "flush_over_root" "" &
rpm base-rpm "$RPMB" report &
wait
echo "== batch 3"
XFWM4_ENV=LD_PRELOAD=/work/tests/segv-trace.so rpm base-rpm-trace "$RPMB" report &
rpm patched-rpm "$RPMP" clean &
asan patched-asan-r2 patched "" "" &
rpm patched-rpm-r2 "$RPMP" clean &
wait
echo "== batch 4"
asan patched-asan-r3 patched "" "" &
rpm patched-rpm-r3 "$RPMP" clean &
asan patched-asan-r4 patched "" "" &
rpm patched-rpm-r4 "$RPMP" clean &
wait
echo "== batch 5: xfwm4 4.20.0, as released and with the 4.20.0 variant of the patch"
asan u420-base u420-base "single_last_unmap flush_over_root" "hovered_destroy" &
asan u420-fixed u420-fixed "" "" &
wait
echo final-done
