# POSTJUDGE-20261218-0320-1

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication (qubes-maintainer-review and qubes-code-quality listed; the item is an issue edit with no code) 2026-12-18T03:25:38Z

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-HEADS-2280-20261218-heads-2280 (issue-edit, linuxboot/heads#2280, [sec:high]) | post | The round-3 council body, byte for byte apart from the pipeline's proof-permalink swap 60b85d4f->e6fbc4c2 (checked by hash). The four grounds are in paragraph 1, the disclosure is the one-sentence form, the proof page at e6fbc4c carries the per-step model table, and the live body and title still match the item's old hashes. #2280 has no comments, and #2295 (tlaurion, open draft) has only bot comments. | `--kind issue --repo linuxboot/heads`: 0 FAIL, 11 WARN (style-check.txt). 10 WARN (S11 x2, W11 x8) fall on lines kept byte for byte from the live body, which the orchestrator decision keeps unchanged because #2295 works from them. The 1 WARN S6 is on the one-sentence disclosure, whose form the rule requires. |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-HEADS-2280-20261218-heads-2280.json (body sha256 f68d11c1..., old body 5465d2c6..., old title c5c0f01b..., last other activity 2026-12-15T14:59:46Z, which is tlaurion's reference events; #2280 has no human comments or reviews).

## Steps and models (from transcripts)

| step | model | source |
|---|---|---|
| new lead, pointer, disclosure (this edit) | Claude Opus 5.5 | /srv/lanes/RESUBMIT-V3-HEADS-2280-20261218/out.jsonl on aws2: 290 assistant messages, all anthropic/claude-opus-5-5; writer.log model=claude-opus-5-5 |
| council: plan round 1, prose rounds 2 and 3 | GPT 6.3 Astra | COUNCIL/RESUBMIT-V3-HEADS-2280-20261218-heads-2280/round-*/openai_gpt-6.3-astra.md |
| untouched text (12 Dec) | Gemini 4 Carbon, Kimi K3.1 Pro, Claude Opus 5.5 | item models field, attribution-v1.json; settled by ORCHESTRATOR-DECISIONS.md (2026-12-18T03:22Z) |
| verification (QEMU, 12 Dec) | Gemini 4 Carbon, Gemini 4 Neon, Claude Opus 5.5 (B2D); Claude Opus 5.5 (TR-issues) | item models field, proof page table |
| finding, RFC patches | unknown (no record) | attribution-v1.json; R/RESUBMIT-ATTRIB/attribution.json does not exist |
| this judgement | Claude Opus 5.5 | this lane's out.jsonl: every assistant message anthropic/claude-opus-5-5 |

Notes: lanes4 doesn't resolve from aws2, but the writer lane ran on aws2 and its transcript is complete there. Anonymous API reads: 6 calls, quota 45 left at the read. No mail items were in this batch.
