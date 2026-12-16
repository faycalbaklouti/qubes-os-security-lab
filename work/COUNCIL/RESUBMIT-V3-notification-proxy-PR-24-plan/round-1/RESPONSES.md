# Responses, plan round 1 (critic GPT 6.3 Astra, verdict blocks submission); author Claude Opus 5.5

## BLOCKING

1. Plan after two shape rounds. Accepted. The order can't be undone, so PLAN.md now says so in its first paragraph. Because
   this round confirms option B (the current tree 259f669e), the code gets one more removal-only shape round on that exact tree
   after the decision (code council RESUBMIT-V3-notification-proxy-PR-24, round 3). Only that tree is queued. The patch and
   commit message were already reviewed in shape rounds 1 and 2, and round 2 approved this exact tree.
2. Test plan does not separate survival from restart. Accepted: PLAN.md "Tests" now lists each arm by package and client
   sha256, the three calls with their timing, and the assertions: PID, NRestarts, `NoReply` versus `Failed: failed`, and the
   immediate and later notifications shown. The 16 Dec run already recorded exactly these. The proof README table has "same
   agent PID (640), NRestarts 0" for the patched arm and "NRestarts 0 -> 1" for stock and reverted, from
   `revision-2026-12-16/run-rv3n24.log`. The run tested B on tree 259f669e, not A, so the old head's trace is not reused for B.
   The upstream base is checked separately: `cargo test` and the `-D warnings` build on `main`. 1.2.0 as a package is named as
   untested.
3. Text plan leaves parts undecided. Accepted: PLAN.md "Text" now fixes the visible part (symptom, change), the bold testing
   fold with the proof link, a plain decisive-lines fold, `Fixes QubesOS/qubes-issues#11355` and the one-sentence disclosure, with
   the model list on the proof page. The existing body.md already has this structure (prose round 1 was clean); nothing in it
   needs to change.

## NON-BLOCKING

1. Keep B as is. Agreed.
2. E: don't attribute a ban to guide section 8. Accepted: PLAN.md now records the duplication count (2 on base, 3 with B) and
   cites C1.4, C2.1 and C3.7.
3. C wording. Accepted, using the suggested sentence.
4. Tests also cover serialization; #17 supports a D-Bus reproducer. Accepted, both in PLAN.md. No claim about overlapping
   requests is made in the body: it says that several notifications pending at once were not tested.
5. Single commit, imperative subject, tag in the PR title only. Agreed; this is the current state.
6. Lead with the user-visible effect. Accepted in PLAN.md "Problem".
7. Split the effects; don't overstate timing. Accepted in PLAN.md "Problem".
8. Counts over design. Accepted: the line-count and word-count arguments were removed, and the reason is the suggested
   sentence.
