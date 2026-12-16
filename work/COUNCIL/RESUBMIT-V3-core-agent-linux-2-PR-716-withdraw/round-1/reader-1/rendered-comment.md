I'm closing this pull request without merging it. This branch uses `2>&1` because `qubes-fs-tree-check --machine` prints only the size on success, but that also mixes any text on stderr, such as a dynamic loader warning, into the size the progress bar divides by. I tested the capture line and progress expression in a Fedora 44 container: with a loader warning on stderr and a 4-byte file, main captured `4`, but this branch captured the warning then `4`, causing an arithmetic syntax error. A fix must separate the message from the size without running the check twice or requiring a writable temporary directory for every copy; that needs more design than fits this pull request. QubesOS/qubes-issues#10621 stays open.

```
# main, loader warning on stderr
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: 4
# this branch (ea469216), same run
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

Script and full output: PROOF_URL

Written with AI assistance (the scratch check and this comment by Claude Opus 5.5, nothing checked by hand).
