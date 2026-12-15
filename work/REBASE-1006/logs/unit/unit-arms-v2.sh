#!/bin/bash
# qubes.tests.qmemman arms for the final head c8ec85a1, the full suite, and CI's lint checks, in the same containers as before.
set -u
cd /srv/lanes/REBASE-1006/work/upstream
W=/srv/lanes/REBASE-1006/work
git worktree prune
for a in v2-tests-on-main v2-no-claim-flag; do rm -rf $W/wt/$a; done
git worktree add -q --detach $W/wt/v2-tests-on-main rb1006v2
git -C $W/wt/v2-tests-on-main checkout -q origin/main -- qubes/qmemman qubes/tools/qmemmand.py
git worktree add -q --detach $W/wt/v2-no-claim-flag rb1006v2
python3 - <<'PY'
p = "/srv/lanes/REBASE-1006/work/wt/v2-no-claim-flag/qubes/tools/qmemmand.py"
s = open(p).read()
old = 'resp = "OK"\n                            got_memory = True\n'
assert s.count(old) == 1
open(p, "w").write(s.replace(old, 'resp = "OK"\n'))
PY
for arm in c1 v2 v2-tests-on-main v2-tests-on-rb1006 v2-no-claim-flag; do
  echo "===== arm $arm: $(git -C $W/wt/$arm rev-parse --short HEAD) $(git -C $W/wt/$arm status --short | tr '\n' ' ')"
  podman exec -w /w/wt/$arm -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
    python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py 2>&1 | grep -E 'passed|failed|^FAILED' | tail -${TAIL:-4}
done
echo "===== full suite on v2"
podman exec -w /w/wt/v2 -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
  timeout 3000 python3 -m pytest -q -p no:cacheprovider -rfE --continue-on-collection-errors --ignore=qubes/tests/integ qubes/tests > $W/full-tests-v2.txt 2>&1
tail -1 $W/full-tests-v2.txt
grep -E '^(FAILED|ERROR) ' $W/full-tests-v2.txt | sed -e 's/ - .*//' | sort > $W/full-tests-v2.fails
echo "failed/error: $(wc -l < $W/full-tests-v2.fails); only on v2: [$(comm -13 $W/full-tests-main.fails $W/full-tests-v2.fails | tr '\n' ' ')]; only on main: [$(comm -23 $W/full-tests-main.fails $W/full-tests-v2.fails | tr '\n' ' ')]"
echo "===== pylint (CI command)"; podman exec -w /w/wt/v2 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc44 python3 -m pylint qubes > $W/pylint-ci-v2.txt 2>&1; echo "exit=$? $(grep -c -E ': [A-Z][0-9]{4}' $W/pylint-ci-v2.txt) messages; $(grep rated $W/pylint-ci-v2.txt)"
echo "===== black"; podman exec -w /w/wt/v2 rb1006-fc44 black -l80 --check --extend-exclude artifacts/ qubes 2>&1 | tail -1
echo "===== mypy"; podman exec -w /w/wt/v2 rb1006-fc44 mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -1
echo UNIT-V2-DONE
