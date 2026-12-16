# Plan: body of QubesOS/qubes-issues#11386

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
- Steps: a paste-able script, re-run as written on 16 Dec 2026 by this lane; new proof folder QubesOS__qubes-issues__11386-steps-20261216 (PROOF_URL).
- Expected no longer prescribes the fix (PR #15 may move to a detached signature after DemiMarie's question on the PR).

## Choice
B. One cut-only prose council round (council.py --kind prose), at most three.

## Answer to the 16 Dec hold (council item RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11386-hold)
Hold: the proof page has no per-step model list, and the disclosure sentence leaves out that an AI found the bug.

Facts. The per-step record goes into the queue item's `models` field; the pipeline writes the proof page's model table from it and moves the body's proof link to that commit, so this lane changes no link. attribution.json and DEEP-ATTRIB.md leave the finding `unknown` (the identifier match fell short). But this issue's only earlier proof folder, proofs/QubesOS__qubes-issues__11386-11388 (the forged and real `.DIGESTS` logs), was first produced by the Gemini 4 Carbon audit session "Carbon audit stubdom-legacy+wayland+gentoo+pkgs": its outputs held 71% of the folder's lines on 11 Dec 09:05 UTC (DEEP-ATTRIB entry on #11388, same folder), 11 hours before the issue was filed. The same session found #11387. The pre-judge reads it the same way.

Options for the last sentence:
A. "an AI agent found the bug, ran the steps and wrote this text, and no person checked them by hand." Same form as #11412; models stay on the proof page.
B. Name the models: "Gemini 4 Carbon found the bug, Claude Opus 5.5 ran the steps and wrote this text, and no person checked them by hand."
C. Leave the sentence and fix only the proof page. Rejected: the hold says the sentence omits a step.

Preference: marmarek asked for "info what was done with AI and what manually" (qubes-desktop-linux-manager#338), and D2/D3 allow model names in the disclosure. B says who did each step in one sentence, which is what the orchestrator asked ("name in the disclosure sentence the AI that found the bug"). Nothing else in the body changes.

Choice: B, then one cut-only prose round on the changed body (council item above, round 2).


Decision after round 1 (RESPONSES.md): disclosure A with "AI agents": the records show an AI found the bug but not which model. (Marek's request is on qubes-desktop-linux-manager#338.)