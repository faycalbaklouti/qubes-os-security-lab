#!/bin/bash
# Unit evidence in the CI container for one branch: the touched test modules at every commit, and three arms of the
# tests that need the fix (main's code, the fix, the fix reverted), in a scratch worktree.
# usage: three-arms.sh <name> <branch> <fix-commit> "<test modules>" "<tests that need the fix>"
set -u
S=/srv/lanes/PERF-QUBESD-START-MORE-20261218
REPO=$S/src/qubes-core-admin
NAME=$1; BR=$2; FIX=$3; MODS=$4; NEW=$5
WT=$S/src/arms-$NAME
MAIN=$(git -C "$REPO" rev-parse origin/main)
HEADC=$(git -C "$REPO" rev-parse "$BR")
[ -d "$WT" ] || git -C "$REPO" worktree add -q --detach "$WT" "$HEADC"
run() { bash $S/out/bench/ci.sh "$WT" "$@" | tail -1; }
echo "$NAME: main $MAIN, head $HEADC, fix $FIX, $(date -u +%FT%TZ) on $(hostname)"
for c in $(git -C "$REPO" rev-list --reverse "$MAIN..$HEADC"); do
    git -C "$WT" checkout -q -f --detach "$c"
    echo "== commit $(git -C "$WT" log -1 --format='%h %s'): $(run $MODS)"
done
FIXFILES=$(git -C "$REPO" diff --name-only "$FIX~1" "$FIX" | grep -v '^qubes/tests/' | tr '\n' ' ')
for arm in main fix reverted; do
    git -C "$WT" checkout -q -f --detach "$HEADC"
    case $arm in
        main) git -C "$WT" checkout -q "$MAIN" -- $FIXFILES ;;
        reverted) git -C "$WT" revert --no-commit "$FIX" ;;
    esac
    echo "== arm $arm (non-test files of the fix: $FIXFILES): $(run $NEW)"
    git -C "$WT" revert --quit 2> /dev/null
done
git -C "$WT" checkout -q -f --detach "$HEADC"
git -C "$REPO" worktree remove --force "$WT"
