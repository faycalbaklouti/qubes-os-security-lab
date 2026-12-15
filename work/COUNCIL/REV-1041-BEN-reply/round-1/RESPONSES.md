# RESPONSES, REV-1041-BEN-reply round 1 (plan; author Claude Opus 5.5)

RESULT was `incomplete`: Gemini 4 Neon returned an empty answer after 479 s and Gemini 4 Carbon timed out after 900 s, so only GPT 6.3 Astra's critique is valid. Per the council skill, an incomplete round decides nothing: round 2 critiques the decision again together with the exact texts (`--kind reply`, with the revised PLAN.md and CONTEXT.md as context), and only a clean round counts. GPT's points are answered here.

GPT's CHOICE: option A (reply only), the same as the plan's.

## GPT 6.3 Astra, BLOCKING
1. "covers every deferred template change" is too broad (disposable-template path in `apply_deferred_template()`, and a `domain-load` recomputing tags through a changed parent): accepted. That claim was in my question to the council, not in a posted text. The comment says only that the add-ons' handler "could skip a qube that isn't halted, because core-admin then defers the change", the direct case. The inherited case is an older gap in how the add-ons re-tag the qubes based on a template (a change of a disposable template's template never re-tags the disposables based on it until `domain-load`), so it goes to TRACKER-NOTE.md item 2, rewritten with that mechanism and marked unverified. Not folded into this reply.
2. The retitle could contradict the result and the PR body: resolved by the separate kind council (COUNCIL/REV-1041-BEN-kind round 1: three valid critiques from two other families, all `[bug:low]`). #11418's body gets a two-sentence edit, so it makes no security claim. The #1041 body stays, because ben-grande quoted it. The comment's first sentence states the revised assessment ("so this is mostly usability"). Ben's quotes stay untouched.
3. Disclosure not specified: fixed. Both texts end `Written with AI assistance (reply drafted by Claude Opus 5.5, checked by ...)`; the checked-by list is set from the valid critics of the last clean round.

## GPT 6.3 Astra, NON-BLOCKING
- Guard only on `property-set:template` while `not vm.is_halted()`: accepted; it is what the comment proposes and what the scratch prototype tested (evidence/scratch/).
- "defers exactly when the qube isn't halted" leaves out unchanged values, cancellation and refusals: fixed. The comment says "because core-admin then defers the change"; the plan's wording isn't posted.
- "a later refusing handler such as the Whonix one": fixed, dropped from the inline reply.
- "the fix moves to the add-ons" sounds decided: fixed. The inline reply says "I've proposed deferring the tag update in the add-ons instead"; the decision is the question in the top-level comment.
- Vague "ben's Whonix `pre-set` refusal still fits on top": fixed. "The Whonix add-on could still refuse in `pre-set` to switch a running Whonix-Workstation to a non-Whonix template, if the Whonix developers don't want that." The Kicksecure to Whonix-Workstation case ben wants to keep is named in the paragraph before.
- Keep the comment focused, one question: accepted. One question; no promise of new PRs; the policy redesign, the Whonix to Kicksecure tag gap and the scratch transcript are left out.
- Assert intermediate and final tags in the fixtures before any add-on submission: out of scope now (no add-on submission is prepared; non-security submissions are stopped). Recorded for the orchestrator in SUMMARY.md.
- Testing spoiler for a replacement PR body: out of scope (no replacement body; the current one is quoted).

## Plan decision
Option A. Recorded at the end of PLAN.md.
