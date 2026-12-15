#!/bin/bash
# core-admin#1016: new tests against main's scripts, commit 1, commit 2; CI black/pylint commands.
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/P-fix-prs
W=$L/work-ca; rm -rf "$W"; mkdir -p "$W"
git config --global --add safe.directory '*'
C2=$(git -C "$L/wt" rev-parse HEAD); C1=$(git -C "$L/wt" rev-parse HEAD~1); BASE=$(git -C "$L/wt" rev-parse HEAD~2)
echo "base=$BASE c1=$C1 c2=$C2"
run() { # name tree-ref tests-ref
    local d=$W/$1; mkdir -p "$d"
    git -C "$L/wt" archive "$2" | tar -x -C "$d"
    git -C "$L/wt" show "$3:qubes/tests/rpc_getdate.py" > "$d/qubes/tests/rpc_getdate.py"
    echo "---- scripts from $1, tests from ${3:0:8}"
    ( cd "$d" && PYTHONPATH=test-packages QUBES_TEST=1 timeout 120 python3 -m pytest -q -p no:cacheprovider qubes/tests/rpc_getdate.py 2>&1 | grep -E "passed|failed|PASS|FAIL|Error" | tail -8 )
}
run base-scripts "$BASE" "$C2"
run commit1 "$C1" "$C1"
run commit1-scripts "$C1" "$C2"
run commit2 "$C2" "$C2"
echo "---- also run the existing rpc_import tests and the tests/__init__ registration on commit2"
( cd "$W/commit2" && PYTHONPATH=test-packages QUBES_TEST=1 timeout 300 python3 -m pytest -q -p no:cacheprovider qubes/tests/rpc_import.py qubes/tests/rpc_getdate.py 2>&1 | tail -2 )
( cd "$W/commit2" && grep -n rpc_getdate qubes/tests/__init__.py rpm_spec/core-dom0.spec.in )
echo "---- 5 repeated runs of commit2 tests (timing stability)"
for i in 1 2 3 4 5; do ( cd "$W/commit2" && PYTHONPATH=test-packages QUBES_TEST=1 python3 -m pytest -q -p no:cacheprovider qubes/tests/rpc_getdate.py 2>&1 | tail -1 ); done
echo "---- CI lint: black -l80 --check qubes (as .lint job, DIR=qubes)"
( cd "$W/commit2" && black -l80 --check qubes 2>&1 | tail -2 )
echo "---- CI checks:pylint: python3 -m pylint qubes (only the new test module, and full run summary)"
( cd "$W/commit2" && PYTHONPATH=test-packages python3 -m pylint qubes/tests/rpc_getdate.py 2>&1 | tail -6 )
echo "---- py_compile scripts"
( cd "$W/commit2" && python3 -m py_compile qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock && echo ok )
echo "black $(black --version | head -1); $(python3 -m pylint --version | head -1); $(python3 --version)"
