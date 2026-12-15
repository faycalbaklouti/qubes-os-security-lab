#!/bin/bash
# usage (in the test image, worktree at /src): pytest-inner.sh <test module> <pytest -k expression>
cd /src
export QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
echo "### ./run-tests $1 -k '$2'"
./run-tests -q -p no:cacheprovider -rfE "$1" -k "$2" 2>&1 \
    | grep -E '^(FAILED|ERROR) |^E  +[A-Za-z]+(Error|Exception)|passed|failed|deselected'
echo "### exit ${PIPESTATUS[0]}"
rm -rf test-packages/qubes.egg-info .coverage* .pytest_cache
find . -name __pycache__ -prune -exec rm -rf {} +
