#!/usr/bin/env bash
# Usage: run.sh <mirage-qubes tree>
# Builds the unmodified lib/ modules for the QubesDB agent, the qrexec agent and
# the GUI message encoders against an in-memory vchan, and exits non-zero if a
# check fails.
set -euo pipefail
TREE="$(cd "$1" && pwd)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT

cp "$HERE"/dune-project "$HERE"/dune "$HERE"/*.ml "$BUILD"/
for m in s formats msg_chan dB rExec; do
  cp "$TREE/lib/$m.ml" "$BUILD/$m.ml"
done
cd "$BUILD"
dune build --root . ./check.exe 2>&1 | grep -v "Entering directory\|Leaving directory" || true
test -x _build/default/check.exe || { echo "FAIL: harness did not build"; exit 2; }
./_build/default/check.exe
