<!-- source: https://github.com/mirage/shared-memory-ring/issues/32 -->
# Compile failures since version 2.0.0

Since shared-memory-ring 2.0.0 my project doesn't compile anymore.

The solver tries to downgrade cstruct to version 2.3.1, although 2.4.1 exists as well and also satisfies nocryptos "cstruct < 3.0.0". Compiling against cstruct 2.3.1 fails:

```
$ opam install shared-memory-ring
The following actions will be performed:
∗  install shared-memory-ring 2.0.0

=-=- Gathering sources =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
[shared-memory-ring] Archive in cache

=-=- Processing actions -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
[ERROR] The compilation of shared-memory-ring failed at "jbuilder build -p shared-memory-ring -j 4".

#=== ERROR while installing shared-memory-ring.2.0.0 ==========================#
# opam-version 1.2.2
...
```

If I pin cstruct to 2.4.1, shared-memory-ring 2.0.0 compiles, but there is a follow up error while compiling mirage-xen:

```
=-=- Processing actions -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
∗  installed shared-memory-ring.2.0.0
[ERROR] The compilation of mirage-xen failed at "make xen-build".
Processing  2/15: [mirage-xen: make xen-uninstall]
#=== ERROR while installing mirage-xen.3.0.0 ==================================#
# opam-version 1.2.2
# os           linux
# command      make xen-build
# path         /home/sanders/.opam/4.04.1/build/mirage-xen.3.0.0
# compiler     4.04.1
# exit-code    2
# env-file     /home/sanders/.opam/4.04.1/build/mirage-xen.3.0.0/mirage-xen-13742-a4abd5.env
...
```

Pinning shared-memory-ring to 1.3.0 solves the issues.
