#!/bin/sh
wt=$1
SRC=/srv/lanes/RESUBMIT-CODE-core-admin-w2c/src
exec podman run --rm --network=none -v "$SRC:$SRC" -w "$SRC/wt/$wt" -e HOME=/tmp localhost/w2c-f41 sh -c '
export PYTHONPATH=test-packages:/opt/qubes-core-qrexec
git config --global --add safe.directory "*" >/dev/null 2>&1
echo "== tree: $(git log --oneline -1)"
echo "== black $(black --version | head -1)"
black -l80 --check --extend-exclude artifacts/ qubes 2>&1 | tail -3; echo "black rc=$?"
echo "== pylint $(python3 -m pylint --version | head -1)"
python3 -m pylint -j 3 qubes > /tmp/pylint.txt 2>&1; echo "pylint rc=$?"; grep -E "^qubes/|rated" /tmp/pylint.txt | tail -12
echo "== mypy $(mypy --version)"
mypy --cache-dir=/tmp/mypy --non-interactive --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -3; echo "mypy rc=$?"
rm -rf test-packages/qubes.egg-info; find . -name __pycache__ -type d -prune -exec rm -rf {} + 2>/dev/null; true'
