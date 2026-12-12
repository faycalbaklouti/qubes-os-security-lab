#!/bin/sh
# usage: lint.sh <label> ; runs CI-style black, pylint and mypy on the working tree
label=$1
cd "$(dirname "$0")"
podman run --rm -v "$PWD:/w:Z" -w /w/qubes-core-admin qca-f41 sh -c '
set -x
git log --oneline -1; git status --short
black --version
black -l80 --diff --check qubes; echo "black-f41 exit=$?"
pylint --version
PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m pylint qubes/backup.py qubes/tests/backup.py; echo "pylint-files exit=$?"
PYTHONPATH=test-packages:/w/qubes-core-qrexec python3 -m pylint qubes > /tmp/pl.txt 2>&1; echo "pylint-full exit=$?"; tail -5 /tmp/pl.txt; grep -n "backup" /tmp/pl.txt
mypy --version
mypy --ignore-missing-imports --exclude tests/ qubes; echo "mypy exit=$?"
' > "logs/lint-$label.log" 2>&1
podman run --rm -v "$PWD:/w:Z" -w /w/qubes-core-admin registry.fedoraproject.org/fedora:44 sh -c '
dnf install -q -y python3-black >/dev/null 2>&1; black --version; black -l80 --diff --check qubes; echo "black-f44 exit=$?"' >> "logs/lint-$label.log" 2>&1
grep -E "exit=|rated|^black|^pylint |^mypy |Success|Found|error:" "logs/lint-$label.log"
