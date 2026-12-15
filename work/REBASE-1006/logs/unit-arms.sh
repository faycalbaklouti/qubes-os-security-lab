#!/bin/bash
# Run qubes.tests.qmemman for every arm of the three-arm check, inside the fc41 container.
set -u
cd /srv/lanes/REBASE-1006/work/upstream
W=/srv/lanes/REBASE-1006/work
rm -rf $W/wt && mkdir -p $W/wt
git worktree prune
add() { git worktree add -q --detach $W/wt/$1 $2; }
add main origin/main
add c1 d5ecd3e8
add c2 rb1006
# commit 2's tests on main's code (the baseline arm, and the same tree as commit 2 with its code reverted)
add c2-tests-on-main rb1006
git -C $W/wt/c2-tests-on-main checkout -q origin/main -- qubes/qmemman qubes/tools/qmemmand.py
# commit 2 without the one line that makes a successful claim set force_refresh_domain_list
add c2-no-claim-flag rb1006
python3 - <<'PY'
p = "/srv/lanes/REBASE-1006/work/wt/c2-no-claim-flag/qubes/tools/qmemmand.py"
s = open(p).read()
old = 'resp = "OK"\n                            got_memory = True\n'
assert s.count(old) == 1
open(p, "w").write(s.replace(old, 'resp = "OK"\n'))
PY
for arm in main c1 c2 c2-tests-on-main c2-no-claim-flag; do
  echo "===== arm $arm: $(git -C $W/wt/$arm rev-parse --short HEAD) $(git -C $W/wt/$arm status --short | tr '\n' ' ')"
  podman exec -w /w/wt/$arm -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
    python3 -m pytest -q -p no:cacheprovider qubes/tests/qmemman.py 2>&1 | tail -${TAIL:-12}
done
