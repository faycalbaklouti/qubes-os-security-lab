#!/bin/bash
# IF10-6829-REWORK lint inside localhost/if10rw-f41: the upstream CI commands (.gitlab-ci.yml) on main and on the fix, plus black -l80
cd /w
R=/w/qubes-core-admin
python3 -m venv /tmp/lv && /tmp/lv/bin/pip -q install pylint black mypy types-docutils types-PyYAML lxml jinja2 docutils pyyaml >/dev/null 2>&1
echo "== lint $(date -u +%FT%TZ) $(/tmp/lv/bin/pylint --version | head -1); $(/tmp/lv/bin/black --version | head -1); $(/tmp/lv/bin/mypy --version)"
git -C $R worktree prune
for ref in origin/main fix/hvm-stubdom-netvm-change; do
  t=/w/wt-lint; rm -rf $t; git -C $R worktree add -q --detach $t $ref
  echo "######## $ref ($(git -C $t rev-parse --short HEAD))"
  cd $t
  echo "### black -l80 --check on the four files the fix changes"
  /tmp/lv/bin/black -l80 --check qubes/vm/mix/net.py qubes/app.py qubes/tests/vm/mix/net.py qubes/tests/app.py 2>&1 | tail -2
  echo "### pylint, CI command: PYTHONPATH=test-packages:qubes-core-qrexec python3 -m pylint qubes"
  PYTHONPATH=test-packages:/w/qubes-core-qrexec /tmp/lv/bin/python -m pylint qubes > /w/logs/pylint-${ref##*/}.txt 2>&1
  echo "exit $?; $(grep -cE ': [CRWEF][0-9]{4}' /w/logs/pylint-${ref##*/}.txt) messages; $(grep 'rated at' /w/logs/pylint-${ref##*/}.txt)"
  grep -E ': [CRWEF][0-9]{4}' /w/logs/pylint-${ref##*/}.txt | sed 's/^/    /'
  echo "### mypy, CI arguments: --ignore-missing-imports --exclude tests/ qubes"
  /tmp/lv/bin/mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -3
  cd /w; git -C $R worktree remove --force $t
done
echo "### pylint messages that differ between main and the fix (file and message id)"
diff <(sed -nE 's/^([^:]*):[0-9]+:[0-9]+: ([A-Z][0-9]+).*/\1 \2/p' /w/logs/pylint-main.txt | sort) <(sed -nE 's/^([^:]*):[0-9]+:[0-9]+: ([A-Z][0-9]+).*/\1 \2/p' /w/logs/pylint-hvm-stubdom-netvm-change.txt | sort) && echo "none: same messages on main and with the fix"
echo "== lint end $(date -u +%FT%TZ)"
