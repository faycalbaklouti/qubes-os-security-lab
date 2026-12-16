# POSTJUDGE-20261216-0241-1

Judge: Claude Opus 5.5 (this session's transcript: 79+ assistant messages, all anthropic/claude-opus-5-5). skills loaded: qubes-submission-council, qubes-description-quality (style-check), clear-human-communication, AGENTS rules in context, 2026-12-16T02:51:16Z. Final live read of all four issues 2026-12-16T02:49Z (anonymous API, 9 calls used); snapshot taken_at 2026-12-16T01:58:57Z.

All four items are held. The bodies are good and three of them are accurate. The record around them isn't complete: no item has a PLAN.md, none of the new titles went through a council round, and the linked proof pages list the models for the PR work, not for these issue texts. Two items also have content problems.

| item | decision | reason | style-check (my run, exact bytes) |
|---|---|---|---|
| RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318 | hold | The new title and lead say "Disposables", but only a named disposable was shown (the old title said "named disposables"). I'd set [sec:mid] (opt-in, uncommon setup), shared with qubes-core-admin#1000. Plus the common gaps. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319 | hold | Common gaps only. The body is accurate, every number is on the proof page, and [sec:mid] agrees. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350 | hold | The R4.2 image 4.2.0-202309141139 and "all 8 published RPMs for R4.2, R4.3 and devel" are not in the proof folder at a18ea573. Plus the common gaps. | 0 FAIL, 0 WARN |
| RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351 | hold | Common gaps only. The body is accurate, the workaround was checked in qvm_start_daemon.py, and [sec:high] agrees. | 0 FAIL, 1 WARN (W11, step 3: the three protocol message names are what a tester must send, so they stay) |

Common gaps (lane RESUBMIT-V3-ISSUES-qi-1 fixes them; a Claude proof writer does the proof pages):
1. Write PLAN.md for each item (options, trade-offs, the maintainers' preferred one) and run one council round that includes the new title. Sibling judges held the qi-4 items for the missing title round too.
2. Add a per-step model list for the issue text to the linked proof page (finding, verification, text by Claude Opus 5.5 through prose_writer.py, cut-only rounds by GPT 6.3 Astra), then point the body at the new permalink. Today the pages say "text by Claude Fable 5.2", which describes the PR text. The 11318 page names the finder only vaguely, and the 11350 page names no finder.

What passed on every item: our own open issue with no duplicate item open (the older RESUBMIT-ISSUES items are held for good, SEC-KIND-SWEEP-11350 is done); nobody quoted the bodies; security grounds in the Brief summary; the six template headings; a true disclosure sentence at the end; the body equal to the last clean round's cut text plus only the restorations quoted in RESPONSES.md (diffs checked); the last council critic from another family (GPT 6.3 Astra, author Opus 5.5).

Second family: I took the finding and verification models from the item models fields and the proof pages. I didn't re-read the finding lanes' transcripts (Dec 2-9 lanes).

## Models, from the transcripts

| step | model |
|---|---|
| finding (11318, 11319, 11351) | Gemini 4 Carbon (item records); 11350 unknown |
| verification | Claude Opus 5.5 and Claude Fable 5.2 (proof pages); Kimi K3 on the first 11318/11319 runs |
| issue text, fact sheets, restorations | Claude Opus 5.5 (writer lane attempt-1/out.jsonl: 256 assistant messages, all claude-opus-5-5, through the anthropic and ai-gateway-anthropic routes) |
| council cut and reader rounds | GPT 6.3 Astra |
| this judgement | Claude Opus 5.5 |

Verdicts: JUDGE-QUEUE/verdicts/<id>.json (written to a temp file, then renamed). Style-check outputs: style-<N>.txt in this folder. I left nothing under claimed/, held/ or done/.
