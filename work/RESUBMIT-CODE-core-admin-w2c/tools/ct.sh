#!/bin/sh
set -eu
wt=$1; shift
SRC=/srv/lanes/RESUBMIT-CODE-core-admin-w2c/src
exec podman run --rm --network=none -v "$SRC:$SRC" -w "$SRC/wt/$wt" -e QUBES_TEST_SKIP_DEP=1 -e HOME=/tmp localhost/w2c-f41 sh -c '
export PYTHONPATH=test-packages:/opt/qubes-core-qrexec
git config --global --add safe.directory "*" >/dev/null 2>&1 || true
"$@"; rc=$?
rm -rf test-packages/qubes.egg-info .coverage .coverage.* .pytest_cache
find . -name __pycache__ -type d -prune -exec rm -rf {} + 2>/dev/null
exit $rc' sh "$@"
