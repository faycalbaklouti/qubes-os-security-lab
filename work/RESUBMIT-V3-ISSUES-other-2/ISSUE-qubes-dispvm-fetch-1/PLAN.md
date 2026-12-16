# PLAN: rework of arkenoi/qubes-dispvm-fetch#1 (answer to the pre-judge hold, 16 Dec)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2).

## Problem

Our open issue #1 has an old body and title (tagged [bug:low]) that don't meet the 15/16 Dec standard; the confirmed kind
is sec:low. A new body (prose round 1 clean) and a new title were written. The item was held: no plan, and the proof page
(proofs/arkenoi__qubes-dispvm-fetch__2/README.md) has no per-step model list. The new title was never in a council round.

## Facts that constrain the text

- Our PR #2 (open) carries the fix and was tested in a Qubes OS 4.3.2 dom0 before and after; no comments on #1 or #2.
- The README of the tool promises that the disposable can't write anything else into dom0; the body quotes that promise,
  which is the security ground (who: a compromised disposable; boundary: disposable -> dom0 file system; precondition:
  --file --sha256 mode; shown: extra file written, exit 0).
- The proof page is a folder README.md, which is where models_step.py writes the model list.

## Options

A. Keep the body as is; models_step.py adds the list to the README and repoints the link (URL-only change). Run one prose
   round on title.txt and body.md so the title is reviewed too.
B. Shrink the issue to a pointer at PR #2, since the PR carries the explanation. Rejected for now: the repository has no
   human-written issues to compare with, the body is already short (236 words), and the README promise plus the reproducer is
   what the maintainer needs to judge PR #2.
C. Rewrite the lead without code names (the one style WARN). Considered in the prose round; the command name is the
   symptom's context, so it stays unless the reader test fails.

## Maintainers' preference (evidence)

The repository is one person's tool with no prior issues; arkenoi's other repository (qubes-win-idd-driver #6) uses very
short, plain texts. The body already reads as a short report with one fold; the PR carries the rest.

## Decision

Option A. No text change before the round. Round 2 is this plan; round 3 is a prose round on title.txt and body.md; take
its cut text, restoring only a required fact a cut removed.

## Models record (one key per step)

finding, verification (live dom0 run), fix (PR #2 patch), earlier versions of the text, plan, plan critique, text, text
critique.

## Outcome of the plan round

Round 2 (this plan) blocked on 3 points, answered in RESPONSES-round-2.md. Chosen: option B (short issue, PR #2 carries the fix detail) with the critic's opening; the editorial choice rests on D3.1, not on a claimed maintainer preference. Round 3: prose round on title.txt and body.md.
