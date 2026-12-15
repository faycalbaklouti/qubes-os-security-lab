#!/bin/bash
# EXP-U27-ver: black and pylint on the revised finding-01 commit, compared with its parent (throwaway clone and venv in the lane dir)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; R=/srv/qubes-lab/repos/qubes-core-admin
BASE=e4f81ba169bc5cd467c26ab9cf7f2970497a07af
L=$V/logs/lint-f1.log; W=$V/tmp-lint
exec > $L 2>&1
echo "== $(date -u +%FT%TZ) black and pylint on finding-01's commit (parent $BASE)"
rm -rf $W; mkdir -p $W
git clone -q --no-checkout --shared $R $W/base && git -C $W/base checkout -q --detach $BASE || { echo "clone failed"; exit 1; }
cp -r $W/base $W/fix
( cd $W/fix && git -c user.name=x -c user.email=x@invalid am -q $V/finding-01/patch/0001-api-internal-drop-expired-firewall-rules-on-resume.patch && git log -1 --format='applied: %s' )
python3 -m venv $W/venv && $W/venv/bin/pip install -q black pylint lxml jinja2 docutils PyYAML 2>&1 | tail -n 2
$W/venv/bin/black --version; $W/venv/bin/pylint --version | head -n 1
echo "--- black configuration in the repository:"; ( cd $W/fix && ls pyproject.toml .black 2>/dev/null; grep -n -A3 "black" setup.cfg pyproject.toml tox.ini 2>/dev/null | head; grep -rn "black" .gitlab-ci.yml ci/ 2>/dev/null | head -5 )
for t in base fix; do
  echo "--- black --check -l 80 on the two files, tree: $t"
  ( cd $W/$t && $W/venv/bin/black --check -l 80 qubes/api/internal.py qubes/tests/api_internal.py 2>&1 | tail -n 4 )
done
echo "--- black --diff -l 80 on the two files of the fixed tree (empty means no change wanted):"
( cd $W/fix && $W/venv/bin/black --diff -l 80 qubes/api/internal.py qubes/tests/api_internal.py 2>/dev/null | head -n 40 )
for t in base fix; do
  ( cd $W/$t && ls .pylintrc > /dev/null && PYTHONPATH=test-packages:/srv/qubes-lab/repos/qubes-core-qrexec $W/venv/bin/python3 -m pylint qubes/api/internal.py qubes/tests/api_internal.py > $W/pylint-raw-$t.txt 2>&1; echo "pylint exit status, tree $t: $?" )
  grep -E "^qubes/" $W/pylint-raw-$t.txt | sed -E 's/:[0-9]+:[0-9]+:/:/' | sort > $W/pylint-$t.txt
  echo "--- pylint (.pylintrc of the repository, PYTHONPATH=test-packages:qubes-core-qrexec, as in .gitlab-ci.yml) on qubes/api/internal.py and qubes/tests/api_internal.py, tree $t: $(wc -l < $W/pylint-$t.txt) message lines; raw output tail:"
  tail -n 5 $W/pylint-raw-$t.txt | cut -c1-200
done
echo "--- messages only in the fixed tree (line numbers removed before comparing):"
comm -13 $W/pylint-base.txt $W/pylint-fix.txt
echo "--- messages only in the parent tree:"
comm -23 $W/pylint-base.txt $W/pylint-fix.txt
echo "--- first messages of the fixed tree, for context:"; head -n 6 $W/pylint-fix.txt | cut -c1-200
rm -rf $W
echo "== done $(date -u +%FT%TZ); throwaway clone and venv removed"
