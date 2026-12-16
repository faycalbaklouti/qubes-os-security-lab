#!/bin/sh
set -u
eval $(opam env)
echo "== deps $(date -u +%FT%TZ)"
cd /work/c0 && opam install -y --deps-only ./mirage-qubes.opam ./mirage-qubes-ipv4.opam > /work/deps.log 2>&1; echo "deps rc=$?"; tail -5 /work/deps.log
ocamlfind ocamlopt -version
for d in c0 c1 c2 c3 c4; do
  cd /work/$d
  dune build @install 2>&1 | tail -20; b=$?
  echo "$d: dune build @install rc=$(dune build @install >/dev/null 2>&1; echo $?)"
  echo "$d: dune runtest rc=$(dune runtest 2>&1 | tail -5; dune runtest >/dev/null 2>&1; echo $?)"
  ls _build/default/lib/*.cmxa 2>/dev/null
done
echo "== done $(date -u +%FT%TZ)"
