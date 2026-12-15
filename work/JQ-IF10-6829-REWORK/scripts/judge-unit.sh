#!/bin/bash
# JQ-IF10-6829-REWORK judge re-run (inside Fedora 41): the two new tests and the wider suites
# on current upstream main merged with the fix commit, plus the same suites on main alone.
set -u
cd /w
R=/w/qubes-core-admin
echo "== judge-unit $(date -u +%FT%TZ) python=$(python3 -V 2>&1) pytest=$(python3 -m pytest --version 2>&1)"
MAIN=$(git -C $R rev-parse upstream/main); FIX=$(git -C $R rev-parse fix/hvm-stubdom-netvm-change)
echo "main=$MAIN fix=$FIX tree=$(git -C $R rev-parse $FIX^{tree})"
NEW="qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic"
run() { local t=$1; shift; ( cd $t && export PYTHONPATH=test-packages:/w/qubes-core-qrexec QUBES_TEST=1 && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; python3 -m pytest -p no:cacheprovider "$@" 2>&1 | grep -v '^$' | tail -"${TAILN:-30}" ); }
git -C $R worktree prune
rm -rf /w/wt-merge; git -C $R worktree add -q --detach /w/wt-merge $MAIN
git -C /w/wt-merge -c user.name=judge -c user.email=judge@invalid merge -q --no-ff --no-edit $FIX
echo "### merged tree: main $(git -C $R log -1 --format=%h $MAIN) + fix $(git -C $R log -1 --format=%h $FIX); diff to main: $(git -C /w/wt-merge diff --stat $MAIN | tail -1)"
echo "### ARM A: merged tree with qubes/app.py and qubes/vm/mix/net.py back at main (new tests, no fix; expect both to fail)"
rm -rf /w/wt-nofix; git -C $R worktree add -q --detach /w/wt-nofix $(git -C /w/wt-merge rev-parse HEAD)
git -C /w/wt-nofix checkout -q $MAIN -- qubes/app.py qubes/vm/mix/net.py
git -C /w/wt-nofix status --short | sed 's/^/    changed: /'
run /w/wt-nofix -q --tb=line -p no:warnings $NEW
echo "### ARM B: merged tree, main + fix (expect both to pass)"
run /w/wt-merge -q --tb=line -p no:warnings $NEW -v
echo "### merged tree: net mixin tests and the netvm tests in app.py"
TAILN=8 run /w/wt-merge -q qubes/tests/vm/mix/net.py qubes/tests/app.py -k "NetVMMixin or netvm"
echo "### merged tree: qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py"
TAILN=14 run /w/wt-merge -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
echo "### current main alone, same wider suites (baseline)"
rm -rf /w/wt-main; git -C $R worktree add -q --detach /w/wt-main $MAIN
TAILN=14 run /w/wt-main -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
git -C $R worktree remove --force /w/wt-merge; git -C $R worktree remove --force /w/wt-nofix; git -C $R worktree remove --force /w/wt-main
echo "== judge-unit end $(date -u +%FT%TZ)"
