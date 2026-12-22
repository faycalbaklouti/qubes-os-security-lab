# Plan council responses

1. Added the comment disclosure and the corresponding per-step proof table.
2. Named the four server PRs and qualified client #541. Specified that the
   778 ms restart median comes from `qubesd` on #1047 alone and that the
   client comparison uses one-shot `qvm-ls`.
3. Added the nested test tier, both KSM settings, idle and scaling values,
   and exact profile boundaries. Put full spreads and tested RPM and commit
   provenance on the proof page. The comment uses one short median table.
   The judge fills the commit permalink from the staged proof.
4. Put two clearly labeled sets of rows in one two-build table. Keep the
   four-build table and ranges on the proof page. Use short paragraphs with
   no headings or bold-led lists in the comment.

Both source anchors are top-level PR comments. The first sentences answer
the PVH scaling and concurrency questions; the stack paragraph answers the
third. The issue-closing question is direct and preserves both untested
paths. A later decision to drop `Fixes` affects the commit and the PR body,
not this reply. Split the chained clauses, name the full Admin API method,
and refer to 30 running qubes including dom0. State the CPU-load explanation
and older detach phase as inferences, and use present tense for code
behavior and past tense for the runs.

Option 1 stands. No code or branch change.
