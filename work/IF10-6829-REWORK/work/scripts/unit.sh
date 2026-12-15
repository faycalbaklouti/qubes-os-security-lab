#!/bin/bash
# IF10-6829-REWORK unit tests, inside localhost/if10rw-f41 (Fedora 41, like dom0): four arms + wider suites
cd /w
echo "== unit $(date -u +%FT%TZ) python=$(python3 -V 2>&1) pytest=$(python3 -m pytest --version 2>&1)"
R=/w/qubes-core-admin
FIX=$(git -C $R rev-parse fix/hvm-stubdom-netvm-change)
HELD=$(git -C $R rev-parse held/fix/hvm-stubdom-netvm-change)
echo "main=$(git -C $R rev-parse origin/main) fix=$FIX held=$HELD"
NEW="qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_147_netvm_change_emulated_nic qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_change_emulated_nic"
git -C $R worktree prune
run() { # $1 tree, rest pytest args
  local t=$1; shift
  ( cd $t && export PYTHONPATH=test-packages:/w/qubes-core-qrexec QUBES_TEST=1 && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; python3 -m pytest -p no:cacheprovider "$@" 2>&1 | grep -v '^$' | tail -"${TAILN:-30}" )
}
arm() { # $1 label, $2 base commit, $3 worktree name
  rm -rf /w/$3; git -C $R worktree add -q --detach /w/$3 $2
  git -C /w/$3 checkout -q $FIX -- qubes/tests/vm/mix/net.py qubes/tests/app.py
  echo "### $1: $(git -C /w/$3 log -1 --format='%h %s') + the new tests from the fix commit"
  git -C /w/$3 status --short | sed 's/^/    changed: /'
  run /w/$3 -q --tb=line -p no:warnings $NEW
  git -C $R worktree remove --force /w/$3
}
arm "ARM 1 upstream main, no fix (expect both new tests to fail)" origin/main wt-main
arm "ARM 1b held commit 4d7b3a58 (expect test_210 to fail: qubes detached before the refusal)" $HELD wt-held
echo "### ARM 2 fix $(git -C $R log -1 --format='%h %s' $FIX) (expect both to pass)"
rm -rf /w/wt-fix; git -C $R worktree add -q --detach /w/wt-fix $FIX
run /w/wt-fix -q --tb=line -p no:warnings $NEW -v
echo "### ARM 3 fix reverted: git revert of the fix commit, new tests kept (expect both to fail)"
git -C /w/wt-fix -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com revert --no-edit $FIX >/dev/null
git -C /w/wt-fix checkout -q $FIX -- qubes/tests/vm/mix/net.py qubes/tests/app.py
echo "    tree: $(git -C /w/wt-fix log -1 --format='%h %s'); diff to main outside the tests: [$(git -C /w/wt-fix diff --stat origin/main -- . ':!qubes/tests' | tail -1)]"
run /w/wt-fix -q --tb=line -p no:warnings $NEW
git -C $R worktree remove --force /w/wt-fix
echo "### fix: net mixin tests and the netvm tests in app.py"
rm -rf /w/wt-fix; git -C $R worktree add -q --detach /w/wt-fix $FIX
TAILN=8 run /w/wt-fix -q qubes/tests/vm/mix/net.py qubes/tests/app.py -k "NetVMMixin or netvm"
echo "### fix: qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py"
TAILN=14 run /w/wt-fix -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
git -C $R worktree remove --force /w/wt-fix
echo "### upstream main, same wider suites (baseline)"
rm -rf /w/wt-main; git -C $R worktree add -q --detach /w/wt-main origin/main
TAILN=14 run /w/wt-main -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
git -C $R worktree remove --force /w/wt-main
echo "== unit end $(date -u +%FT%TZ)"
