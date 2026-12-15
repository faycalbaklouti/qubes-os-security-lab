#!/bin/bash
# run-ci.sh <ref> <tag> [pytest-args...]
# Exports <ref> of the qubes-manager checkout and runs the commands of .gitlab-ci.yml
# checks:pylint and checks:tests in the CI image (Fedora 44, core-admin-client main).
set -u
CO=/srv/lanes/RESUBMIT-CODE-manager/scratch/qubes-manager
OUT=/srv/lanes/RESUBMIT-CODE-manager/scratch/ci
ref=$1 tag=$2; shift 2
mkdir -p $OUT
tree=$OUT/tree-$tag
rm -rf $tree && mkdir -p $tree
git -C $CO archive "$ref" | tar -x -C $tree
{
echo "== $(date -u +%FT%TZ) ref $ref = $(git -C $CO rev-parse "$ref") tree $(git -C $CO rev-parse "$ref^{tree}")"
podman run --rm --cpus=4 -v $tree:/src:ro localhost/rcm484-qmgr-ci:f44 bash -c '
cp -a /src ~/manager && cd ~/manager
echo "--- checks:pylint: PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager"
PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager; echo "pylint exit=$?"
echo "--- checks:tests: make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh '"$*"'"
make ui >/dev/null && make res >/dev/null && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh '"$*"'; echo "tests exit=$?"
coverage report 2>/dev/null | tail -25
'
} > $OUT/ci-$tag.log 2>&1
echo "log: $OUT/ci-$tag.log"
grep -E "^(pylint|tests) exit=|passed|failed|error" $OUT/ci-$tag.log | tail -8
rm -rf $tree
