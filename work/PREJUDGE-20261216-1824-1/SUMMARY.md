# PREJUDGE-20261216-1824-1

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, not a fallback; whole session on that model). Host aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-manager-PR-488-body | post | Body-only edit on closed QubesOS/qubes-manager#488 (16 Dec rule: rewrite closed PRs, then ask to reopen); nothing pushed. Body = the text the 17:37Z pre-judge passed (sha 580048ea) with only the proof commit changed 62b14d05 -> 185912bd; the proof page at 185912bd now has the per-step model table from this item's models record, which fixes that pre-judge's only hold reason. | pr-body: 0 FAIL, 1 WARN (S6 long sentence on the required one-sentence AI disclosure; the rule requires one sentence, so not split); 262 visible words (information only). Output: style-check-488-body.txt |

## Notes

- Live PR at final read (anonymous API, 2026-12-16T18:27Z): closed, unmerged, head 0c8d0eab, newest human activity marmarta 2026-12-15T16:12:45Z.
- Transcripts: RESUBMIT-V3-manager on aws2 (out.jsonl, attempt-1..3) all claude-opus-5-5; EXP-U38-FABLE-PATCH all claude-fable-5-2. lanes4 not reachable (DNS), not needed: the transcripts were on aws2.
- RESUBMIT-ATTRIB/attribution.json does not exist; attribution-v1.json has no #488 entry. The models were checked against the transcripts and the item's models record instead.
- No council round re-run. No files of other lanes or the queue edited.

## Models used for each step of this lane

| Step | Model |
|---|---|
| judging, checks, verdict, this summary | Claude Opus 5.5 |
