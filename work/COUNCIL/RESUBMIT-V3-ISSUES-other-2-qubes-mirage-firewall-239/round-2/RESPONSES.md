# Responses to council round 2 (plan), RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## Blocking

1. Permalink can't carry the model list at 538c83c. Accepted in part. The model list is written by the pipeline
   (models_step.py), which adds it to the folder README.md and repoints every proof link in body.md to the new tracker
   commit; this lane has no write access to the tracker. The hold itself calls that a URL-only change. So the body links the
   README of the same folder now, and the item's proof field names the same README, which is what models_step.py needs.
   Rejected: publishing before round 3; that is outside this lane.
2. Lead overstated the effect. Accepted: the capture shows packets leaving the firewall, not delivery. New lead: "A
   compromised client qube can send packets past the Mirage firewall to an address its rules should block." The rule
   order and the DNS failure follow in the next sentence.
3. #244 scope. Accepted: 244.md shows NXDOMAIN and NODATA (with SOA) are still ignored on #244. The sentence now says
   "when DNS doesn't answer, a `drop dsthost=` rule drops the packet instead of being skipped".
4. Point 3 evidence. Accepted: matches question-239-point3.md (harness lines 2-5 show the collision and the translation;
   the resolver behaviour is the code reading). New text says which part the harness showed and that nothing ran live.
5. Fix attribution. Accepted: the models record now names palainp's #244 as the fix and our earlier PR #242 (closed
   unmerged, superseded by #243 and #244) as an earlier patch whose authoring model is unknown in attribution.json. I couldn't
   re-read #244's description (anonymous API quota used up), so the co-author detail is not claimed anywhere.

## Non-blocking

- Title: accepted, "Mirage firewall skips drop dsthost= rules when it can't resolve the name [sec:low]". The OpenBSD case
  stays in point 1.
- Lead interruption: fixed with point 2 above.
- Numbering kept: agreed.
- "Until #244 is merged": accepted, now "On affected builds".
- `<client>` placeholder: accepted, the sentence now says to take a test client qube behind the Mirage firewall as `<client>`.
- Link text and "next to it": accepted, "Test results, logs and the point 3 analysis:" and the parenthesis is gone.
- One plain trace fold: already the case; kept.
- Unlinked evidence in the plan: accepted; the decision rests on #244's numbering, not the forum post.

## Decision

Option B with the corrections above. Round 3 is a prose round on title.txt and body.md together.
