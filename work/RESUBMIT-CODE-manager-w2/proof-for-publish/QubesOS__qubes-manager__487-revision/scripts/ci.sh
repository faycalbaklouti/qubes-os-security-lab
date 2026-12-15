#!/bin/bash
# in-container: the two GitLab CI jobs of qubes-manager, as .gitlab-ci.yml runs them, on <ref>
set -u
REF=$1
cat /root/deps.txt; python3 --version; python3 -c "import PyQt6.QtCore as q; print('PyQt6', q.PYQT_VERSION_STR, 'Qt', q.QT_VERSION_STR)"; python3 -m pytest --version; python3 -m pylint --version | head -1
rm -rf /tmp/qm && git clone -q /w/src/qubes-manager /tmp/qm && cd /tmp/qm && git checkout -q "$REF"
echo "=== qubes-manager $REF $(git log -1 --format='%h tree %t %s')"
echo "=== checks:pylint: PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager"
PYTHONPATH=/root/core-admin-client python3 -m pylint qubesmanager 2>&1 | tail -4; echo "PYLINT_RC=${PIPESTATUS[0]}"
echo "=== checks:tests: make ui; make res; PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh; coverage report"
make ui >/dev/null 2>&1 && make res >/dev/null 2>&1 || { echo "make ui res failed"; exit 2; }
PYTHONPATH=/root/core-admin-client:/root/manager:. xvfb-run -a ./run-tests.sh > /tmp/tests.out 2>&1; rc=$?
grep -E "FAILED|ERROR|test_605|test_60[0-4]|passed|failed" /tmp/tests.out | tail -20; echo "TESTS_RC=$rc"
coverage report 2>/dev/null | tail -2
