set -e
cd /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/wrap
CS=$(ocamlfind query cstruct)
v=r5
rm -rf $v && mkdir $v && cd $v
git -C /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/smr show r4:lib/ring.ml > ring.ml
for f in ring.mli barrier_stubs.c barrier.h; do git -C /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/tmp/smr show r4:lib/$f > $f; done
cp ../wraptest.ml .
ocamlfind ocamlopt -package cstruct -c ring.mli ring.ml
ocamlfind ocamlopt -c barrier_stubs.c
ocamlfind ocamlopt -package cstruct -linkpkg -o wraptest ring.cmx barrier_stubs.o wraptest.ml
echo BUILD_OK
