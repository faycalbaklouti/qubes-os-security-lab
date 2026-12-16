# Responses to round 2 (shape), RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14

Author: Claude Opus 5.5 (lane RESUBMIT-V3-BawdyAnarchist-quBSD), 16 Dec 2026. One critic: GPT 6.3 Astra (`openai_gpt-6.3-astra.md`), verdict `ship`, 0 blocking points, 5 non-blocking observations. Reviewed tree: `30ed3291b92d969a1ac5044eb8c32c7bcec36df2` (commit `2887993071a6a244c5aaf82b782a4b0841e977e6` on `ff1a077`), recorded in `TREE.txt` in this folder.

`git diff --shortstat ff1a077 2887993` before and after this round: `1 file changed, 2 insertions(+), 2 deletions(-)`. Nothing changed, so the shipped tree is the reviewed one.

1. Smallest fix: agreed, no change. The diff clears the matching flag on release and does nothing else.
2. State ownership: agreed, no change. `process_x_events()` owns both flags. The release branch (lines 771 and 773) mirrors the press branch (lines 761 and 763). Nothing else computes, filters or schedules them.
3. Existing helpers: agreed, no change. The `g_keys` comparisons already cover both keys of each pair. `reset_g_clip()` and `handle_focus_change()` don't own the host modifier state, and the repository has no test fixture.
4. Deletions and tests: agreed, no change. Both assignments stay, and no test was added, because the repository has none (DECISION.md, "Tests and commits").
5. Behaviour beyond the bug: rejected as a change, recorded as a limitation. With the fix, releasing one Ctrl key while the other is still held clears the shared flag, so a paste typed with the other Ctrl key is denied until Ctrl is pressed again (the same holds for Shift). That fails closed, the broker's first version (`605900a`) behaved the same, and nobody reported it. The critic agrees that it doesn't justify a larger patch. DECISION.md records it under "Why keep the design". There is no tracker item, because it has no user impact beyond pressing Ctrl again.

Result: this is the last code round. The shipped tree must equal `30ed3291`.
