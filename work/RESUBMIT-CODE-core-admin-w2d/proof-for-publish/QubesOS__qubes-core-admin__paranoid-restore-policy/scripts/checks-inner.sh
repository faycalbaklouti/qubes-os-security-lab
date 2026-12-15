#!/bin/bash
# Runs inside the Fedora 41 test image, with a qubes-core-admin worktree at /src.
# usage: COMMIT=<sha> TREE=<sha> checks-inner.sh <label> <test module>...
# CI's three lint commands on the whole package, then the given test modules.
# The worktree's git metadata is not mounted, so the host passes the hashes.
cd /src
export QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
LABEL=$1
shift
echo "### $(date -u +%FT%TZ) $LABEL: commit $COMMIT tree $TREE"
echo "### black -l80 --check --extend-exclude artifacts/ qubes  ($(python3 -m black --version | head -1))"
python3 -m black -l80 --check --extend-exclude artifacts/ qubes 2>&1 | tail -3
echo "### black exit ${PIPESTATUS[0]}"
echo "### python3 -m pylint qubes  ($(python3 -m pylint --version | head -1))"
python3 -m pylint -j 4 qubes 2>&1 | grep -E '^(qubes/|\*{5}|Your code)' | sed 's/:[0-9]*:[0-9]*:/:/' | sort
echo "### pylint exit ${PIPESTATUS[0]}"
echo "### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  ($(mypy --version))"
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -3
echo "### mypy exit ${PIPESTATUS[0]}"
echo "### ./run-tests $*"
./run-tests -q -p no:cacheprovider -rfE "$@" 2>&1 | grep -E '^(FAILED|ERROR) |passed|failed|error' | sed 's/ - .*//'
echo "### run-tests exit ${PIPESTATUS[0]} $(date -u +%FT%TZ)"
rm -rf test-packages/qubes.egg-info .mypy_cache .coverage* .pytest_cache
find . -name __pycache__ -prune -exec rm -rf {} +
