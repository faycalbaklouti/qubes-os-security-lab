# PLAN: rework of arkenoi/qubes-win-idd-driver#10 (answer to the pre-judge hold, 16 Dec)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2).

## Problem

Our open issue #10 had an old body that didn't meet the 15/16 Dec standard; the new body (prose round 1 clean) keeps the
current title, which already states the symptom and the [sec:low] tag. The item was held: no plan, and the proof page
(proofs/arkenoi__qubes-win-idd-driver__11/README.md) has no per-step model list. The body passed every other check.

## Facts that constrain the text

- Our PR #11 (open) fixes both bugs; tested in a Qubes OS 4.3.2 dom0 on main 6fc67415 and on the PR head; the cited lines are
  unchanged on current main 57e60883.
- Security grounds: a compromised testbed management qube, using qrexec calls the testbed policy allows, crosses into other
  qubes (shell) and dom0 (window images); precondition: the optional testbed scripts installed in dom0 (opt-in, hence :low).
- The proof page is a folder README.md, which is where models_step.py writes the model list.

## Options

A. Keep body and title unchanged; models_step.py adds the list and repoints the link (URL-only change). No new prose round,
   because no text changes.
B. Shrink the issue to a pointer at PR #11. Rejected: two separate bugs with separate workarounds; the user of the testbed
   needs the workaround lines even if #11 waits.
C. Run another prose round anyway. Not needed: round 1 was clean on this exact body, and the only coming change is the
   pipeline's URL repoint, which the hold calls a URL-only change.

## Maintainers' preference (evidence)

arkenoi's own texts are very short (#6: two sentences). The body is longer because it carries two bugs, a reproducer and
workarounds; the decisive lines sit in one fold. The PR carries the explanation of the fix.

## Decision

Option A. Round 2 is this plan; body.md stays byte for byte as round 1's result. The item's models record gets one key per
step; models_step.py then lists it on the README and repoints the link.

## Models record (one key per step)

finding, verification (live dom0 run), fix (PR #11 patch), review, earlier versions of the text, plan, plan critique, text,
text critique.

## Outcome of the plan round

Round 2 (this plan) blocked on 4 points, answered in RESPONSES-round-2.md. Chosen: option C, a shorter body that keeps both workarounds; the claim about arkenoi's preference is withdrawn. Round 3: prose round on body.md (title unchanged).
