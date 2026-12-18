# POSTJUDGE-20261218-0015-1

skills loaded: qubes-description-quality, qubes-code-quality, qubes-maintainer-review, qubes-submission-council (rules in context; style-check tool run) 2026-12-18T00:18:01Z

| item | decision | reason | style-check |
|---|---|---|---|
| PERF-QUBESD-STARTUP-reply-855 | post | This answers ben-grande's 17 Dec request on QubesOS/qubes-core-admin#855. The body is the clean round-1 council text with #1046 and the proof permalink filled in (restored sha256 1a66674c = council final). Every claim is on the proof page or in its linked review/ folder. Nothing on #855 is newer than ben's 10:14:08Z comment. The earlier hold (unfilled NEW_PR_URL) is fixed. | comment: 0 failures, 0 warnings (INFO W3 in the disclosure) |

## Notes
- The sort-key claim ("about twice as fast") is backed by review/round-1/CONTEXT-plan.md line 149 (54.5 -> 31-32 us, 116 qubes), not by the README itself. The README points to review/ (line 211). About 1.7x is fine as "about twice".
- No mail items were in this batch.

## Steps and models (from transcripts)
| step | model |
|---|---|
| findings, benchmarks, reply text (writer lane PERF-QUBESD-STARTUP-20261217 on aws2, 825 assistant messages) | anthropic/claude-opus-5-5 |
| council round 1 cut and reader | openai/gpt-6.3-astra |
| this judgement (this lane's transcript) | anthropic/claude-opus-5-5 |
