# POSTJUDGE-20261221-0927-1 summary

| item | decision | reason | style-check |
|---|---|---|---|
| XEN-QI-5-05-issue | hold | The Brief summary claims a live crash of the shipped hypervisor, but the body has no fold with the observed trace (D3.7, AGENTS.md 6a), the same gap that held XEN-QI-4-issue. Lane XEN-QI-W-5-05 (Claude writer) adds one short fold of the decisive lines from `05-shipped-build.log` and `05-test-build-all-seven.log`, quoted in the verdict, then runs council round 2 and requeues. The orchestrator must first let it read those two logs or add their lines to its fact sheet, because its brief limits it to FACTS.md. | 0 FAIL, 2 WARN (`style-check.txt`) |

Verdict: `JUDGE-QUEUE/verdicts/XEN-QI-5-05-issue.json`, written at 2026-12-21T09:38:20Z through a temp file and rename. It covers body.md sha256 a13f0495..., title.txt sha256 288875f1..., and template Minor bug report.

## Checks that passed

The kind, fields and template are right. There's no duplicate: submissions.md, the queue dirs, the snapshot and two anonymous qubes-issues searches at the final read found none. The user's 21 Dec request covers filing this non-security item. The title is byte for byte the clean round-1 cut. The body is the cut text with one sentence restored word for word from the round-1 input, as RESPONSES.md answers. The writer transcript is Opus 5.5 only. Gemini and Claude lanes both worked on the finding, and Opus confirmed it on the shipped build. `bug:low` agrees with my own judgement (host DoS only, after a QEMU compromise that wasn't shown, plus an unusual device mix). Every claim is on the proof page at 583df300 or matches qubes-vmm-xen `release4.3` 60777e8 (4.19.6 rel 9, no patch touches `vmsi.c`) and `main` 9b0525d (4.22.0-1).

## Style-check warnings

- W11 on the Steps to reproduce sentence: the script names are the commands a reader runs, and they can't be put in words.
- S6 on the disclosure: the rule makes it one sentence.

## Models per step (from the transcripts)

| step | model |
|---|---|
| this judgement: reads, checks, verdict, this summary | anthropic/claude-opus-5-5. The first attempt of this turn was declined and the refusal fallback reran it on the same model. All assistant messages in /srv/lanes/POSTJUDGE-20261221-0927-1/out.jsonl on aws2 are claude-opus-5-5. |
| writer lane XEN-QI-W-5-05 (plan, draft, edits, queue item) | anthropic/claude-opus-5-5, the only model in /srv/lanes/XEN-QI-W-5-05/out.jsonl on aws2 |
| council round 1 (cut and reader) | openai/gpt-6.3-astra, from the council record |
| priority judge XEN-QI-PRIO-20261221 | anthropic/claude-opus-5-5, from its SUMMARY.md |
| finding and runs | taken from the proof page's list: Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5 and Claude Fable 5.2 on the source builds, Claude Opus 5.5 on the shipped hypervisor |

Nothing was posted, edited, claimed or queued. No council round was run and no subagent was started.
