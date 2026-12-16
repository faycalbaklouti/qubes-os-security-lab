# FACTS: closing comment on QubesOS/qubes-core-agent-linux#716

One top-level comment, posted right before the pull request is closed without merging. Write it from this list only. Three to five sentences of plain prose, then at most one short code block with the decisive lines given below, then the proof link. No headings, no bullet lists, no bold. No offer or condition ("let me know", "happy to"), no apology formula, no history of how the PR was reworked, no list of design options. Do not write a disclosure line; it is added after you.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: I'm closing this pull request without merging it. | first sentence |
| 2 | Reason: this branch captures the output of qubes-fs-tree-check with `2>&1`, so anything written to its stderr while the check succeeds ends up in the size that the progress bar divides by. The description says that with `--machine` the checker prints only the size on success, so one capture covers both cases; that misses text from elsewhere on stderr, such as a dynamic loader warning. | one or two sentences |
| 3 | What was shown (16 December, a scratch check of the capture line and the progress expression in a Fedora 44 container, not the whole script in a file manager): with a loader warning on stderr, this branch captured the warning text followed by `4` for a 4-byte file, and the progress expression failed with "arithmetic syntax error in expression"; main captured `4`. | one sentence |
| 4 | A correct fix has to keep the message apart from the size without running the check twice and without making every copy depend on a writable temporary directory; that needs more design than fits this pull request. | one sentence |
| 5 | QubesOS/qubes-issues#10621 stays open. | one sentence, reference written exactly as QubesOS/qubes-issues#10621 |
| 6 | Decisive lines (verbatim, from the 16 December scratch check; quote exactly, inside one code block, with these one-line labels as comments; do not add other lines): | code block |

Decisive lines for fact 6 (copy exactly):

```
# main, loader warning on stderr
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: 4
# this branch (ea469216), same run
LD_PRELOAD=/nonexistent-lib.so: exit 0, captured size: $'ERROR: ld.so: object \'/nonexistent-lib.so\' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.\n4'
  4: arithmetic syntax error in expression (error token is ": ld.so: object '/nonexistent-lib.so' from LD_PRELOAD cannot be preloaded (cannot open shared object file): ignored.
```

| 7 | The script and full output are on the proof page: write the link as PROOF_URL (exactly this token; the publisher replaces it), for example "Script and full output: PROOF_URL". | last line |

Leave out: the council or any review process, model names, lab and host names, commit hashes other than ea469216, the temporary-file and second-run versions by name, any user-facing symptom beyond the failed expression (it was not observed in a file manager).
