#!/bin/bash
# in-container test run: in-ctr-test.sh <ref> <patch-or-none> <pytest-selection...>
set -u
REF=$1; PATCH=$2; shift 2
cat /root/deps.txt
rm -rf /tmp/qm && git clone -q /w/qubes-manager /tmp/qm && cd /tmp/qm && git checkout -q "$REF" && git log -1 --format='qubes-manager %H %s'
if [ "$PATCH" != none ]; then git apply --index "/w/patches/$PATCH" && echo "applied $PATCH" && git diff --cached --stat; fi
make ui res >/dev/null 2>&1 || { echo "make ui res failed"; make ui res; exit 2; }
python3 --version; python3 -c "import PyQt6.QtCore as q; print('PyQt6', q.PYQT_VERSION_STR, 'Qt', q.QT_VERSION_STR)"; python3 -m pytest --version
export PYTHONPATH=/root/core-admin-client:/tmp/qm
if [ $# -gt 0 ]; then
  xvfb-run -a python3 -m pytest -p no:cacheprovider -vv "$@"
else
  xvfb-run -a ./run-tests.sh
fi
echo "PYTEST_RC=$?"
