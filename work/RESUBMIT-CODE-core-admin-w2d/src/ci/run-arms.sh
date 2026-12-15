#!/bin/bash
# usage: run-arms.sh <PR number> <pytest -k expression> <arm>...
# An arm is "<label>=<files taken from the base, comma separated>"; an empty
# list is the commit as it is. Each arm runs the selected tests of
# qubes/tests/api_admin.py in a scratch worktree.
set -eu
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2d
n=$1; expr=$2; shift 2
BASE=$(git -C $L/repo rev-parse origin/main)
c=$(git -C $L/wt/$n rev-parse HEAD)
w=$L/wt/arms-$n
git -C $L/repo worktree remove --force $w 2>/dev/null || true
git -C $L/repo worktree add -q --detach $w $c
echo "### $(date -u +%FT%TZ) commit $c tree $(git -C $L/repo rev-parse "$c^{tree}"), base $BASE"
for arm in "$@"; do
    label=${arm%%=*}
    files=${arm#*=}
    git -C $w checkout -q $c -- .
    for f in ${files//,/ }; do
        git -C $w checkout -q $BASE -- "$f"
    done
    echo "=== arm: $label ==="
    echo "### files that differ from the commit: $(git -C $w diff --name-only $c | tr '\n' ' ')"
    nice -n 10 podman run --rm -v $w:/src -v $L/ci:/ci:ro -w /src localhost/w2d-f41 \
        bash /ci/pytest-inner.sh qubes/tests/api_admin.py "$expr" || true
done
git -C $L/repo worktree remove --force $w
