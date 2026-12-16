# Responses to council round 3 (plan), RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## Blocking

1. Permalink can't carry the model list at 538c83c. Accepted in part. models_step.py (the pipeline) adds the list to the
   folder README.md and repoints every proof link in body.md to that new tracker commit; this lane can't write to the
   tracker. The body and the item's proof field now name the folder README.md, which links 243.md and the raw logs.
   Rejected: publishing before the final round is outside this lane; the hold calls the repoint a URL-only change.
2. Unreviewed title and round cap. Accepted. Rounds 1 and 2 were prose rounds on the body, this plan was round 3, and
   council.py stops at round 3. The item stays held for the orchestrator: it needs GRANT-ROUND-4 in
   COUNCIL/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/ for one prose round on title.txt and body.md together, then
   the style check on that exact text. I don't run round 4 without it.
3. "I sent the same UDP packet with Python instead of bash." Accepted: the payload differed (`A-ext-9999`). Now "In my test
   a Python probe sent UDP to the same address and port."

## Non-blocking

- Title: accepted in a shorter form that keeps the symptom: "A DNS-only firewall rule with proto= lets a client qube send
  to any address and port [sec:mid]".
- "Only users who add a DNS rule with `proto=`": left for the prose round (cut-only), which can shorten it.
- W11 sentence: accepted, "When a rule has `proto=`, the rule check ignores `specialtarget`:" with the permalink kept.
- "#243 fixes this: it checks ...": left; palainp wrote that description himself on #243, and the prose round may cut it.
- "On current main (`80bdb884`)": left for the prose round; the hash pins the tested commit (main on 13 Dec, proof page).
- Both points kept: agreed.
- Short reproducible issue: agreed; no change.
- "Results table and all raw logs": accepted, "Test results and links to the raw logs".
- Forum citation: accepted; the plan's decision rests on #243's numbering and palainp's own split of the work.

## Decision

Option B with the corrections above, held for the orchestrator's GRANT-ROUND-4 decision.
