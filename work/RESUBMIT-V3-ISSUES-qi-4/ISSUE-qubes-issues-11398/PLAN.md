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

## Answer to the 16 Dec hold (council item RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold)
Hold: the proof page has no per-step model list, and the new title went through no council round.

Facts. The pipeline writes the proof page's model table from the queue item's `models` field and moves the body's links to that commit. The body text stays as it is. Live title: "split-gpg: a client can make the backend trust any key in its keyring, for all clients [sec:low]".

Title options:
A. "A Split GPG client can make the backend trust any key in its keyring for all clients [sec:low]" (84 characters before the tag): the symptom, who does it, and the precondition (the key is already in the backend's keyring), with no component prefix.
B. "Split GPG client can make the backend ultimately trust any key for all clients [sec:low]": shorter, but drops the keyring precondition, which keeps the claim from reading as "any key at all".
C. Keep the live title. Rejected: issue titles on qubes-issues carry no component prefix; maintainers set the C: label (style-check WARN).

Preference: maintainers mass-label by the title suffix and read the title as the symptom (ben, marmarek, 12 Dec); human titles on this tracker state the symptom in plain words.

Choice: A, then one prose round on title.txt (round 2).


Decision after round 1 (RESPONSES.md): title A, body unchanged; round 2 reviews title and body together.