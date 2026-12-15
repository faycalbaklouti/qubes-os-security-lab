#!/bin/bash
set -u
W=/srv/lanes/REBASE-1006/work
cd $W/upstream
rm -rf $W/wt/v2-tests-on-rb1006; git worktree prune
git worktree add -q --detach $W/wt/v2-tests-on-rb1006 rb1006
cp $W/wt/v2/qubes/tests/qmemman.py $W/wt/v2-tests-on-rb1006/qubes/tests/qmemman.py
for arm in v2 v2-tests-on-rb1006; do
  echo "===== arm $arm: $(git -C $W/wt/$arm rev-parse --short HEAD) $(git -C $W/wt/$arm status --short | tr '\n' ' ')"
  podman exec -w /w/wt/$arm -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
    python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py 2>&1 | grep -E 'passed|failed|^FAILED'
done
echo "===== black"; podman exec -w /w/wt/v2 rb1006-fc44 black -l80 --check --diff qubes/qmemman/systemstate.py qubes/tests/qmemman.py 2>&1 | tail -20
echo "===== pylint (CI command)"; podman exec -w /w/wt/v2 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc44 python3 -m pylint qubes > $W/pylint-ci-v2.txt 2>&1; echo "exit=$? $(grep -c -E ': [A-Z][0-9]{4}' $W/pylint-ci-v2.txt) messages; $(grep rated $W/pylint-ci-v2.txt)"; grep -E ': [A-Z][0-9]{4}' $W/pylint-ci-v2.txt | head
echo "===== mypy (CI flags)"; podman exec -w /w/wt/v2 rb1006-fc44 mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -2
echo V2-CHECKS-DONE
