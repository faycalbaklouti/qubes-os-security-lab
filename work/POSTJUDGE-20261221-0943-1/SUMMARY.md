# SUMMARY: POSTJUDGE-20261221-0943-1

Judge model: anthropic/claude-opus-5-5 (this session, no fallback). Verdict: JUDGE-QUEUE/verdicts/XEN-QI-32-edit.json.

| Item | Kind, target | Decision | Reason | Style check |
|---|---|---|---|---|
| XEN-QI-32-edit | issue-edit, QubesOS/qubes-issues#11369 (title unchanged, `[feat:low]`) | post | The body of our own open feature request now carries the bare-metal AMD Zen 5 lazy-FPU result and the measured eager-FPU cost. Every claim traces to the tracker proofs at 583df300 or to the repositories. Council round 1 was clean, and the live body still matches the one the edit was written against. | `--kind issue --repo QubesOS/qubes-issues --title "<live title>"`: 0 failures, 0 warnings, INFO only (style-check.txt) |

## Approved bytes and live state at the final read (2026-12-21T09:48Z)

- body.md sha256 1455b5420f5aebacf3261b2b9acb3aae855e4df2a34afacdbee2a7d8bbc89795 (equals the item's value, and equals the council cut-body.md minus the three reader-flagged sentences named in RESPONSES.md)
- live body sha256 72d1e5448ec847c8418b4c72f341a083096a523d9ca576e12902de4fc7fd35a3 (= CURRENT-BODY.md), title sha256 865f2d898453ace490fb7ff1a66ff58b86f18f5d46cba1c4a9b495209171370c, state open, updated_at 2026-12-17T20:13:03Z, 5 comments; latest comment by someone else: ryrona2, 2026-12-15T08:45:31Z

## Steps and models (from the transcripts)

| Step | Model | Source |
|---|---|---|
| AMD Zen 5 measurements, proof pages | anthropic/claude-opus-5-5 | HW-AMD1BM-20261217/out.jsonl, 1230/1230 assistant messages |
| Independent verification of the AMD finding and cost | ai-gateway/gemini/gemini-4-neon | HW-AMD1BM-20261217-ver/out.jsonl, 195/195 |
| Facts, kind and priority (21 Dec) | anthropic/claude-opus-5-5 | XEN-QI-PRIO-20261221/out.jsonl, 475/475 |
| Earlier tag verdict `tag: [feat:low]` (17 Dec) | ai-gateway/gemini/gemini-4-neon | PRIORITY-qubes-issues-11369-tag-20261217/VERDICT.md |
| Plan, hand edits, responses, queue item | anthropic/claude-opus-5-5 | XEN-QI-W-32/out.jsonl, 220/220 |
| Text draft | claude-opus-5-5 | /srv/prose-writer/XEN-QI-32-edit/MODEL.txt |
| Council round 1 (cut and reader) | openai/gpt-6.3-astra | COUNCIL/XEN-QI-32-edit/round-1 |
| This judgement | anthropic/claude-opus-5-5 | this session |

## Notes for the orchestrator (no effect on the verdict)

- Our 16 Dec comment (issuecomment-7783532668) still says the AMD cost of eager switching is "unmeasured", while the edited body gives the measured result. FACTS.md item 6 accepts this because the body carries the current state. A comment-edit would need its own item and council round.
- The visible length goes from 552 to 706 words. ryrona2 said on 15 Dec that the text was hard to follow. The new lead states the effect in three plain sentences, which helps, but any later rework should shorten the item instead of adding to it.
- council.py was not re-run; no round was missing.
