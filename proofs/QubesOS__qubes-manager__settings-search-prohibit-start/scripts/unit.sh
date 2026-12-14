#!/bin/bash
# in-container unit tests: unit.sh <repo> <ref> <cac-dir> [pytest args...]   (lane EXP-U14-ver)
set -u
REPO=$1; REF=$2; CAC=$3; shift 3
rm -rf /tmp/src && git clone -q /w/src/$REPO /tmp/src && cd /tmp/src
WANT=$(git -C /w/src/$REPO rev-parse --verify -q "$REF^{commit}") || { echo "UNIT_ABORT: no such ref in the source repository: $REF"; exit 9; }
git checkout -q "$WANT" || { echo "UNIT_ABORT: cannot check out $REF"; exit 9; }
echo "## $REPO $REF $(git log -1 --format='%H %s'); using $CAC ($(git -C $CAC log -1 --format=%h))"
export PYTHONPATH=$CAC:/root/qrexec:/tmp/src
if [ "$REPO" = qubes-manager ]; then
  make ui res translations >/dev/null 2>&1 || make ui res >/dev/null 2>&1
  xvfb-run -a python3 -m pytest -q -p no:cacheprovider "$@" > /tmp/unit.out 2>&1; RC=$?
else
  xvfb-run -a dbus-run-session -- python3 -m pytest -q -p no:cacheprovider "$@" > /tmp/unit.out 2>&1; RC=$?
fi
tail -25 /tmp/unit.out
echo "UNIT_EXIT $RC"
