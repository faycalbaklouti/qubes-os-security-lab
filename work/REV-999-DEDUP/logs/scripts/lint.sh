#!/bin/bash
# The lint jobs of qubes-core-admin's .gitlab-ci.yml for one arm: lint (black -l80 on qubes), checks:pylint, mypy.
# usage: lint.sh <container> <arm-dir>      (run on the host; the tools run in the Fedora 41 container)
set -u
C=$1; ARM=$2
W=/srv/lanes/REV-999-DEDUP/tmp/work
OUT=$W/logs/lint; mkdir -p $OUT
x() { podman exec -w /w/$ARM -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C "$@"; }
{
echo "===== arm $ARM: $(git -C $W/$ARM rev-parse HEAD) dirty=$(git -C $W/$ARM status --short | wc -l)"
echo "--- $(x black --version | head -1): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes"
x black -l80 --diff --check --extend-exclude artifacts/ qubes > $OUT/black-$ARM.txt 2>&1; echo "black exit=$?"; tail -2 $OUT/black-$ARM.txt
echo "--- $(x python3 -m pylint --version | head -1): PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes"
x nice -n 10 python3 -m pylint qubes > $OUT/pylint-$ARM.txt 2>&1; echo "pylint exit=$?"
grep -E '^[a-z].*: [A-Z][0-9]{4}' $OUT/pylint-$ARM.txt | sed -e 's/\x1b\[[0-9;]*m//g' -e 's/:[0-9]*:[0-9]*:/:/' | sort > $OUT/pylint-$ARM.msgs
echo "pylint messages: $(wc -l < $OUT/pylint-$ARM.msgs)"; grep -E 'rated at' $OUT/pylint-$ARM.txt | sed -e 's/\x1b\[[0-9;]*m//g' | tail -1
echo "--- $(x mypy --version): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes"
x nice -n 10 mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > $OUT/mypy-$ARM.txt 2>&1; echo "mypy exit=$?"; tail -1 $OUT/mypy-$ARM.txt
echo "LINT-DONE $ARM"
} > $OUT/lint-$ARM.txt 2>&1
