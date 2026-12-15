# Plan: new body for QubesOS/qubes-core-admin#1018 [bug:low] (code kept, body only)

Author of the text: Claude Opus 5.5 (writer gate; Fable unavailable). Inputs: code lane FACTS.md, DECISION.md, the PR
head ac008e38 (tree 26666fb7, signed, unchanged), the published proof at tracker commit 547647d, the 14 Dec checks in
the code lane's PR-1018/logs (not published).

## Problem

In the API documentation built from release4.3, the docstring table of a qube's power states lost its header and five
rows in the cherry-pick of our #1008 (a1bc31ab); Sphinx reports a malformed table and four states show as running
text. The current body is close to right but says "three states" in the first screenshot's alt text (the capture
shows four), has no model line, and cites only the build of 12 Dec.

## What the reader needs first

What the reader of the docs sees, why the PR targets release4.3 directly (main isn't affected: the same commit there
only changes `return` to `return None`, so there is nothing to cherry-pick), the fix (the nine lines back, file
byte-identical to 16d5a733), and that the red Read the Docs check comes from release4.3's existing missing qubes-api
page, not this change.

## Options

A. Three short paragraphs (symptom and cause, fix and target branch, verification and the red check) plus folds; drop
   the screenshots, because the Sphinx messages and the table count show the same.
B. As A plus the before/after screenshot pair from the published proof, with corrected alt text.
C. Keep the current body and only add the model line and fix the count.

## Trade-offs

- C appends to the old body; D2.9 says write again from the facts.
- B shows the rendered page, which is the user-visible result for a docs fix (D2.7, AGENTS.md: screenshots of
  rendered output when they show the behaviour); the captures also show a test qube's name in a title bar and two
  notifications from other tests, which need a half sentence.
- A is the shortest and has no lab names in images, but leaves the visible effect to text.

## Maintainers' preference (evidence)

- Guide section 6: short plain paragraphs; #1028 (ben-grande): cause, link, test note.
- Docs-only changes in this repository carry no screenshots in merged human PRs (guide: "no images").
- The user's rules ask for screenshots of rendered output when they show the behaviour.

Preferred: B, with the screenshots kept (already public, full-screen as the rules ask) and their alt text saying four
states; the half sentence about the notifications stays. Every number from the 14 Dec checks is in a fold, because
those logs aren't published; their headers lose the model, host and container names.

## Folds

Sphinx 7.3.7 output before and with the PR (12 Dec, published), Sphinx 9.2.0 and docutils three arms on today's
release4.3 (14 Dec), the Read the Docs log of the PR head. Link: the published proof README.

## Trailer

No issue line (none exists); the model line; `Written with AI assistance.`

## Decision (after round 1)

Option A, with a new proof folder: no screenshots in the body and no link to the 12 Dec record; three short
paragraphs; folds for the three 14 Dec checks and the Read the Docs log; the corrected README is the test record.
Answers: council/round-1-RESPONSES.md.
