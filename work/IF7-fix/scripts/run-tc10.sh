#!/bin/bash
# IF7-fix: TC_10_ZFSPool runs on a real ZFS pool, the way CI's run-tests sets up the env.
set -u
D=/var/tmp/if7fix; L=$D/logs; mkdir -p $L
cd $D/qubes-core-admin
exec 9>$D/tc10.lock; flock 9
BR=fix/zfs-remove-empty-parent
QX=$(git -C ../qubes-core-qrexec log -1 --format=%h)
export PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1
run() { echo "\$ $*"; "$@"; echo "[exit=$?]"; }
hdr() {
  echo "=== $1 ==="
  run hostname; run cat /proc/sys/kernel/random/boot_id
  echo "\$ . /etc/os-release; echo \$PRETTY_NAME"; (. /etc/os-release; echo "$PRETTY_NAME")
  run uname -r; run zfs version; run python3 --version
  echo "\$ python3 -m pytest --version"; python3 -m pytest --version 2>&1
  echo "\$ git log -1 --format='%H %s'"; git log -1 --format='%H %s'
  echo "\$ git status --short"; git status --short --untracked-files=no
  echo "qubes-core-qrexec on PYTHONPATH (as in CI): main $QX"
}
egg() { rm -rf test-packages/qubes.egg-info; python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1 || echo "EGG_INFO FAILED"; }
pyt() {
  if sudo zpool list testpool >/dev/null 2>&1; then echo "ABORT: zpool testpool already exists"; return 3; fi
  echo "\$ PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py $*"
  timeout 1200 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py "$@" 2>&1 | grep -v -E "DeprecationWarning: There is no current event loop|self.loop = asyncio.get_event_loop"
  echo "[exit=${PIPESTATUS[0]}]"
  echo "\$ sudo zpool list; ls /var/tmp/testpool.img"; sudo zpool list 2>&1 | head -3; ls /var/tmp/testpool.img 2>&1 | head -1
}
git checkout -q -f $BR; egg

# A. Baseline: unmodified origin/main (zfs.py and tests from main)
git checkout -q --detach origin/main
{ hdr "Baseline: TC_10_ZFSPool on unmodified origin/main d6f47cb4 (no new tests)"; pyt -k TC_10_ZFSPool; } > $L/tc10-main-baseline.log 2>&1
git checkout -q -f $BR

# B. Before: zfs.py from origin/main, tests from the fix commit
git checkout -q origin/main -- qubes/storage/zfs.py
{ hdr "Before: TC_10_ZFSPool with zfs.py from origin/main d6f47cb4 and the tests from the fix commit"; echo "\$ git checkout origin/main -- qubes/storage/zfs.py"; pyt -k TC_10_ZFSPool; } > $L/tc10-before-9855.log 2>&1
git checkout -q -f $BR

# C. After: the fix commit
{ hdr "After: TC_10_ZFSPool with the fix commit"; pyt -k TC_10_ZFSPool; } > $L/tc10-after-9855.log 2>&1

# D. Whole storage_zfs.py (TC_01 + TC_10) with the fix commit
{ hdr "After: all of qubes/tests/storage_zfs.py (TC_01 + TC_10) with the fix commit"; pyt; } > $L/storage-zfs-all-after-9855.log 2>&1

# E. Mutants: drop one part of the fix at a time; the listed tests must fail
{ for m in M1-no-remove-hook M2-no-export-end-hook M3-no-clone-cache-ack; do
    git checkout -q -f $BR
    echo; echo "##### Mutant $m (scratch, not committed)"; python3 ../mutate.py $m
    git diff --stat; git diff | sed -n '1,40p'
    pyt -k TC_10_ZFSPool | grep -E "::test_.*(PASSED|FAILED|ERROR)|^E +AssertionError|passed|failed|exit="
  done; git checkout -q -f $BR; echo; echo "restored:"; git status --short; } > $L/mutants-9855.log 2>&1

# E2. Mutant M3 in detail: what remove() leaves after an export that was never ended
{ hdr "Mutant M3 vs. fix: export, export_end, export (left open), remove(); scratch test ../scratch_m3.py outside the repo"
  for mode in M3 fix; do
    git checkout -q -f $BR
    echo; echo "##### $mode"
    [ $mode = M3 ] && python3 ../mutate.py M3-no-clone-cache-ack
    if sudo zpool list testpool >/dev/null 2>&1; then echo "ABORT: zpool testpool already exists"; break; fi
    timeout 600 python3 -m pytest -q -s -p no:cacheprovider ../scratch_m3.py -k test_scratch_m3 2>&1 | grep -v -E "DeprecationWarning|asyncio.get_event_loop|PytestCollectionWarning|class TestApp|^$|Docs:|warnings summary|^qubes/tests|^\.\./scratch"
  done; git checkout -q -f $BR; echo; echo "restored:"; git status --short; } > $L/mutant-M3-unfinished-export.log 2>&1

# F. release4.3: clean cherry-pick and TC_10
{ echo "=== release4.3: cherry-pick of the fix commit onto origin/release4.3, then TC_10_ZFSPool ==="
  git branch -D if7fix-r43 >/dev/null 2>&1 || true
  run git checkout -q -b if7fix-r43 origin/release4.3
  run git cherry-pick $BR
  hdr "release4.3 + cherry-pick"; egg; pyt -k TC_10_ZFSPool
  git checkout -q -f $BR; git branch -D if7fix-r43 >/dev/null; egg; } > $L/tc10-release4.3-cherry-pick.log 2>&1

# G. Lint as CI does it (black -l80 --check; pylint with the repo rc; mypy on zfs.py)
{ hdr "Lint on the fix commit"
  echo "\$ black --version"; ../venv/bin/black --version
  echo "\$ black -l80 --check --diff qubes/storage/zfs.py qubes/tests/storage_zfs.py"; ../venv/bin/black -l80 --check --diff qubes/storage/zfs.py qubes/tests/storage_zfs.py 2>&1; echo "[exit=$?]"
  echo "\$ pylint --version"; ../venv/bin/pylint --version
  echo "\$ pylint --rcfile=.pylintrc qubes/storage/zfs.py qubes/tests/storage_zfs.py"; ../venv/bin/pylint --rcfile=.pylintrc qubes/storage/zfs.py qubes/tests/storage_zfs.py 2>&1 | tail -6; echo "[exit=${PIPESTATUS[0]}]"
  echo "\$ mypy --version"; ../venv/bin/mypy --version
  echo "\$ mypy --ignore-missing-imports qubes/storage/zfs.py"; ../venv/bin/mypy --ignore-missing-imports qubes/storage/zfs.py 2>&1 | tail -3; echo "[exit=${PIPESTATUS[0]}]"
  echo "--- same mypy command on unmodified origin/main d6f47cb4 (git worktree)"
  git worktree add -q --detach $D/main-wt origin/main
  (cd $D/main-wt && git log -1 --format='%H %s' && echo "\$ mypy --ignore-missing-imports qubes/storage/zfs.py" && ../venv/bin/mypy --ignore-missing-imports qubes/storage/zfs.py 2>&1 | tail -3; echo "[exit=${PIPESTATUS[0]}]")
  git worktree remove --force $D/main-wt
} > $L/lint-9855.log 2>&1
git checkout -q -f $BR
echo DONE; ls -la $L
