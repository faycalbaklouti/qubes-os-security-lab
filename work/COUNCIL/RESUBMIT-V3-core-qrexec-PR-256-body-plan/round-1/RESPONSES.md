# Plan round 1 responses, lane RESUBMIT-V3-core-qrexec (Claude Opus 5.5)

Critic: openai/gpt-6.3-astra, 4 blocking, 6 non-blocking.

## Blocking

1. Slot fact lost if the cause sentence stays byte for byte. Accepted. The bug-1 paragraph is rewritten, not only sentence 1: sentence 1 states the caller's problem with no identifier ("The calling qube gets no reply if a signal kills the policy handler before it answers" or similar), and the next sentence gives the cause and the slot: `reap_children()` skips the killed child, so its slot stays in use. "Rest byte for byte" now covers the second paragraph's wording (apart from backticks, non-blocking 2), the precondition sentence and both folds.
2. Title promises refusal in the already-answered case and "log the right ident" is vague. Accepted. The writer gets the critic's wording, `daemon: free slots for killed policy handlers and log unmatched idents [bug:low]`, as the candidate, with the rule that it names both behaviours, no identifier and keeps `[bug:low]` last. The prose round judges the final title as the second file.
3. Add separate before, after, regression and unit folds with commands. Rejected. The lane brief's 15 Dec standard sets the testing fold at "three to five plain sentences and at most the decisive verbatim lines (the command and the few output lines that show before and after)", with full logs on the proof page (user, 15 Dec: "Decisive lines only"). The pre-judge checked the folds in both holds and wrote "Everything else checked passes" (hold 1); hold 2 asks only for sentence 1 and the Fixes placement. Adding folds would grow the text against the maintainers' "unfiltered LLM output" concern. The regression and unit results are stated in the bold fold and on the proof page.
4. Facts from the old body; PROOF_URL substitution and post-cut restores outside review. Partly accepted. The facts come from FACTS.md, written from the final diff and the proof README; the current body is given to the writer only as the text to revise, which is what makes a targeted revision possible. The proof link: accepted in part, the plan no longer reverts it to PROOF_URL. The body keeps the checked permalink at 0f1c6ba9 (the page that holds the per-commit ASan logs), so the exact text that goes into the prose round is what is posted; the pipeline later points it at the commit that adds the model table, as the brief says it does before the pre-judge. Restoring a required fact after a cut is the brief's own rule for cut-only rounds; any restore is listed in that round's RESPONSES.md, and the pre-judge checks the final file.

## Non-blocking

1. Simpler bug-1 fix sentences. Accepted; the writer may split the 128 + signal sentence into the outcome sentences the critic gives, as part of blocking 1.
2. Backticks on `MSG_SERVICE_CONNECT` and `policy_pending` in paragraph 2. Accepted (W9).
3. Rewording the fold's comparison sentence. Rejected: the fold passed both pre-judge checks, and the hold doesn't ask for it; changing it reopens checked text.
4. "The GuiVM's policy.Ask only slept". Rejected for the same reason; the possessive is on the qube, not on an identifier (W12 allows "the qube's netvm").
5. Split PR and Fixes lines. Agreed: tree unchanged, both Fixes lines kept and moved below the folds; #11399 and #11331 are both open and each is fixed by its own commit.
6. Precondition, disclosure, workflow. Agreed, no change.
