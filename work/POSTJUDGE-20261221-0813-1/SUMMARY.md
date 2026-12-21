# POSTJUDGE-20261221-0813-1 summary

| Item | Decision | Reason | style-check |
|---|---|---|---|
| XEN-QI-55-edit (issue-edit, QubesOS/qubes-issues#11420) | hold | The new body drops what FACTS-55 item 5 says to keep: the nine command-level reproduction steps, the verbatim image-scan output and its legend, the log fold, the win-pv-devel archive URL, and two scope caveats (the storage qube can't choose which pages it gets; the victim buffer never changed). Lane XEN-QI-W-55 should rewrite it from the live body, adding only the four FACTS updates, and run a new council round with the live body as context. | issue, --sec: 0 failures, 0 warnings, 512 words (information) |

Verdict: R/JUDGE-QUEUE/verdicts/XEN-QI-55-edit.json (decision hold, checked_at 2026-12-21T08:17:32Z).

## What I read
- The item, planned/body.md (sha256 6c3c27a6...), PLAN.md, FACTS.md (ab23917e...), NOTES.md, SUMMARY.md of XEN-QI-W-55, the COUNCIL round-1 record, PRIORITY.tsv row 55.
- The live issue through the anonymous API at 08:16Z: open, 0 comments, body sha256 1086dfca..., identical to the snapshot of 07:41:04Z. Timeline: labels and issue type by us on 16 Dec and labels by andrewdavidwong on 17 Dec; no cross-references.
- The writer lane's transcript on aws2 (/srv/lanes/XEN-QI-W-55/out.jsonl); the writer didn't run on lanes4.

## The writer lane's open points
1. Steps and Actual behavior compared with the live body: they don't keep them. This is the reason for the hold.
2. msg00083 without a URL: the live body has https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html, which the rewrite should keep.
3. Upstream status: not re-checked by this judge, because the item is held; the rewrite lane should re-check it before re-queueing.
4. Proof links at 583df300: fine as they are.

## Models per step (from the transcripts)
| Step | Model |
|---|---|
| Body text and author edits (XEN-QI-W-55) | anthropic/claude-opus-5-5 (111/111 assistant messages) |
| Council round 1, cut critic and reader | openai/gpt-6.3-astra (council record) |
| This judgement | anthropic/claude-opus-5-5 (this lane's transcript; one earlier attempt at this turn was declined by the provider and ran again on the same model) |

No mail items were in this batch.
