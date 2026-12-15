#!/bin/bash
cd /w
echo "== lint $(date -u +%FT%TZ) $(black --version | head -1); $(python3 -m pylint --version | head -1); $(python3 -m mypy --version)"
rm -rf /w/wt-main-l; git -C qubes-core-admin worktree prune; git -C qubes-core-admin worktree add -q --detach /w/wt-main-l origin/main
for t in wt-main-l qubes-core-admin; do
  echo "######## tree $t ($(git -C /w/$t rev-parse --short HEAD))"
  cd /w/$t
  echo "### black -l80 --check (changed files)"; black -l80 --check qubes/vm/mix/net.py qubes/tests/vm/mix/net.py 2>&1 | tail -3
  echo "### pylint (Fedora 44 package) on the two files"; PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m pylint qubes/vm/mix/net.py qubes/tests/vm/mix/net.py 2>&1 | tail -8
  echo "### mypy (CI arguments, whole package)"; python3 -m mypy --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -3
  cd /w
done
python3 -m venv /tmp/pl && /tmp/pl/bin/pip -q install pylint lxml jinja2 docutils pyyaml >/dev/null 2>&1
echo "### pylint from PyPI ($(/tmp/pl/bin/pylint --version | head -1)), CI command 'python3 -m pylint qubes', main vs fix branch"
for t in wt-main-l qubes-core-admin; do ( cd /w/$t && PYTHONPATH=test-packages:/w/qubes-core-qrexec /tmp/pl/bin/python -m pylint qubes > /w/logs/pylint-$t.txt 2>&1; echo "$t: exit $? $(grep -c ': [CRWEF][0-9]' /w/logs/pylint-$t.txt) messages, $(tail -2 /w/logs/pylint-$t.txt | head -1)" ); done
diff <(sed -n 's/^\([^:]*\):[0-9]*:[0-9]*: \([A-Z][0-9]*\).*/\1 \2/p' /w/logs/pylint-wt-main-l.txt | sort) <(sed -n 's/^\([^:]*\):[0-9]*:[0-9]*: \([A-Z][0-9]*\).*/\1 \2/p' /w/logs/pylint-qubes-core-admin.txt | sort) && echo "pylint: same messages on main and on the fix branch"
git -C qubes-core-admin worktree remove --force /w/wt-main-l
echo "== lint end $(date -u +%FT%TZ)"
