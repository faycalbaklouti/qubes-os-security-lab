#!/usr/bin/env bash
# Usage: run.sh <mirage-net-xen tree>
# Builds the unmodified lib/ modules that decode RX responses and read the
# frontend MTU, against small stand-ins for Xen, and exits non-zero if a check fails.
set -euo pipefail
TREE="$(cd "$1" && pwd)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT

cp "$HERE"/dune-project "$HERE"/dune "$HERE"/*.ml "$BUILD"/
for m in s features flags extra rX xenstore; do
  cp "$TREE/lib/$m.ml" "$BUILD/$m.ml"
done
cd "$BUILD"
dune build --root . ./check.exe 2>&1 | grep -v "Entering directory\|Leaving directory" || true
test -x _build/default/check.exe || { echo "FAIL: harness did not build"; exit 2; }
./_build/default/check.exe
