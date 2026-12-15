#!/bin/bash
# ci.sh <worktree> [pytest args]: the checks of .gitlab-ci.yml (checks:tests,
# checks:pylint with mypy, checks:black) on /w/<worktree> in the CI image.
# Adapted from the sibling lane's tmp/ci/ci.sh (no git calls: the worktree's
# .git file points at a host path).
wt=$1; shift
cd /w/$wt || exit 2
export PYTHONPATH=/w/core-admin-client:/w/core-qrexec
echo "== $wt: python $(python3 -V 2>&1 | cut -d' ' -f2), black $(black --version | head -1 | awk '{print $2}'), pylint $(python3 -m pylint --version | head -1 | awk '{print $2}')"
if [ "${ONLY:-}" != lint ]; then
  echo "== checks:tests"
  xvfb-run -a ./run-tests.sh -p no:cacheprovider "$@" 2>&1 | tail -n ${TAIL:-25}
  echo "tests exit=${PIPESTATUS[0]}"
fi
if [ "${ONLY:-}" != tests ]; then
  echo "== checks:pylint"
  python3 -m pylint --rcfile=.pylintrc qui qubes_config 2>&1 | tail -n 12
  echo "pylint exit=${PIPESTATUS[0]}"
  echo "== mypy"
  mypy 2>&1 | tail -n 5
  echo "mypy exit=${PIPESTATUS[0]}"
  echo "== checks:black"
  black -l88 --check --extend-exclude artifacts/ . 2>&1 | tail -n 5
  echo "black exit=${PIPESTATUS[0]}"
fi
