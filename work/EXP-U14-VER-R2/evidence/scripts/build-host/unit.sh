#!/bin/bash
# in-container unit tests: unit.sh <repo> <ref> [pytest args...]
set -u
REPO=$1; REF=$2; shift 2
CAC=${CAC:-/root/cac-main}
rm -rf /tmp/src && git clone -q /w/src/$REPO /tmp/src && cd /tmp/src
git checkout -q "$REF" || { echo "UNIT_ABORT: cannot check out $REF"; exit 9; }
echo "## $REPO $REF $(git log -1 --format='%h %s'); qubesadmin from core-admin-client $(git -C $CAC log -1 --format=%h)"
export PYTHONPATH=$CAC:/root/qrexec:/tmp/src
if [ "$REPO" = qubes-manager ]; then
  make ui res translations >/dev/null 2>&1 || make ui res >/dev/null 2>&1
  xvfb-run -a python3 -m pytest -q -p no:cacheprovider "$@" > /tmp/unit.out 2>&1; RC=$?
else
  xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider "$@" > /tmp/unit.out 2>&1; RC=$?
fi
grep -E "^(FAILED|ERROR)|passed|failed|error" /tmp/unit.out | tail -12
echo "UNIT_EXIT $RC"
