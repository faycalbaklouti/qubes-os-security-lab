#!/bin/sh
# usage: lint_admin.sh <label> ; lints /w/qubes-core-admin working tree (copied)
cp -a /w/qubes-core-admin $HOME/src; cd $HOME/src
export PATH="$HOME/.local/bin:$PATH"
pip3 install --quiet --user "black==26.5.1" >/dev/null 2>&1
out=/w/ci/out/v2-lint-core-admin-$1
git log -1 --format="HEAD %H tree %T" > $out.txt
echo "== pylint (PYTHONPATH=test-packages:qrexec python3 -m pylint qubes)" >> $out.txt
PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m pylint qubes > $out.pylint.txt 2>&1; echo "pylint rc=$?" >> $out.txt
grep "rated" $out.pylint.txt >> $out.txt
echo "== mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes" >> $out.txt
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > $out.mypy.txt 2>&1; echo "mypy rc=$?" >> $out.txt
tail -1 $out.mypy.txt >> $out.txt
echo "== black $(black --version | head -1) -l80 --check ." >> $out.txt
black -l80 --check . > $out.black.txt 2>&1; echo "black rc=$?" >> $out.txt
tail -1 $out.black.txt >> $out.txt
echo "== pylint changed file only" >> $out.txt
PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m pylint qubes/tests/integ/backupdispvm.py 2>&1 | tail -3 >> $out.txt
cat $out.txt
