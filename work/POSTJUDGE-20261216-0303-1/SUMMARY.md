# POSTJUDGE-20261216-0303-1

I judged two items, and both are held. Nothing was posted, edited or claimed.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354 (issue-edit, QubesOS/qubes-issues#11354, new title) | hold | There is no PLAN.md, and no council round covers the new title. The linked proof page lists models only for its own tests and text, with no finding step and nothing for this issue text. I would also set `[bug:low]` instead of `[bug:mid]` (orchestrator's call, together with qubes-vmm-xen#226). | 0 FAIL, 0 WARN (`style-11354.txt`) |
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416 (issue-edit, QubesOS/qubes-issues#11416, body only) | hold | There is no PLAN.md. Everything else passes: the four grounds, claims on the proof page, the Gemini 4 Neon cross-family verification, Opus 5.5 authorship, and `[sec:low]` agrees. | 0 FAIL, 0 WARN (`style-11416.txt`) |

## What would unblock them (lane RESUBMIT-V3-ISSUES-qi-5)

- #11354: write PLAN.md and run one council round that includes the new title. A Claude proof writer adds a per-step model list for this issue to the proof page, stating the finder as unknown where attribution.json says so, and the body points to the new permalink. The body's "a qube started and ran" claim comes from the #226 proof page (a nested 4.3.2 dom0), which the linked page points to. Naming that page directly would make the claim easier to check.
- #11416: write PLAN.md and run a council round on it. If the text doesn't change, the same body (sha256 d7da1df8...) only needs a fresh live read.

## Live state at the final read (anonymous API, about 03:13Z)

- #11354: open, 0 comments, updated 2026-12-12T13:58:44Z. The body sha256 equals the item's `current_body_sha256`.
- #11416: open, 0 comments, updated 2026-12-15T15:14:39Z. The body sha256 equals the item's `current_body_sha256`.

## Model record

| Step | Model (from transcripts) |
|---|---|
| Both issue texts (writer sessions 02-00-18 and 02-32-07) | Claude Opus 5.5 (3 of 3 messages each) |
| Lane edits and items (RESUBMIT-V3-ISSUES-qi-5 out.jsonl) | Claude Opus 5.5 (291 of 291) |
| Council cuts and reader | GPT 6.3 Astra (council SUMMARY.md) |
| #11416 finding (EXP-U51) and verification (EXP-U51-ver) | Claude Opus 5.5; Gemini 4 Neon (204 of 204) |
| #11354 finding | unknown (attribution.json); verification Claude Opus 5.5 per attribution.json, no transcript on this host |
| This judgement | Claude Opus 5.5 (this lane's out.jsonl, 62 of 62 at the check) |

Council.py was not run. No mail items were in this batch.
