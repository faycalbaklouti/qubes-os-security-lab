#!/bin/bash
set -u
REF=$1
rm -rf /tmp/qm && git clone -q /w/src/qubes-manager /tmp/qm && cd /tmp/qm && git checkout -q "$REF"
echo "qubes-manager $REF $(git log -1 --format='%h tree %t') on $(git log -1 --format='%h %s' HEAD~1)"
make ui >/dev/null 2>&1 && make res >/dev/null 2>&1 || { echo "make ui res failed"; exit 2; }
PYTHONPATH=/root/core-admin-client:/root/manager:. xvfb-run -a python3 -m pytest -p no:cacheprovider -q -s qubesmanager/tests/test_vm_settings.py -k test_zz_exp 2>&1 | grep -E "^EXP|passed|failed|Error" 
echo "PYTEST_RC=${PIPESTATUS[0]}"
