#!/bin/bash
# in-container: unit.sh <ref> <pytest args...>   (a fresh clone, generated files built as CI does)
set -u
REF=$1; shift
rm -rf /tmp/qm && git clone -q /w/src/qubes-manager /tmp/qm && cd /tmp/qm && git checkout -q "$REF"
echo "qubes-manager $REF $(git log -1 --format='%h tree %t %s')"
make ui >/dev/null 2>&1 && make res >/dev/null 2>&1 || { echo "make ui res failed"; exit 2; }
PYTHONPATH=/root/core-admin-client:/root/manager:. xvfb-run -a python3 -m pytest -p no:cacheprovider -q "$@" 2>&1 | grep -v "^$" | tail -25
echo "PYTEST_RC=${PIPESTATUS[0]}"
