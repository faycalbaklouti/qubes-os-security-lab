# PLAN: rework of mirage/qubes-mirage-firewall#238 (answer to the pre-judge hold, 16 Dec)

Author of this plan: Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2).

## Problem

Our open issue #238 has an old body and title that don't meet the 15/16 Dec standard. A new body and title were written
(body.md, title.txt; prose rounds 1 and 2 on the body, round 2 clean), but the item was held: no plan, and the page the
body links (proofs/mirage__qubes-mirage-firewall__243-244/243.md) has no per-step model list. The new title was never in a
council round either.

## Facts that constrain the text

- palainp's #243 (open, head 9a2b99ed, checked 16 Dec 05:0x UTC) fixes point 1; we tested it on bare metal and posted the
  result on #243. Point 2 (traffic between clients) has no PR; palainp said on #243 it should probably be denied unless
  allowed, as a separate change.
- Nobody quoted the old body. palainp's #243 says "the first point in #238" and "the second point in issue #238", so the
  numbering stays.
- models_step.py writes the per-step model list into the proof folder's README.md, never into 243.md.
- The folder README.md is a results table for #243 and #244 that links 243.md, 244.md and the point-3 note.

## Options

A. Keep the body as it is and ask the orchestrator to add a model list to 243.md by hand. No text change, but it needs a
   pipeline exception, and the title still has no council round.
B. Point the body's proof link at the folder README.md ("Results table and all raw logs" stays true: the table is there and
   every raw log is one click away), set the item's proof to that README, and let models_step.py add the list there. Then one
   prose round on title.txt and body.md together.
C. Shorten the body further to a pointer at #243 only. Rejected: point 2 has no PR, so the issue must still explain it, and the
   point-1 reproducer is what palainp used to write #243.

## Maintainers' preference (evidence)

- palainp asked us (forum post 44428/101) for issues that give the bird's-eye view and leave the fix to the maintainer;
  he then wrote #243 himself and asked us to test it. A short issue that points at his PR and keeps point 2 open matches that.
- Human issues in this repository are short and concrete (#224: commands and console lines; #233: setup, facts, version
  that broke). The body keeps the commands, Expected/Actual and one fold of decisive lines.

## Decision

Option B. Text change: only the proof URL (243.md -> README.md in the same folder, same commit). The item's proof field
points at the same README. Then one prose round (cut-only, reader test) on title.txt and body.md.

Round accounting: rounds 1-2 were prose rounds on the body; this plan is round 3; the title+body prose round would be
round 4, above council.py's cap of 3. I don't run it without the orchestrator's GRANT-ROUND-4 in COUNCIL/<item>/; the item
notes ask for that decision.

## Models record (one key per step)

finding, verification of the finding, live test of the fix (#243), fix (not ours), earlier versions of the text, plan, plan
critique, text, text critique; filled from attribution.json, the MV2-T lane record and this lane's council records.

## Outcome of the plan round

Round 3 (this plan) blocked on 3 points, answered in RESPONSES-round-3.md. Chosen: option B with the critic's corrections (Python sentence, rule-check wording, link text, symptom-first title). The prose round on title.txt and body.md would be round 4, above the cap: held for the orchestrator's GRANT-ROUND-4.
