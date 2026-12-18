#!/bin/bash
# Unit evidence in the CI container: the VMCollection tests at every commit of the branch, and three arms of the
# test that needs the fix (main's code, the fix, the fix reverted). usage: three-arms.sh
set -u
S=/srv/lanes/PERF-QUBESD-STARTUP-20261217
REPO=$S/src/qubes-core-admin
LOG=$S/out/logs
WT=$S/src/wt-arms
MAIN=fb2b66d8a11b8d11ded97decce978ce9b18c6f28
HEAD_C=$(git -C "$REPO" rev-parse perf-qubesd-startup)
FIX=$(git -C "$REPO" log --format=%H --grep='^Look up qubes by name' "$MAIN..$HEAD_C")
run() {
    podman run --rm --network=none -v "$WT":/src:z -w /src localhost/qubes-ci-ca bash -c \
        'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1
         export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec
         python3 -m pytest -q -p no:cacheprovider -rfE '"$*"' 2>&1' | sed 's/\x1b\[[0-9;]*m//g'
}
[ -d "$WT" ] || git -C "$REPO" worktree add -q --detach "$WT" "$HEAD_C"
COLL=qubes/tests/app.py::TC_30_VMCollection
NEW=qubes/tests/app.py::TC_30_VMCollection::test_010_getitem_contains_without_sorting
{
echo "main $MAIN, head $HEAD_C, fix $FIX, $(date -u +%FT%TZ) on $(hostname)"
for c in $MAIN $(git -C "$REPO" rev-list --reverse "$MAIN..$HEAD_C"); do
    git -C "$WT" checkout -q -f --detach "$c"
    echo "== commit $(git -C "$WT" log -1 --format='%h %s'): $(run $COLL | tail -1)"
done
for arm in main fix reverted; do
    git -C "$WT" checkout -q -f --detach "$HEAD_C"
    case $arm in
        main) git -C "$WT" checkout -q "$MAIN" -- qubes/app.py ;;
        reverted) git -C "$WT" revert --no-commit "$FIX" ;;
    esac
    echo "== arm $arm: qubes/app.py $(git -C "$WT" rev-parse :qubes/app.py | cut -c1-12), tests from head"
    run $NEW | grep -E "passed|failed|^E +AssertionError|^FAILED" | head -4
    git -C "$WT" revert --quit 2> /dev/null
done
git -C "$WT" checkout -q -f --detach "$HEAD_C"
} > "$LOG/three-arms.log" 2>&1
cat "$LOG/three-arms.log"
