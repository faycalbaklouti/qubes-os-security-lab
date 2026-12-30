#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Builds the real formats.ml, msg_chan.ml and rExec.ml of mirage-qubes with a
## scripted stand-in for vchan-xen, then runs the checks in test.ml.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$1"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/mqXXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
for f in formats.ml s.ml msg_chan.ml msg_chan.mli rExec.ml rExec.mli; do
    cp "$REPO/lib/$f" "$WORK/"
done
cp "$HERE"/{vchan.ml,vchan_xen.ml,test.ml,dune,dune-project} "$WORK/"
cd "$WORK"
dune build --root . ./test.exe 2>&1 | grep -v '^Entering directory\|^Leaving directory' || true
[ -x _build/default/test.exe ] || { echo "build failed"; exit 2; }
_build/default/test.exe
