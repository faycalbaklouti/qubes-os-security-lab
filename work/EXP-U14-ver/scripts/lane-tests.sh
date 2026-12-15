#!/bin/bash
# lane-tests.sh <repo> <ref>: run the audit lane's regression tests on a tree (in-container)
REPO=$1; REF=$2
rm -rf /tmp/src && git clone -q /w/src/$REPO /tmp/src && cd /tmp/src && git checkout -q "$REF"
export PYTHONPATH=/root/cac-main:/root/qrexec:/tmp/src
echo "## $REPO $REF $(git log -1 --format='%h %s' | cut -c1-70)"
if [ "$REPO" = qubes-manager ]; then
  make ui res translations >/dev/null 2>&1 || make ui res >/dev/null 2>&1
  cp /w/lane-tests/test_exp_u14_02_*.py /w/lane-tests/test_exp_u14_05_*.py qubesmanager/tests/
  xvfb-run -a python3 -m pytest -q -p no:cacheprovider -rA qubesmanager/tests/test_exp_u14_02_*.py qubesmanager/tests/test_exp_u14_05_*.py 2>&1 | grep -E "^(PASSED|FAILED|ERROR)|passed|failed" 
else
  cp /w/lane-tests/test_exp_u14_01_*.py /w/lane-tests/test_exp_u14_04_*.py qubes_config/tests/
  cp /w/lane-tests/test_exp_u14_03_*.py qui/tests/
  xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider -rA qubes_config/tests/test_exp_u14_01_*.py qubes_config/tests/test_exp_u14_04_*.py qui/tests/test_exp_u14_03_*.py 2>&1 | grep -E "^(PASSED|FAILED|ERROR)|passed|failed"
fi
