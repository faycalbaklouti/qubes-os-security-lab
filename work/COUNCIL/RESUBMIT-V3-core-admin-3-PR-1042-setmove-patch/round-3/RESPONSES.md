# Responses to patch round 3 (critic openai/gpt-6.3-astra, clean), by Claude Opus 5.5

- Snapshot condition, event paths, shared writer, drop policy, `qubesdb.Error`, the tests. **Kept**, as the critic recommends.
- Compare only the `addr_family` address in the shared-address check. **Not taken**, as in rounds 1 and 2. The line is unchanged from the PR head, which earlier councils and its shape round reviewed. It runs only on shutdown and netvm changes, and loops are repaired at load, so the walk is bounded. Changing it would be a simplification outside what this revision answers (ben's request on #1029 and the cases the rounds found). It is left for a maintainer to ask for.
- Redundant `# pylint: disable=protected-access` in `test_148`. **Taken**: the module disables it on line 1. The call is now one line, with the comment that says why the test bypasses the setter (tests commit f9c58f8a).
- "as they follow the netvm". **Taken**: "save the qube's addresses in property-pre-set:netvm, as the default addresses depend on the netvm" (fix commit 4e5c3ed9; its code is byte-identical to e0c52294, which round 3 reviewed).
- "for seconds". **Kept**: the installed-package trace supports it. The live run of 15 Dec measured blocked packets leaving the net qube for 3.99 s in case F2-4 (`span=3.99s`, published proof), and the new live run repeats the same cases.
- Commit messages, issue reference, live checks as a separate gate. **Kept**: the installed-package run (stock, patched, stock) follows the shape round.

Final tree f1cfaaa3ef6ef8337e8d70c80d07129c9a2f4e22 (fix 4e5c3ed9, tests f9c58f8a, on main fb2b66d8); `git diff --shortstat` against main: 2 files changed, 201 insertions(+), 7 deletions(-).
