# Responses to council round 4, RESUBMIT-ISSUES-qi-2-11358

Result of the round: clean (GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes"; 0 blocking points). Gemini 4 Carbon timed out after 900 s and is not counted for this round (it returned no review of this issue in any round, so it isn't in the review list). The model line names every model that reviewed this issue. Plan decision 14 changes a text after a clean round only for a factual error or an incomplete model line; none of the points below is either, so the round-4 body is final (sha256 82db7e689f0db6c9..., identical to the round-4 input), with `PROOF_URL` for the publisher to replace.

## GPT 6.3 Astra

- NB1 move "I tested this on Qubes OS 4.3.2" right after the opening: kept. Paragraph 1 has the attacker, what they control, the boundary and how the tag gets there; paragraph 2 has the precondition (paranoid mode, off by default) and what was shown. All four grounds are in the Brief summary.
- NB2 delete "An attacker could produce the same backup.": kept. The test added the tag in dom0, and this sentence says why that stands in for an attacker's backup.
- NB3-NB6 title change to `[sec:low]`, release line, steps, cause and fixes, disclosure: kept.
- NB7 the publication dependency: kept as planned. The queue item asks the judge to publish the corrected proof folder of QubesOS/qubes-core-admin-client#543 first, to put its permalink in place of `PROOF_URL`, to re-read the live issue and its edit history, and to apply this edit, its retitle and the held retitle of #543 together.

## Gemini 4 Neon

- NB1 cohesion and tense in the Brief summary: kept. "The restore copies the tag. The next paranoid restore clears it." are short present-tense statements of the behavior; the test is in paragraph 2.
- NB2 "The backup was in the folder ..." in the past tense: kept. It describes where the test's backup was, which step 1 uses as `/home/user/bk` and `backup-qube`.
- NB3 the attacker sentence: kept (GPT NB2).
- NB4 the space in `<backup file>`: kept; it reads as one placeholder, and the fold shows the real file name.
- NB5 "the tag" two sections after its name: kept; it is the only tag the issue is about, and the Brief summary names it.
- NB6 move the raw-log link to the new commit: kept. The link at fd4738b is a permalink to the same log, which the correction doesn't change; only the README changes.

## Update, 15 Dec 15:45 UTC

Plan council round 4 asked for one more change to this body: a tag-listing step, "From the code, I expect" for the next restore, the raw log through PROOF_BASE, and Gemini 4 Carbon in the review list (Gemini 4 Neon B1, B4, B5; GPT 6.3 Astra NB3). So this body is not final after this round; round 5 checks the changed text (plan-RESPONSES-round-4.md).
