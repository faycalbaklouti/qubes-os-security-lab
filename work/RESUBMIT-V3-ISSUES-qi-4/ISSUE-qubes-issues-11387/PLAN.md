# Plan: body of QubesOS/qubes-issues#11387

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Text written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports on the same template (#11298 by crass, #11250 by emanruse, #10819 by SaswatPadhi; all answered and diagnosed by maintainers).

## Problem
The live body predates the 15 Dec standard: no one-sentence AI disclosure, long trace folds or harness output, and parts that narrate instead of pointing.

## Options
A. Pointer issue: six template headings, short visible text, link to the fix (PR or patch), proof link, no fold.
B. A plus one fold with the decisive lines of the observed trace.
C. Keep today's body and only append the disclosure sentence.

## Maintainers' preference
B. ben-grande (12 Dec): when a PR exists it carries the explanation, so the issue stays short. The user's rule (15 Dec, "Decisive lines only") and D3.7 ask an issue that claims a live result to carry one fold with the decisive lines. Human reports fixed within 30 days run about 133 visible words (issues-qubes.md). C keeps the narration maintainers called "unfiltered LLM output" (marmarek, 14 Dec).

## This issue
- Title and [sec:low] stay (SEC-KIND-XFAM confirmed).
- One problem: the tag check. The gentoo-minimal net qube problem (fails closed, not security) is cut to one pointer sentence; QubesOS/qubes-gentoo#41 carries it.
- Steps re-run as written on 16 Dec 2026 by this lane, with PR #41 as after-check; new proof folder QubesOS__qubes-issues__11387-steps-20261216 (PROOF_URL).

## Choice
B. One cut-only prose council round (council.py --kind prose), at most three.

## Answer to the 16 Dec hold (council item RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387-hold)
Hold: the proof page lists only the 16 Dec run and page models, not the model for each step.

Facts. From the queue item's `models` field, the pipeline writes the model table into the proof page and moves the body's proof link to that commit. The record has every step: finding Gemini 4 Carbon, verification Claude Opus 5.5, review Claude Opus 5.5 and GPT 6.3 Astra, text Claude Opus 5.5, kind judgement GPT 6.3 Astra (sweep, Gemini 4 Neon fallback) confirmed by Claude Opus 5.5.

Options:
A. Complete the `models` record only; title and body stay byte for byte (the proof link is the pipeline's).
B. Also list the models in the body. Rejected: the 15 Dec rule is one sentence plus the proof page, and the body already says what the AI did.

Choice: A. No prose round, because no text or title changes; the pre-judge said the same.


Decision after round 1 (RESPONSES.md): A. The `models` record keeps the original verification, the 16 Dec re-run and the proof page apart.