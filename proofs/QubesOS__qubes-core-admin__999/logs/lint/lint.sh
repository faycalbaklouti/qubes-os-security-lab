#!/bin/bash
# The lint jobs of qubes-core-admin's .gitlab-ci.yml for one run: lint (black -l80 on qubes), checks:pylint, mypy.
# usage: lint.sh <container> <run-dir>      (run on the host; the tools run in the Fedora 41 container)
set -u
C=$1; RUN=$2
W=/work
OUT=$W/logs/lint; mkdir -p $OUT
x() { podman exec -w /w/$RUN -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C "$@"; }
{
echo "===== run $RUN: $(git -C $W/$RUN rev-parse HEAD) dirty=$(git -C $W/$RUN status --short | wc -l)"
echo "--- $(x black --version | head -1): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes"
x black -l80 --diff --check --extend-exclude artifacts/ qubes > $OUT/black-$RUN.txt 2>&1; echo "black exit=$?"; tail -2 $OUT/black-$RUN.txt
echo "--- $(x python3 -m pylint --version | head -1): PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes"
x nice -n 10 python3 -m pylint qubes > $OUT/pylint-$RUN.txt 2>&1; echo "pylint exit=$?"
grep -E '^[a-z].*: [A-Z][0-9]{4}' $OUT/pylint-$RUN.txt | sed -e 's/\x1b\[[0-9;]*m//g' -e 's/:[0-9]*:[0-9]*:/:/' | sort > $OUT/pylint-$RUN.msgs
echo "pylint messages: $(wc -l < $OUT/pylint-$RUN.msgs)"; grep -E 'rated at' $OUT/pylint-$RUN.txt | sed -e 's/\x1b\[[0-9;]*m//g' | tail -1
echo "--- $(x mypy --version): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes"
x nice -n 10 mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > $OUT/mypy-$RUN.txt 2>&1; echo "mypy exit=$?"; tail -1 $OUT/mypy-$RUN.txt
echo "LINT-DONE $RUN"
} > $OUT/lint-$RUN.txt 2>&1
