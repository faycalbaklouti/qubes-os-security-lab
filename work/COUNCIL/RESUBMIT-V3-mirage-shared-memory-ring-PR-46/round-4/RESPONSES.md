# Round 4 (shape, tree 3329fc1e2954d40ac96a0a704bcac8cbd65c24e5) responses, author Claude Opus 5.5

Verdict was shrink. Both blocking points are removals and were applied as removals only, nothing added.

shortstat against main (8278e6ea): before 3 files changed, 64 insertions(+), 15 deletions(-) (tree 3329fc1e, head 1b71ab7b); after 3 files changed, 64 insertions(+), 15 deletions(-) (tree 4bff1561946893a26355b72c462ebe8cc461e6b9, head d3dfeaf00ffaa65daa27a633a674c002a3a4c79c). Diff between the two trees: lib/ring.ml, 1 line.

## BLOCKING

1. `lib/ring.ml:134`, redundant `Sys.int_size` branch: accepted, removed. The line is now `let idx_mask = Int64.to_int 0xffff_ffffL`. The OCaml manual says `Int64.to_int` takes the value modulo 2^31 on 32-bit platforms, so all 31 bits are set and the value is -1 there, as the removed branch gave; on 64-bit it is 0xffffffff, unchanged. The comment above it ("Where int has 31 bits ... the distance is left signed") still describes that and stays. Not compiled on a 32-bit switch (none available in this lane), as before.
2. Commit `cff6e18`, sentence "Then a ring also keeps working after 2^32 requests, when the shared indices wrap and ours keep counting.": accepted, deleted from the fix commit's message (now d45e674). The rest of the message is unchanged. The body must not make that claim either; FACTS.md is to be corrected before the body is written (see HOLD.md). The notification comparisons on main are already a tracker note (round 3), not part of this PR.

## NON-BLOCKING

1. Smallest fix: kept as is; the readiness checks and to_string use the same distance so they stay consistent with the bounded loops (reason recorded in round 3).
2. State ownership: kept, the distance stays in `idx_sub` and `pending`.
3. Existing helpers: no change needed; the patch already reuses the accessors and fixtures named.
4. Tests: kept. The point that they do not establish counter wraparound is accepted; no text will claim they do.
5. Public behaviour: kept, including the runner change.

## Re-run on the new tree

`dune runtest` exits 0 at each of 11f3774, d45e674 and d3dfeaf. Three arms on the new tests: head exit=0 (3/3), main lib exit=1 (2 errors), fix reverted exit=1 (2 errors). Log: /srv/lanes/RESUBMIT-V3-mirage-shared-memory-ring/PR-46/round4/three-arms.txt. style-check: commit messages 0 FAIL 0 WARN; shape 0 FAIL, WARN size (37 non-test lines) and old-tests (8 lines), same reasons as round 3.

The tree changed after this shape round, so tree 4bff1561 has no shape round of its own. Per the orchestrator's resume note (stop on a second shrink), the item is held in HOLD.md.
