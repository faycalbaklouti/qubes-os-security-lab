#!/bin/bash
# Build the file sets that 04-install.sh puts into dom0, from a qubes-core-admin clone that has the
# pull request's head (git fetch origin pull/1013/head).
set -eu
REPO=$(cd "${1:?usage: make-payload.sh <qubes-core-admin clone> <output dir>}" && pwd)
mkdir -p "${2:?usage: make-payload.sh <qubes-core-admin clone> <output dir>}/payload"
OUT=$(cd "$2" && pwd)
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BASE=16d5a7333423497c0dcfd4ced50a69e958b0743b
HEAD=b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828

checkout() {
  local commit=$1 d
  shift
  git -C "$REPO" worktree remove --force "$OUT/tree" 2>/dev/null || true
  git -C "$REPO" worktree add -q --detach "$OUT/tree" "$commit"
  for d in "$@"; do git -C "$OUT/tree" apply "$ROOT/$d"; done
}

take() {
  local set=$1 f
  shift
  for f in "$@"; do
    mkdir -p "$OUT/payload/$set/$(dirname "$f")"
    cp "$OUT/tree/$f" "$OUT/payload/$set/$f"
  done
}

checkout "$BASE"
(cd "$OUT/tree" && sha256sum qubes/vm/dispvm.py qubes/ext/admin.py qubes/ext/gui.py) > "$OUT/payload/base.sha256"
checkout "$HEAD"
take pr qubes/vm/dispvm.py qubes/ext/sriov.py
checkout "$HEAD" fix-9963.diff
take pr-fix9963 qubes/vm/dispvm.py qubes/ext/sriov.py qubes/ext/admin.py qubes/ext/gui.py
checkout "$HEAD" dom0-only-check.diff
take pr-check qubes/vm/dispvm.py qubes/ext/sriov.py
git -C "$REPO" worktree remove --force "$OUT/tree"
(cd "$OUT/payload" && find . -type f | sort | xargs sha256sum)
