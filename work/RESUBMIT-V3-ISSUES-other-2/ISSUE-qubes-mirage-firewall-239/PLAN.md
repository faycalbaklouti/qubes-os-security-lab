# PLAN: rework of mirage/qubes-mirage-firewall#239 (answer to the pre-judge hold, 16 Dec)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2).

## Problem

Our open issue #239 has an old body and title that don't meet the 15/16 Dec standard. A new body (prose round 1 clean)
and a new title were written, but the item was held: no plan, the title was in no council round, and the page the body
links (proofs/mirage__qubes-mirage-firewall__243-244/244.md) can't carry the per-step model list, because models_step.py
writes it into the folder's README.md.

## Facts that constrain the text

- palainp's #244 (open, head 60482a73, checked 16 Dec 05:0x UTC) fixes points 1 and 2; we tested it on bare metal and
  posted the result and the answer to his point-3 question on #244. Point 3 stays open and is harness-only.
- palainp's #244 says "the first point", "the second point" and "the last point of #239", so the 1/2/3 numbering stays.
- Kind stays sec:low (SEC-KIND-XFAM final); the Brief opens with the four grounds.
- The folder README.md is the results table for #243 and #244; it links 244.md and question-239-point3.md directly.

## Options

A. Keep the link to 244.md and ask the orchestrator to put a model list there by hand. Needs a pipeline exception; the title
   still needs a round.
B. Point the proof link at the folder README.md, keep the parenthesis about question-239-point3.md (it sits in that folder
   and the README links it), set the item's proof to that README, then one prose round on title.txt and body.md.
C. Split point 3 into its own issue now and shrink #239 to a pointer. Rejected: palainp already discusses all three points
   on #244 under this number, and a new issue would be a duplicate thread for him.

## Maintainers' preference (evidence)

- palainp (forum 44428/101) wants the bird's-eye view and fixes he can own; he wrote #244 himself from this issue, so the
  issue stays the reference and points at his PR.
- Short, concrete reports in this repository (#224, #233): commands, observed lines, the version.

## Decision

Option B. Text change: only the proof URL (244.md -> README.md in the same folder, same commit). Round 2 is this plan;
round 3 is a prose round on title.txt and body.md. If round 3 still blocks, the item is held for the orchestrator with the
open points.

## Models record (one key per step)

finding, verification of the finding, live test of the fix (#244), point-3 harness, fix (not ours), earlier versions of the
text, plan, plan critique, text, text critique.

## Outcome of the plan round

Round 2 (this plan) blocked on 5 points, answered in RESPONSES-round-2.md. Chosen: option B with the critic's corrections (lead limited to packets leaving the firewall, #244 scope limited to DNS not answering, point-3 evidence split, new title). Round 3: prose round on title.txt and body.md.
