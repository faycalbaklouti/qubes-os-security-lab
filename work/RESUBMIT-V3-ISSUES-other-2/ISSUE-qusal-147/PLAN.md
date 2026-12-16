# PLAN: rework of ben-grande/qusal#147 (answer to the pre-judge hold, 16 Dec)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2).

## Problem

Our open issue #147 had an old body that didn't meet the 15/16 Dec standard; the new body (prose round 1 clean) keeps the
current title and the [bug:mid] tag. The item was held: no plan, and the proof page
(proofs/ben-grande__qusal__147/README.md) has no per-step model list. The body passed every other check, and the judge
agreed with leaving out the template's "I confirm that I have read" block (we can't truthfully confirm it).

## Facts that constrain the text

- Our PR #148 (open) fixes items 1, 3 and 4; ben-grande answered on #148 that a check can't stop sys-wireguard from choosing
  another endpoint, and recommended a filtering proxy for item 2 instead; item 2 stays open here.
- Kind is bug (no demonstrated boundary break), so the body has no security-grounds paragraph (D4.9).
- Only items 1 and 3 were tested, on bare-metal Qubes OS 4.3.2 with a dummy wg0; the body says so.
- The proof page is a folder README.md, which is where models_step.py writes the model list.

## Options

A. Keep body and title unchanged; models_step.py adds the list and repoints the link (URL-only change).
B. Retitle without the `sys-wireguard:` prefix (the style checker's one title WARN). Rejected for this round: the prefix
   rule is for QubesOS/qubes-issues, where maintainers set a C: label; qusal has no such label, its human titles name the
   formula ("`mail` formula throws an error ...", #127), and the title is unchanged on the live issue, so changing it would add a
   council round for no reader gain.
C. Split items 2 and 4 into their own issues. Rejected: ben-grande already answered them in #148 under this number; a split
   now creates duplicate threads.

## Maintainers' preference (evidence)

ben-grande's own template (#55, #127, #142) uses Software version / Brief summary / Steps / Expected / Actual; the body
follows it. His answer on #148 decided item 2, which the body reports in one sentence.

## Decision

Option A. Round 2 is this plan; body.md stays byte for byte as round 1's result. The item's models record gets one key per
step; models_step.py then lists it on the README and repoints the link.

## Models record (one key per step)

finding, verification (bare-metal run and earlier review records), fix (PR #148 patch), review, earlier versions of the
text, plan, plan critique, text, text critique.

## Outcome of the plan round

Round 2 (this plan) blocked on 5 points, answered in RESPONSES-round-2.md. Chosen: option A with the critic's corrections (symptom first, reproducible steps with the dummy wg0, "all new client connections" in the title, no attributed template preference). Round 3: prose round on title.txt and body.md.
