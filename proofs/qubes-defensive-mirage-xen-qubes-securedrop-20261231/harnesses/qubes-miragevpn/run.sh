#!/usr/bin/env bash
# Usage: run.sh <qubes-miragevpn tree>
# Builds the unmodified dao.ml, vif.ml and clients.ml against stand-ins for the
# Mirage network stack and exits non-zero if a check fails. The stand-in for
# Static_ipv4 binds the ARP responder to the address of the stack, the way tcpip does.
set -euo pipefail
TREE="$(cd "$1" && pwd)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT

cp "$HERE"/dune-project "$HERE"/dune "$HERE"/*.ml "$BUILD"/
for m in dao vif clients; do
  cp "$TREE/$m.ml" "$BUILD/$m.ml"
done
cd "$BUILD"
dune build --root . ./check.exe 2>&1 | grep -v "Entering directory\|Leaving directory" || true
test -x _build/default/check.exe || { echo "FAIL: harness did not build"; exit 2; }
./_build/default/check.exe
