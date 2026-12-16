I'm closing this pull request without merging it. This branch uses `2>&1` because `qubes-fs-tree-check --machine` prints only the size on success. But that also mixes any text on stderr, such as a dynamic loader warning, into the size the progress bar divides by. I tested the capture line and progress expression in a Fedora 44 container, with a loader warning on stderr and a 4-byte file. Main captured `4`, but this branch captured the warning and then `4`, which caused an arithmetic syntax error. A fix must separate the message from the size without running the check twice or requiring a writable temporary directory for every copy. That needs more design than fits this pull request. QubesOS/qubes-issues#10621 stays open.

```
# main, loader warning on stderr
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: 4
# this branch (ea469216), same run
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

Script and full output: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2f4c05e448120ee5d1c819772ad9be04be251792/proofs/QubesOS__qubes-core-agent-linux__716-withdraw/README.md

Written with AI assistance (the scratch check and this comment by Claude Opus 5.5, cuts by GPT 6.3 Astra, nothing checked by hand).
