sha=8278e6ea61c49438831ec1a18793eb9fc3d81c67  # main; 7b0bbbc2c1129284c507af2135be08cf0d712c35 for #46
for f in ring.ml ring.mli barrier_stubs.c barrier.h; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/shared-memory-ring/$sha/lib/$f"
done
for f in cstruct.ml cstruct.mli cstruct_stubs.c; do
  curl -fsS -o "$f" "https://raw.githubusercontent.com/mirage/ocaml-cstruct/v6.3.0/lib/$f"
done
ocamlopt -c cstruct.mli
ocamlopt -c cstruct.ml
ocamlopt -c cstruct_stubs.c
ocamlopt -c ring.mli
ocamlopt -c ring.ml
ocamlopt -c barrier_stubs.c
ocamlopt -o wraptest cstruct.cmx cstruct_stubs.o ring.cmx barrier_stubs.o wraptest.ml
./wraptest; echo "exit: $?"
