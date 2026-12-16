# POSTJUDGE-20261216-0441-6: judge of six RESUBMIT-V3 issue edits

skills loaded: qubes-description-quality, qubes-submission-council, qubes-maintainer-review (clear-human-communication and qubes-code-quality rules via AGENTS.md) 2026-12-16T04:48Z

Judge model: anthropic/claude-opus-5-5 (my session: 29 assistant messages, all claude-opus-5-5, no fallback).
Final live read: 2026-12-16T04:52:09Z (all six issues and their comments, plus QubesOS/qubes-core-admin-client#543). A second read at 04:56Z hit the shared anonymous rate limit (0 left); the 04:52Z read was complete and matched the 04:07Z snapshot, and each verdict carries `old_title_sha256` and `old_body_sha256`, so the executor refuses if anything changed since.

All six earlier holds (02:43-03:19Z) are answered: proof pages now carry the per-step model tables, new titles went through council rounds, and PLAN.md exists for the qi-5 items.

## Verdicts

| Item | Decision | Reason | style-check (exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387 | post | Body = clean round-2 council text with PROOF_URL replaced by permalink 10f0c47d, whose page now has the per-step model table (the earlier hold). Title unchanged `[sec:low]`. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398 | post | New title (prefix dropped) is in prose rounds 2 and 3, round 3 clean; proof page 4c0ba0bc has the model table. Body = round-3 cut plus restorations of reviewed round-2 wording, all recorded in RESPONSES.md on aws2. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408 | post | Proof page 4f52c2c5 has the model table; new workaround claim (`denied by policy ...:2`) is in the logs. Body = clean round-2 cut plus one recorded restoration. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412 | post | Shortened title in rounds 2 and 3 (round 3 clean); the linked Salt doc section has the quoted sentence; proof page 79d7f338 has the model table. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320 | post | PLAN.md exists; round 4 (orchestrator grant) is clean on title and body, and both are byte for byte the round-4 artifacts. HW42's comments are reflected. | 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358 | post | PLAN.md exists; round 4 is clean; one cut reverted with both versions recorded. Tag gate: by the orchestrator's recorded decision (qi-5 lane prompt), #543 gets `[sec:low]` through its own rework, now running. The tags are already split today (#11358 `[bug:mid]`, #1032 `[sec:low]`). | 0 failures, 0 warnings |

Style-check output: lab host `R/POSTJUDGE-20261216-0441-6/style/<N>-style-check.txt`. There were no WARN lines, only `[low]` INFO prompts (S2 heavy subject, S3 passive, W7 "This"). I re-read each one: every case is the attacker subject the security grounds require, or a plain passive with an obvious actor.

## Notes for the orchestrator

1. #11398: the lab-host copy `COUNCIL/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11398-hold/round-3/RESPONSES.md` is older than the aws2 copy. It lacks the addendum that records three restorations (the boundary sentence that style-check required, the lead split, and the round-2 wording of the client-B clause). The aws2 copy (`/srv/lanes/council/...`) has them. ops sync should copy it over.
2. #11320 and #11358: the proof pages' model tables say "council rounds 1 to 3", but round 4 also ran, with the same critic model (GPT 6.3 Astra). No model is missing, only the round count; a tracker edit can fix it at the next docs pass.
3. #11358 and QubesOS/qubes-core-admin-client#543: after this edit, #543 (`[bug:mid]`) is the only one of the three out of step until lane RESUBMIT-V3-core-admin-client-2 queues its `[sec:low]` title. That item should be judged promptly.

## Who did each step (from transcripts and records)

| Step | 11387 | 11398 | 11408 | 11412 | 11320 | 11358 |
|---|---|---|---|---|---|---|
| finding | Gemini 4 Carbon | unknown | unknown (lane configured for Gemini 4 Carbon) | Gemini 4 Carbon | unknown | Claude Opus 5.5, Gemini 4 Neon |
| verification | Claude Opus 5.5 (12 and 16 Dec) | Gemini 4 Carbon; live traces re-checked by Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5, Gemini 4 Neon | Gemini 4 Neon, Claude Fable 5.2 (stock run) | Gemini 4 Neon/Carbon, Claude Fable 5.2, Claude Opus 5.5 |
| text (this edit) | Claude Opus 5.5 (prose_writer and lane qi-4) | same | same | same | Claude Opus 5.5 (prose_writer and lane qi-5) | same |
| council critic | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra, Gemini 4 Neon (plan round, after GPT failed) | GPT 6.3 Astra | GPT 6.3 Astra |
| kind judgement | GPT 6.3 Astra + Gemini 4 Neon fallback (sweep), Claude Opus 5.5 (XFAM) | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | GPT 6.3 Astra + Gemini 4 Neon (sweep), Claude Opus 5.5 (XFAM) |
| this judgement | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

Lane transcripts checked on aws2: RESUBMIT-V3-ISSUES-qi-4 (out.jsonl 220, attempt-1 305, attempt-2 43 assistant messages) and RESUBMIT-V3-ISSUES-qi-5 (out.jsonl 90, attempt-1 485, attempt-2 105, attempt-3 230). All are anthropic/claude-opus-5-5, with no Gemini span on any submitted file. Neither lane ran on lanes4 (lanes4 doesn't resolve from aws2 anyway).

No mail items in this batch. Nothing was created or removed under claimed/, held/ or done/.
