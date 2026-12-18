#!/bin/bash
# Unit suite of qubes-core-admin (integration tests excluded) in the CI container, for one commit.
# usage: unit-suite.sh <name> <commit>   (worktree src/wt-<name>, log logs/suite-<name>.*)
set -u
S=/srv/lanes/PERF-QUBESD-STARTUP-20261217
REPO=$S/src/qubes-core-admin
NAME=$1
COMMIT=$2
WT=$S/src/wt-$NAME
LOG=$S/out/logs
mkdir -p "$LOG"
[ -d "$WT" ] || git -C "$REPO" worktree add -q --detach "$WT" "$COMMIT"
git -C "$WT" checkout -q -f --detach "$COMMIT"
echo "suite $NAME at $(git -C "$WT" log -1 --format='%H %s') on $(hostname) $(date -u +%FT%TZ)" > "$LOG/suite-$NAME.info"
nice -n 10 podman run --rm --network=none -v "$WT":/src:z -w /src localhost/qubes-ci-ca bash -c \
    'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1
     export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec
     timeout 5400 python3 -m pytest -q -p no:cacheprovider -rfE qubes/tests --ignore=qubes/tests/integ 2>&1' \
    | sed 's/\x1b\[[0-9;]*m//g' > "$LOG/suite-$NAME.raw"
grep -E '^(FAILED|ERROR) ' "$LOG/suite-$NAME.raw" | sed 's/ - .*//' | sort > "$LOG/suite-$NAME.fails"
echo "SUITE_DONE $NAME $(tail -1 "$LOG/suite-$NAME.raw")"
