I'm closing this pull request without merging it. This branch captures the output of qubes-fs-tree-check with `2>&1` because with `--machine` the checker prints only the size on success, but stderr can also carry text from elsewhere, such as a dynamic loader warning, and that text then ends up in the size the progress bar divides by. I checked the capture line and the progress expression in a Fedora 44 container, with a loader warning on stderr: for a 4-byte file, main captured `4`, while this branch captured the warning followed by `4` and the expression failed with an arithmetic syntax error. A correct fix has to keep the message apart from the size without running the check twice and without making every copy depend on a writable temporary directory, and that needs more design than fits in this pull request. QubesOS/qubes-issues#10621 stays open.

```
# main, loader warning on stderr
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: 4
# this branch (ea469216), same run
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

Script and full output: PROOF_URL
