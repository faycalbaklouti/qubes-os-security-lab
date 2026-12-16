set -e
cd /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/wrap
CS=$(ocamlfind query cstruct)
for v in main new; do
  rm -rf $v && mkdir $v && cd $v
  if [ $v = main ]; then git -C /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/smr show origin/main:lib/ring.ml > ring.ml; else git -C /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/smr show fix/ring-rpc-prod-cons-bounds:lib/ring.ml > ring.ml; fi
  for f in ring.mli barrier_stubs.c barrier.h; do git -C /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/smr show origin/main:lib/$f > $f; done
  cp ../wraptest.ml .
  ocamlfind ocamlopt -package cstruct -c ring.mli ring.ml
  ocamlfind ocamlopt -c barrier_stubs.c
  ocamlfind ocamlopt -package cstruct -linkpkg -o wraptest ring.cmx barrier_stubs.o wraptest.ml
  cd ..
done
echo BUILD_OK
