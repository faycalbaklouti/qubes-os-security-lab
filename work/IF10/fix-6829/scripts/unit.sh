#!/bin/bash
# IF10 unit tests for the #6829 guard, inside localhost/if10-f41 (Fedora 41, like dom0)
cd /w
echo "== unit $(date -u +%FT%TZ) python=$(python3 -V 2>&1) pytest=$(python3 -m pytest --version 2>&1)"
rm -rf /w/wt-main; git -C /w/qubes-core-admin worktree prune
git -C /w/qubes-core-admin worktree add -q --detach /w/wt-main origin/main
git -C /w/wt-main checkout -q fix/hvm-stubdom-netvm-change -- qubes/tests/vm/mix/net.py
run() { # $1 tree, rest pytest args
  local t=$1; shift
  ( cd $t && export PYTHONPATH=test-packages:/w/qubes-core-qrexec QUBES_TEST=1 && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; python3 -m pytest -p no:cacheprovider "$@" 2>&1 | tail -25 )
}
echo "### 1. upstream main $(git -C /w/wt-main rev-parse --short HEAD) with only the new test (no fix): expect test_147 to fail"
run /w/wt-main -q qubes/tests/vm/mix/net.py -k test_147
echo "### 2. fix branch $(git -C /w/qubes-core-admin rev-parse --short HEAD): net mixin tests"
run /w/qubes-core-admin -q qubes/tests/vm/mix/net.py
echo "### 3. fix branch: qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py"
run /w/qubes-core-admin -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
echo "### 4. upstream main, same wider suites (baseline for comparison)"
git -C /w/wt-main checkout -q origin/main -- qubes/tests/vm/mix/net.py
run /w/wt-main -q qubes/tests/vm qubes/tests/app.py qubes/tests/api_admin.py qubes/tests/firewall.py
git -C /w/qubes-core-admin worktree remove --force /w/wt-main
echo "== unit end $(date -u +%FT%TZ)"
