#!/bin/bash
# usage: ci-run.sh <srcdir> <label> : black, pylint on changed files, backup-related unit tests
SRC="$1"; LABEL="$2"
echo "== $LABEL host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "== git: $(git -C $SRC log -1 --format='%H %s') ; dirty files:"; git -C $SRC status --short
podman run --rm --network=none -v "$SRC":/src:ro,Z -w /src -e PYTHONDONTWRITEBYTECODE=1 localhost/r8867-ci:latest bash -c '
  echo "== black $(black --version | head -1)"; black -l80 --check --diff qubes/backup.py qubes/tests/api_admin.py qubes/tests/integ/backup.py; echo "black exit $?"
  echo "== pylint $(python3 -m pylint --version | head -1)"
  PYTHONPATH=test-packages:/qubes-core-qrexec python3 -m pylint --rcfile=.pylintrc qubes/backup.py qubes/tests/integ/backup.py qubes/tests/api_admin.py 2>&1 | tail -25; echo "pylint exit ${PIPESTATUS[0]}"
  echo "== pytest backup unit tests"
  cd /tmp && cp -a /src /tmp/src && cd /tmp/src
  python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; export QUBES_TEST=1
  PYTHONPATH=test-packages:/qubes-core-qrexec python3 -m pytest -p no:cacheprovider -q -k "backup" qubes/tests/api_admin.py qubes/tests/backup.py 2>&1 | tail -25; echo "pytest exit ${PIPESTATUS[0]}"
'
