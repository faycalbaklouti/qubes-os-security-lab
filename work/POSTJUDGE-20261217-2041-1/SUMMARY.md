# POSTJUDGE-20261217-2041-1

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council (rules from the lane brief and AGENTS.md in context) 2026-12-17T20:42Z

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben2-reply-2052 | post | It answers ben-grande's r4959664519 (17 Dec 09:03Z, still the latest in the qubes/app.py:2052 thread) with the link to the draft PR QubesOS/qubes-core-admin#1044 (open, draft, ours, head 1a23f94e) and the one open question. The text is the clean council round 1 cut text byte for byte, plus the MOVE_PR_URL fill, and every claim is in #1044's body and on the proof page at tracker ffac7296. | `--kind reply --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings (INFO W7 x2, S3 x1) |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-ben2-reply-2052.json` (body sha256 9a709c5f568f26fea3182f88ce3d90c6c254806b4cf43bd2d323e46acc23b89c, in_reply_to 4947035467, target_state_seen open, last_other_activity_seen 2026-12-17T09:07:53Z).

Notes:
- The item's `planned_sha256` (76ee8952...) is the hash of the council's cut text before the links step. The approved file differs from it only by MOVE_PR_URL -> https://github.com/QubesOS/qubes-core-admin/pull/1044 (checked with diff).
- Follow-up for the RESUBMIT-V3-core-admin-1029 lane, not a hold: Claude Opus 5.5 made light copy edits to Fable 5.1's draft before the council round (two sentence splits, one identifier written in words). The comment's disclosure and the proof page's models paragraph credit the reply to Fable 5.1 alone, trimmed by GPT 6.3 Astra. Opus is named in the same line for the change.
- lanes4 doesn't resolve from aws2. This item needed nothing from it: every step ran on aws2 (transcripts read) or via prose_writer.py/council.py records.
- GitHub reads: snapshot taken_at 2026-12-17T20:11:21Z, plus 4 anonymous API calls (PR #1029 review comments, issue comments, reviews; PR #1044) at about 20:44Z.

## Models for each step (from transcripts and records)

| step | model |
|---|---|
| change in #1044 and its tests, fact sheet, pre-round edits, council responses, queue item | anthropic/claude-opus-5-5 (lane transcripts on aws2: attempt-2/3/4 and out.jsonl all Opus 5.5; attempt-1 Fable 5.1 with some Opus) |
| reply draft | anthropic/claude-fable-5-1 (prose_writer.py, WRITER-OUT model=claude-fable-5-1) |
| cut-only round 1 (cut and reader) | openai/gpt-6.3-astra |
| change review (plan, patch, shape rounds) | openai/gpt-6.3-astra |
| this judgement | anthropic/claude-opus-5-5 (all 35 assistant messages of this lane's transcript) |
