<!-- source: https://github.com/mirage/shared-memory-ring/issues/6 -->
# ARM v5tel build failure

```

# /home/avsm/ocamlot/worker/ocaml/4.01/bin/ocamlopt.opt unix.cmxa -I /home/avsm/ocamlot/worker/ocaml/4.01/lib/ocaml/ocamlbuild /home/avsm/ocamlot/worker/ocaml/4.01/lib/ocaml/ocamlbuild/ocamlbuildlib.cmxa myocamlbuild.ml /home/avsm/ocamlot/worker/ocaml/4.01/lib/ocaml/ocamlbuild/ocamlbuild.cmx -o myocamlbuild
# ocamlfind ocamlc -c lib/barrier_stubs.c
# + ocamlfind ocamlc -c lib/barrier_stubs.c
# /tmp/ccGLOaSM.s: Assembler messages:
# /tmp/ccGLOaSM.s:25: Error: selected processor does not support ARM mode `dmb'
```

This is on a Pandaboard (ARMv7)
