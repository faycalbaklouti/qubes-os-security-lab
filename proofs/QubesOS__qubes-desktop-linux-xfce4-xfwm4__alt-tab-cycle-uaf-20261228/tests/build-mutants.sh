#!/bin/bash
# Builds the sanitizer variants in the build container, in parallel: patch 0010
# with one hunk removed each (m1..m4), and "ub", which has only the break
# that xfwm4 4.20.0 already contains.
set -u

C="podman exec w8-1-01-xfwm4-build"
T=/work/work/xfwm4-4.18.0.tar.bz2
BASE="$(cat /tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab/work/base-patches.txt)"
LANE=/tmp/deep-races-20261227/fix-w8-1-01-xfwm4-alttab

build() {
    local name="$1" patch="$2"

    $C /work/tests/build-asan.sh "$name" "$T" /work/repo $BASE "/work/work/mutants/$patch.patch" > "$LANE/build/$name-build.out" 2>&1
    echo "build $name rc=$?"
}

build m1 M1-no-sole-selected-reset &
build m2 M2-no-hovered-reset &
build m3 M3-no-break &
build m4 M4-no-cycle-lookup &
build ub U-only-break &
wait
echo build-done
