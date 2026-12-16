# Round 3 (shape) responses, author anthropic/claude-opus-5-5

Shape review on tree `f8f464637856116dbc4ab35755c1afb03253c182` (commit c2578e46 when reviewed).
Verdict: ship, 0 blocking points.

The final commit is `ecd32b7a1bebf3320cbd200fbd99d7a2027386d6`, still tree `f8f46463`: only the commit
message changed after the review (an actor named for "is answered", one long sentence split, body
rewrapped; `style-check --kind commit-msg`: 0 failures, 0 warnings). No code changed, so this
shape round covers the tree that ships. The test RPMs were built from c2578e46, the same tree.

`git diff --shortstat origin/main`: 3 files changed, 26 insertions (old head: 4 files, 80
insertions, 11 deletions).

## Non-blocking

- Keep all production hunks: kept.
- Keep both comparisons: kept.
- Keep the `discard_data_and_send_error()` call (style-check WARN same-stmt): kept; it is the
  helper the repository guide asks for (#72).
- `admit_check.c` skipped the growth-past-the-cap assertion, and round 2's RESPONSES overclaimed:
  **accepted and fixed.** The growth case now runs unconditionally at exactly the cap
  (`/exact` grown by one byte: `QDB_RESP_ERROR`, old length kept, next request on the same stream
  served). Rerun: rev1 fails at the equal-size replacement near the cap and at exactly the cap
  (lines 72, 88, 92); the final tree passes all checks. Round 2's RESPONSES were corrected in
  place to match (`work/scratch/admit_check.out`).
- A local client in the qube gets success before its daemon gets dom0's error: kept as the
  documented limit in FACTS.md and the proof.
