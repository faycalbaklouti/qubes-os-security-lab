# RESUBMIT-PROSE-core-admin-w2b-1017, round 1 (plan): answers

Author: Claude Opus 5.5. Critics that answered: GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon returned nothing). The first attempt of this round ended incomplete during a provider outage (round-1-attempt-1).

## Gemini 4 Neon

- B1 kind: Rejected for this text, with the reason recorded as its own item. The brief binds the title tag to SEC-KIND-XFAM/final, which has no change for this PR or its issue, and an issue and its fix PRs share a tag. The kind decision belongs to the cross-family kind judge; the code lane already asked it to look again after the 14 Dec live run (code lane SUMMARY.md, "Kind and priority"), and this lane's SUMMARY.md repeats the request for the orchestrator. The text states the observed policy behaviour and names no attacker, boundary or impact, so it stays correct under either tag. If the kind judge moves the item to sec, its grounds paragraph comes with that decision, as SEC-KIND-XFAM supplied one for #1015.
- B2 commit body reused: fixed; the text is written from FACTS.md and sentence 1 names no code ("A policy rule can deny reading one feature by argument, but it doesn't match the same read with more text after the feature name.").
- B3 base mismatch: fixed ("The build used an earlier `main` whose `qubes/api/admin.py` is identical to the base of this branch.").
- B4 table and narration: partly fixed. The `self.enforce()`/`vm_shutdown` sentence and the prose example are gone. The table stays as the one example (D1.3): it shows the three results GPT 6.3 Astra asked to keep comparable (the policy refusal, the `ProtocolError`, the unchanged deferred lookup).
- NB plan wording: fixed in the text (no semicolons, no hash, at most two identifiers per sentence).
- NB link, set-up fold, raw links, scrubbing: fixed (link in the verification sentence; set-up merged into run 1; folds scanned, no internal names). Raw-log links rejected: the publisher substitutes only the README permalink, which links every raw file.
- NB model line: fixed ("finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5."); `unknown` is the brief's form for the unrecorded finding; Gemini 4 Carbon is named only once it has answered a round.
- NB title and #11374: out of scope for the body. push.md step 2 sets the title; step 3 and FACTS.md "Corrections" cover the issue (4.3 isn't affected); SUMMARY.md lists both for the judge.
- NB unit-suite placement: agreed and done.

## GPT 6.3 Astra

- B1 kind: as Neon B1.
- B2 allow permission omitted: fixed ("The mismatch needs a custom policy that denies a particular feature but allows other arguments. The shipped policy has no such rule.").
- B3 overstatement: fixed ("Both methods now reject any option other than `deferred` with `ProtocolError`.").
- B4 live build vs revision: fixed as Neon B3; the run-1 fold header names the base.
- NB opener: fixed as Neon B2.
- NB "only main, since c62902d2": fixed ("Only `main` is affected. Qubes OS 4.3 doesn't have this parser.").
- NB `self.enforce()` explanation: fixed (removed).
- NB table entries: fixed (exact arguments and observed answers; refusal and `ProtocolError` in separate cells; the deferred lookup's answer in both columns).
- NB both forms: fixed ("To deny a feature, a policy still has to deny both `+NAME` and `+NAME+deferred`, because the deferred form reads it from the template the qube will use after its next start.").
- NB separate unit and CI folds: rejected. D2.6 names "unit or CI" as one kind of run, and both logs are short; the fold summary names both.
- NB model line: fixed as Neon NB.
- NB table as judgment: agreed; PLAN.md's decision says so.
