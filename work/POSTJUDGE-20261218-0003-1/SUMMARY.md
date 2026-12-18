# POSTJUDGE-20261218-0003-1

skills loaded: qubes-description-quality, qubes-code-quality, qubes-maintainer-review, qubes-submission-council (rules in context; style-check tool run) 2026-12-18T00:05Z

| item | decision | reason | style-check |
|---|---|---|---|
| PERF-QUBESD-STARTUP-reply-855 | hold | Body still has the literal `NEW_PR_URL`. The item names it only under "placeholders", and its "fill_links" is empty, so links_step.py never fills it and post_apply.py refuses it. Lane PERF-QUBESD-STARTUP-20261217 or the orchestrator sets `"fill_links": {"NEW_PR_URL": "PERF-QUBESD-STARTUP-pr"}` (#1046), then the item is re-judged. Every other check passed. | comment: 0 failures, 0 warnings (INFO W3 in the disclosure) |

## Notes for the re-judge
- Only one difference from the bytes judged here (sha256 9ccdc6ab...) is expected: NEW_PR_URL -> https://github.com/QubesOS/qubes-core-admin/pull/1046.
- The "about twice as fast" sort-key numbers are in the proof folder (review/round-1/PLAN.md, CONTEXT-plan.md), not in its README.
- "#855 changes that code" is posted on #855 itself, where "this PR" would read more naturally. It's optional; changing it needs another prose round.
- Ben's other request in the same comment (the device-cache PR against this repo) is PERF-855-BEN-qubespr, held for the signing step.

## Steps and models (from transcripts)
| step | model |
|---|---|
| findings, benchmarks, reply text (writer lane PERF-QUBESD-STARTUP-20261217, 825 assistant messages) | anthropic/claude-opus-5-5 |
| council round 1 cut and reader | openai/gpt-6.3-astra |
| this judgement (38 assistant messages at writing) | anthropic/claude-opus-5-5 |

No mail items were in this batch.
