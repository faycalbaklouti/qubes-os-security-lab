#!/bin/bash
set -u
W=/srv/lanes/EXP-U36-01-FABLE/work
R=$W/qubes-core-admin
OUT=$W/ci-logs/unit-arms; mkdir -p $OUT
FIX=fix/active-template-pre-set
git -C $W/qubes-core-admin-base checkout -q --detach origin/main
for t in wt-arm1 wt-arm3; do git -C $R worktree remove --force $W/$t 2>/dev/null; done
git -C $R worktree add -q --detach $W/wt-arm1 origin/main
git -C $W/wt-arm1 checkout -q $FIX -- qubes/tests/vm/appvm.py
git -C $R worktree add -q --detach $W/wt-arm3 $FIX
git -C $W/wt-arm3 checkout -q origin/main -- qubes/vm/appvm.py qubes/vm/dispvm.py
{
  echo "base origin/main $(git -C $R rev-parse origin/main) tree $(git -C $R rev-parse 'origin/main^{tree}')"
  echo "fix $FIX $(git -C $R rev-parse $FIX) tree $(git -C $R rev-parse $FIX'^{tree}')"
  echo "arm 1 (main plus the changed test file) tree $(git -C $W/wt-arm1 write-tree)"
  echo "arm 2 (the fix) tree $(git -C $R rev-parse 'HEAD^{tree}') worktree clean: $(git -C $R status --short | grep -v '^??' | wc -l) changed files"
  echo "arm 3 (the fix with qubes/vm/appvm.py and qubes/vm/dispvm.py reverted to main) tree $(git -C $W/wt-arm3 write-tree)"
} | tee $OUT/trees.txt
run() {
  tree=$1; arm=$2
  podman run --rm --network=none -v $W:/work -e QUBES_TEST_SKIP_DEP=1 -e HOME=/tmp localhost/u36f-f41 bash -c "cd /work/$tree && PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider 2>&1" > $OUT/$arm.txt 2>&1
  echo "$arm rc=$? $(grep -E '^(FAILED|ERROR) ' $OUT/$arm.txt | tr '\n' ' ') | $(tail -1 $OUT/$arm.txt)"
}
run qubes-core-admin-base arm0-main-unchanged
run wt-arm1 arm1-main-with-new-test
run qubes-core-admin arm2-fix
run wt-arm3 arm3-fix-reverted
