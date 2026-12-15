#!/bin/bash
set -u
WK=/srv/lanes/EXP-U36-01-FABLE/work
REPO=$WK/qubes-core-admin
OUT=$WK/ci-logs/unit
BASE=fb2b66d8a11b8d11ded97decce978ce9b18c6f28
FIX=fix/active-template-pre-set
IMAGE=localhost/u36f-f41
mkdir -p "$OUT"
for t in main main-new-test fix fix-reverted; do
  git -C "$REPO" worktree remove --force "$WK/$t" 2>/dev/null
  git -C "$REPO" worktree add -q --detach "$WK/$t" "$BASE"
done
git -C "$WK/main-new-test" checkout -q "$FIX" -- qubes/tests/vm/appvm.py
git -C "$WK/fix" checkout -q --detach "$FIX"
git -C "$WK/fix-reverted" checkout -q --detach "$FIX"
git -C "$WK/fix-reverted" checkout -q "$BASE" -- qubes/vm/appvm.py qubes/vm/dispvm.py
{
  echo "main: $BASE, tree $(git -C "$WK/main" write-tree)"
  echo "main-new-test: main with qubes/tests/vm/appvm.py of the fix, tree $(git -C "$WK/main-new-test" write-tree)"
  echo "fix: $(git -C "$REPO" rev-parse "$FIX"), tree $(git -C "$WK/fix" write-tree)"
  echo "fix-reverted: the fix with qubes/vm/appvm.py and qubes/vm/dispvm.py of main, tree $(git -C "$WK/fix-reverted" write-tree)"
} | tee "$OUT/trees.txt"
for t in main main-new-test fix fix-reverted; do
  podman run --rm --network=none -v "$WK":/work -e QUBES_TEST_SKIP_DEP=1 -e HOME=/tmp "$IMAGE" bash -c \
    "cd /work/$t && PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider 2>&1" > "$OUT/$t.txt" 2>&1
  echo "$t rc=$? | $(grep -E '^(FAILED|ERROR) ' "$OUT/$t.txt" | tr '\n' ' ')| $(tail -1 "$OUT/$t.txt")"
done
for t in main main-new-test fix fix-reverted; do
  git -C "$REPO" worktree remove --force "$WK/$t"
done
git -C "$REPO" worktree prune
