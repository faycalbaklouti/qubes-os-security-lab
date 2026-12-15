#!/bin/bash
set -u
S=<workdir>; C=f41-test
x() { w=$1; shift; podman exec -w /w/$w -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C "$@" 2>&1; }
t() { x new1015 ./run-tests -q -p no:cacheprovider qubes/tests/vm/dispvm.py -k test_024_is_preload_outdated | grep -E 'passed|failed|FAILED|AssertionError' | cut -c1-200; }
t43() { x r43 ./run-tests -v qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated | grep -E 'test_024|^Ran |^OK|^FAILED|AssertionError' | cut -c1-200; }
cd $S/wt/new1015
echo "# PR 1015 revision, unit arms. $(date -u +%FT%TZ); container $C (Fedora 41, $(podman exec $C python3 --version), $(podman exec $C python3 -m pytest --version 2>&1 | tail -1))"
echo "# commit $(git rev-parse HEAD) (tree $(git rev-parse 'HEAD^{tree}')) on main $(git rev-parse --short main); worktree changes: $(git status --short | wc -l)"
echo "# \$ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/vm/dispvm.py -k test_024_is_preload_outdated"
echo "--- arm 1: the commit (fix + tests)"; t
git show main:qubes/vm/dispvm.py > qubes/vm/dispvm.py
echo "--- arm 2: qubes/vm/dispvm.py from main 54618967 (fix reverted), tests kept"; t
git checkout -q HEAD -- qubes/vm/dispvm.py
echo "--- arm 3: the commit again"; t
echo "--- black -l80 --check on the three files"
x new1015 black -l80 --check qubes/vm/dispvm.py qubes/tests/vm/dispvm.py qubes/tests/integ/dispvm.py | tail -2
echo "--- git diff --numstat and --shortstat against main"
git status --short | wc -l; git diff --numstat main HEAD; git diff --shortstat main HEAD
rm -rf .coverage test-packages/qubes.egg-info
cd $S/wt/r43
echo
echo "# The same commit cherry-picked onto release4.3 $(git rev-parse --short HEAD) (git cherry-pick -x --no-commit), same test."
echo "# \$ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -v qubes.tests.vm.dispvm/TC_00_DispVM/test_024_is_preload_outdated   (release4.3's run-tests uses qubes.tests.run)"
git cherry-pick -x --no-commit $(git -C $S/wt/new1015 rev-parse HEAD) 2>&1 | tail -2; echo "cherry-pick rc=$?; conflicts: $(git diff --name-only --diff-filter=U | wc -l)"
echo "--- release4.3 with the cherry-pick"; t43
git checkout -q HEAD -- qubes/vm/dispvm.py
echo "--- release4.3 runtime file (fix reverted), tests kept"; t43
git reset -q --hard HEAD; echo "worktree changes after reset: $(git status --short | wc -l)"
rm -rf .coverage test-packages/qubes.egg-info
echo
echo "# Cherry-pick onto v4.3.53 (the version the live run uses): $(git -C $S/wt/bp43 log --oneline -1 e2e/s1015), no conflict; the hunk in qubes/vm/dispvm.py is identical to the main commit's."
