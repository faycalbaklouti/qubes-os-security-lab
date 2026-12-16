# Plan: body of QubesOS/qubes-issues#11398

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
- New title without the `split-gpg:` prefix, same [sec:low].
- No PR exists; a tested patch is in the tracker. The fix changes wrapper behaviour (--always-trust), a design choice, so the body ends with one direct question instead of today's offer (T4).
- DemiMarie's comment quotes nothing and disputes nothing; no sentence is protected.
- The three long trace folds shrink to one fold with the decisive lines; the rest stays on the proof page.

## Choice
B. One cut-only prose council round (council.py --kind prose), at most three.
