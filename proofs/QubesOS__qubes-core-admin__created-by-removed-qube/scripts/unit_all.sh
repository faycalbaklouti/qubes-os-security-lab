#!/bin/bash
# Full unit/lint verification for fix-9963 (2 commits); logs in unit-logs-v2/
cd ~/backup-fixes-20261212/track-b-9963
L=unit-logs-v2; mkdir -p $L
R=qubes-core-admin
G="git -C $R"
C1=$($G rev-parse fix-9963~1); C2=$($G rev-parse fix-9963)
C1T="qubes/tests/ext_admin.py::TC_50_Admin::test_000_tag_add_missing_creator qubes/tests/ext_gui.py::TC_72_CreatedBy"
C2T="qubes/tests/vm/dispvm.py::TC_00_DispVM::test_010_create_direct_tags"
flt() { grep -E '^(PASSED|FAILED|ERROR) |KeyError|AssertionError|passed|failed' | grep -v '^qubes/.*Warning'; }
$G checkout -q fix-9963
test -z "$($G status --porcelain)" || { echo dirty tree; exit 1; }

{
echo "### origin/main $($G rev-parse --short origin/main)  commit1 $($G rev-parse --short $C1)  commit2 $($G rev-parse --short $C2)"
echo
echo "### [1] commit 1 tests against origin/main code (expect FAIL)"
$G checkout -q origin/main -- qubes/ext/admin.py qubes/ext/gui.py
./ctr.sh /src/runtests.sh -rA $C1T 2>&1 | flt
$G checkout -q fix-9963 -- qubes/ext/admin.py qubes/ext/gui.py
echo
echo "### [2] commit 1 tests at commit 1 code (expect PASS)"
$G checkout -q $C1 -- qubes/ext/admin.py qubes/ext/gui.py
./ctr.sh /src/runtests.sh -rA $C1T 2>&1 | flt
$G checkout -q fix-9963 -- qubes/ext/admin.py qubes/ext/gui.py
echo
echo "### [3] commit 2 test against commit 1 code (expect FAIL)"
$G checkout -q $C1 -- qubes/vm/dispvm.py
./ctr.sh /src/runtests.sh -rA $C2T 2>&1 | flt
$G checkout -q fix-9963 -- qubes/vm/dispvm.py
echo
echo "### [4] commit 2 test at commit 2 code (expect PASS)"
./ctr.sh /src/runtests.sh -rA $C2T 2>&1 | flt
test -z "$($G status --porcelain)" && echo "tree clean at $($G rev-parse --short HEAD)"
} 2>&1 | tee $L/10-prefix-fail-postfix-pass.log

{
echo "### full modules at $($G rev-parse --short HEAD): ext_admin.py ext_gui.py vm/dispvm.py"
./ctr.sh /src/runtests.sh qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/vm/dispvm.py 2>&1 | grep -E 'passed|failed|error' | tail -3
} 2>&1 | tee $L/20-modules.log

FILES="qubes/vm/dispvm.py qubes/ext/admin.py qubes/ext/gui.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/vm/dispvm.py"
./ctr.sh bash -c "cd /src/qubes-core-admin
python3 -m pip install -q --target /tmp/b black==26.5.1 >/dev/null 2>&1
echo '== black'; PYTHONPATH=/tmp/b python3 -m black --version | head -1
PYTHONPATH=/tmp/b python3 -m black -l 80 --check $FILES; echo black rc=\$?
export PYTHONPATH=test-packages:/src/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
echo '== pylint'; python3 -m pylint --version | head -1
python3 -m pylint $FILES; echo pylint rc=\$?
echo '== mypy'; mypy --version
mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -2; echo mypy rc=\${PIPESTATUS[0]}
" 2>&1 | tee $L/30-lint.log

{
echo "### merge-tree with QubesOS/qubes-core-admin#1010 (pull/1010/head $($G rev-parse --short pr1010))"
$G merge-tree --write-tree fix-9963 pr1010; echo "merge-tree fix-9963 + pr1010 rc=$?"
$G merge-tree --write-tree pr1010 fix-9963; echo "merge-tree pr1010 + fix-9963 rc=$?"
echo
for base in origin/release4.3 v4.3.53; do
  echo "### cherry-pick commit1+commit2 onto $base ($($G rev-parse --short $base^{commit}))"
  $G checkout -q --detach $base
  $G -c user.name=t -c user.email=t@t cherry-pick $C1 $C2 >/dev/null 2>&1; rc=$?
  echo "cherry-pick rc=$rc"; $G log --oneline -2
  [ $rc = 0 ] || { $G status --short; $G cherry-pick --abort; }
  $G checkout -q fix-9963
done
} 2>&1 | tee $L/40-merge-tree-cherry-pick.log
