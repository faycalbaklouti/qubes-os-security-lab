# POSTJUDGE-20261216-0855-2

Judge: Claude Opus 5.5 (this session's transcript: 67 assistant messages, all anthropic/claude-opus-5-5; no refusal fallback answered).

| Item | Decision | Reason | Style check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-3-issue-11371 (issue-edit, QubesOS/qubes-issues#11371) | post | Council-clean [sec:low] edit with security grounds first; it is the edit the orchestrator picked at 08:28Z (qi-6's [bug:mid] edit is held as superseded). Every claim matches the published proof pages and raw logs. The issue is unchanged live since 12 Dec, with no comments. | --kind issue: 0 FAIL, 3 WARN |

Verdict: R/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-3-issue-11371.json (body sha256 1df59319..., title from title.txt sha256 61f2e13a...).

## WARN answers

- W12, line 9 ("the template's and the system's tags"): two parallel possessives naming the two tag sources; an `of` phrase would be longer and less clear.
- W11, lines 25 and 29 (Expected and Actual): the exact tag names are what a maintainer compares with the `qvm-tags` output in the fold, so they stay.

## Points for the orchestrator

- Final read: the anonymous API was rate-limited (0 remaining), so the live state came from the issue's HTML page. It is open, updatedAt 2026-12-12T14:42:40Z, no comments, and the title is the live one. Its embedded body has sha256 7464f6c4..., the same as the 08:25Z snapshot. These are the old_title/old_body hashes in the verdict.
- body.md differs from the council's round-2 cut-body.md in one permalink only: the pipeline (models_step.py) moved the 1014-r2 link from tracker e6bda377 to 238befc8. That commit only appends the models table for #11371 to the same page (checked with git diff).
- Second family: the live runs were Claude only (finding model unknown). Cross-family confirmation came from review: GPT 6.3 Astra and Gemini 4 Neon confirmed the stale-tag mechanism from the source (RCW2B-1014 round 1), and GPT 6.3 Astra judged the verbatim before/after lines and the shipped rule to show access across qubes, at low priority.
- After this edit is live, PR QubesOS/qubes-core-admin#1014 still shows [bug:mid] until its pending revision (RESUBMIT-V3-core-admin-3-PR-1014) is re-judged, as the 08:28Z decision says.
- Not done: an anonymous GitHub search for other people's issues on the same subject (rate limit). The edit is in place on our own issue and creates no new item.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json) |
| verification, live | Claude Opus 5.5 (12 Dec, L1-e2e-dom0, attribution); Claude Fable 5.2 (14 Dec policy and tag run, lane RESUBMIT-CODE-core-admin-w2b; its Gemini 4 Neon fallback spans only summarised unit coverage); Claude Opus 5.5 (16 Dec steps, lane RESUBMIT-V3-ISSUES-qi-6) |
| cross-family review | GPT 6.3 Astra and Gemini 4 Neon (RCW2B-1014 round 1, code mechanism); GPT 6.3 Astra (this item's plan round 1; PR-1014 plan round 2) |
| text | Claude Opus 5.5 (qi-6 base text via prose_writer.py; lane RESUBMIT-V3-core-admin-3, transcripts attempt-1..3 and out.jsonl: claude-opus-5-5 only); cuts by GPT 6.3 Astra (round 2) |
| priority | Claude Opus 5.5 (PRIORITY-qubes-issues-11371, transcript claude-opus-5-5 only); GPT 6.3 Astra chose the same |
| this judgement | Claude Opus 5.5 |

No mail items were in this batch. Nothing was posted, edited or claimed; no subagents, no council runs, no Matrix.
