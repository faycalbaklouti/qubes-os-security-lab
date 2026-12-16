#!/bin/bash
# Run qubes-manager's CI jobs (.gitlab-ci.yml checks:pylint, checks:tests,
# checks:screenshots) on one checked-out tree, inside the CI image.
# usage: ci.sh <label> [pytest node ids...]   (node ids: run only those tests)
set -u
label=$1; shift
cd "${SRC:?}"
echo "## $label: qubes-manager $(git log -1 --format='%h %s') tree $(git rev-parse HEAD^{tree})"
cat /root/ci-versions.txt
export PATH=$PATH:$HOME/.local/bin
if [ $# -gt 0 ]; then
    make ui >/dev/null 2>&1 && make res >/dev/null 2>&1
    PYTHONPATH=/root/core-admin-client:${SRC}:. xvfb-run -a python3 -m pytest -p no:cacheprovider -q "$@" 2>&1 | tail -25
    echo "PYTEST_RC=${PIPESTATUS[0]}"
    exit 0
fi
echo "### checks:pylint"
PYTHONPATH=/root/core-admin-client python3 -m pylint qubesmanager 2>&1 | tail -8
echo "PYLINT_RC=${PIPESTATUS[0]}"
echo "### checks:tests"
make ui >/dev/null 2>&1 && make res >/dev/null 2>&1 || echo "make ui res FAILED"
PYTHONPATH=/root/core-admin-client:${SRC}:. xvfb-run -a ./run-tests.sh > /tmp/tests.log 2>&1
echo "TESTS_RC=$?"
grep -E "FAILED|ERROR|passed|failed" /tmp/tests.log | grep -v "PASSED" | tail -15
python3 -m coverage report 2>/dev/null | grep -E "clipboard|settings.py|clone_vm|qube_manager.py|restore|backup.py|qvm_template|utils.py|TOTAL"
echo "### checks:screenshots"
mkdir -p /tmp/shots
SCREENSHOT_DIR=/tmp/shots PYTHONPATH=/root/core-admin-client:${SRC}:. xvfb-run -a python3 -m pytest -p no:cacheprovider -q qubesmanager/tests/test_screenshots.py 2>&1 | tail -3
