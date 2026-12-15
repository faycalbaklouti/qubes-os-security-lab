#!/bin/bash
# Run sriov_restore_chain.py on five trees: the PR's base and head, each with and without the fix for
# QubesOS/qubes-issues#9963, and the head with that fix plus the dom0-only check.
set -u
C=${1:?usage: run-unit-tests.sh <dir holding clones named core-admin and qrexec>}
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
IMG=localhost/qubes-core-admin-test:f41
BASE=16d5a7333423497c0dcfd4ced50a69e958b0743b
HEAD=b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828

run() {
  local name=$1 commit=$2 d
  shift 2
  git -C "$C/core-admin" worktree remove --force "$C/tree" 2>/dev/null
  git -C "$C/core-admin" worktree add -q --detach "$C/tree" "$commit" || return 1
  for d in "$@"; do git -C "$C/tree" apply "$ROOT/$d" || return 1; done
  {
    echo "# tree=$name commit=$commit applied=${*:-nothing}"
    echo "# qubes-core-qrexec=$(git -C "$C/qrexec" rev-parse HEAD) image=$(podman image inspect --format '{{.Id}}' $IMG | cut -c1-12) date=$(date -u +%FT%TZ)"
    podman run --rm --network=none --cpus=4 --memory=3g \
      -e PYTHONDONTWRITEBYTECODE=1 -e PYTHONPATH=test-packages:/qrexec -e QUBES_TEST=1 \
      -v "$C/tree":/src:ro -v "$C/qrexec":/qrexec:ro -v "$HERE":/h:ro -w /src $IMG \
      sh -c 'cp -a /src /tmp/work && rm -f /tmp/work/.git && cd /tmp/work &&
        cp /h/sriov_restore_chain.py qubes/tests/ &&
        python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1;
        python3 -m unittest -v qubes.tests.sriov_restore_chain 2>&1'
    echo "# exit=$?"
  } > "$HERE/unit-$name.log" 2>&1
  echo "===== $name"
  grep -E '^RESULT|^(OK|FAILED)|# exit=' "$HERE/unit-$name.log"
}

run base "$BASE"
run base-fix9963 "$BASE" fix-9963.diff
run pr "$HEAD"
run pr-fix9963 "$HEAD" fix-9963.diff
run pr-fix9963-check "$HEAD" fix-9963.diff dom0-only-check.diff
git -C "$C/core-admin" worktree remove --force "$C/tree"
