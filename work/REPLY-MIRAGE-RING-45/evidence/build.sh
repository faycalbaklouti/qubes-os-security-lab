#!/bin/bash
# usage: build.sh <label> <shared-memory-ring commit> [target]
# Fetches lib/ of mirage/shared-memory-ring at <commit> and cstruct v6.3.0,
# builds wraptest.ml against them with the system ocamlopt and runs it.
set -euo pipefail
label=$1
sha=$2
target=${3:-}
top=$(cd "$(dirname "$0")" && pwd)
d=$top/$label
rm -rf "$d"
mkdir -p "$d"
cd "$d"
for f in ring.ml ring.mli barrier_stubs.c barrier.h; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/shared-memory-ring/$sha/lib/$f"
done
for f in cstruct.ml cstruct.mli cstruct_stubs.c; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/ocaml-cstruct/v6.3.0/lib/$f"
done
cp "$top/wraptest.ml" .
{
  echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
  echo "date_utc: $(date -u +%FT%TZ)"
  echo "shared-memory-ring: $sha (lib/ring.ml, lib/barrier_stubs.c)"
  echo "cstruct: v6.3.0 (lib/cstruct.ml, lib/cstruct_stubs.c)"
  echo "ocamlopt: $(ocamlopt -version) ($(ocamlopt -config | grep '^architecture:')) gcc: $(gcc -dumpfullversion)"
  sha256sum ring.ml barrier_stubs.c wraptest.ml
  ocamlopt -c cstruct.mli
  ocamlopt -c cstruct.ml
  ocamlopt -c cstruct_stubs.c
  ocamlopt -c ring.mli
  ocamlopt -c ring.ml
  ocamlopt -c barrier_stubs.c
  ocamlopt -o wraptest cstruct.cmx cstruct_stubs.o ring.cmx barrier_stubs.o wraptest.ml
  echo "\$ ./wraptest $target"
  set +e
  timeout 1800 ./wraptest $target
  echo "exit: $?"
} 2>&1 | tee "$top/$label${target:+-$target}.log"
