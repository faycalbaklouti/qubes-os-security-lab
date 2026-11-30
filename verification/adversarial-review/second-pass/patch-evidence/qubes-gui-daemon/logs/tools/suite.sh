#!/bin/bash
# usage: suite.sh <worktree>
# Build and run every regression harness present in the tree (ASan+UBSan C
# harnesses via their Makefiles, pytest for window-icon-updater/tests).
set -u
WT=$1
L=/srv/qubes-lab/repos
GD_EXTRA=${GD_EXTRA:-"-I$L/qubes-gui-common/include -I$L/qubes-core-vchan-xen/vchan -I/srv/qubes-lab/build/gd-inc"}
PA_EXTRA="-I$L/qubes-core-vchan-xen/vchan -I$L/qubes-core-qubesdb/include"
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$L/qubes-core-admin:$L/qubes-linux-utils/imgconverter:$L/qubes-core-admin-client
cd "$WT" || exit 2
echo "## tree HEAD $(git rev-parse --short HEAD) \"$(git log -1 --format=%s)\""
echo "## files differing from HEAD:"; git status --short --untracked-files=no
echo "## GD_EXTRA=$GD_EXTRA"
echo "## $(gcc --version | head -1); $(python3 --version); pytest $(python3 -m pytest --version 2>&1 | awk '{print $2}')"
fail=0
run_c_suite() { # dir extra_cflags
  local d=$1 extra=$2 rc t
  [ -f "$d/Makefile" ] || return 0
  make -s -C "$d" clean
  echo "### build $d (make -k all EXTRA_CFLAGS=...)"
  make -k -C "$d" EXTRA_CFLAGS="$extra" all 2>&1; rc=$?
  echo "build $d exit=$rc"; [ $rc = 0 ] || fail=1
  for t in "$d"/test-*.c; do
    t=${t%.c}
    if [ ! -x "$t" ]; then echo "### $t: NOT BUILT"; fail=1; continue; fi
    echo "### run $t"
    (cd "$d" && "./$(basename "$t")") 2>&1; rc=$?
    echo "$t exit=$rc"; [ $rc = 0 ] || fail=1
  done
  make -s -C "$d" clean
}
run_c_suite gui-daemon/tests "$GD_EXTRA"
run_c_suite pulse/tests "$PA_EXTRA"
if [ -d window-icon-updater/tests ]; then
  echo "### pytest window-icon-updater/tests"
  python3 -m pytest -v -p no:cacheprovider window-icon-updater/tests 2>&1; rc=$?
  echo "pytest window-icon-updater/tests exit=$rc"; [ $rc = 0 ] || fail=1
fi
echo "## SUITE RESULT: $([ $fail = 0 ] && echo ALL-PASS || echo FAILURES)"
exit $fail
