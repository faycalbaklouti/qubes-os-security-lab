# POSTJUDGE-20261221-1140-1

| item | decision | reason | style-check |
|---|---|---|---|
| XEN-QI-5-03-issue | post | The earlier hold's only gap (no trace fold) is fixed as granted; fold lines byte-identical to the proof logs at 583df300, hold-fix council clean on the exact bytes, no duplicate (our #11436 is a different bug), bug:low with the Minor bug report template. | issue: 0 FAIL, 2 WARN |

WARN answers: W11 is the Steps sentence that has to name the proof's scripts so a reader can reproduce; S6 is the one-sentence AI disclosure that the rules require in that form.

## Models per step (from transcripts)

| step | model |
|---|---|
| finding, source-build runs | Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2 (proof page) |
| shipped-hypervisor runs, proof scripts | Claude Opus 5.5 (proof page) |
| issue text, hold-fix fold, RESPONSES.md | anthropic/claude-opus-5-5 (XEN-QI-W-5-03 transcripts: 582 of 582 messages) |
| council critic and reader, 4 rounds | openai/gpt-6.3-astra |
| this judgement | Claude Opus 5.5 (56 messages on anthropic/claude-opus-5-5, 3 on ai-gateway-anthropic/claude-opus-5-5) |

Session note: the first attempt stalled on provider 404 errors and was restarted; all checks were re-run in the second session before the verdict.
