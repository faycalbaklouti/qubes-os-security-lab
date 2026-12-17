# RETITLE-11369-20261217

skills loaded: qubes-submission-council, qubes-description-quality 2026-12-17T19:50Z

## Result
This answers the pre-judge hold (no council record) and the orchestrator's 19:43Z decision (no waiver). The queue item `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RETITLE-11369-20261217.json` was updated in place at 20:03:56Z, after the hold. It is still a title-only `issue-edit` on QubesOS/qubes-issues#11369:

| | title |
|---|---|
| live, re-read 2026-12-17 ~20:03Z | Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid] |
| queued | Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low] |

The title and body bytes are the same as before the hold: title file sha256 `865f2d89...`, body file sha256 `72d1e544...` (4422 bytes, equal to the live body). The live labels are still C: Xen, security and P: default, and updated_at is still 2026-12-16T19:46:16Z.

## Council
- PLAN.md: `/srv/qubes-lab/runs/completion-20261212/RETITLE-11369-20261217/PLAN.md` (the options, their trade-offs and the maintainers' preference, with the choice `[feat:low]` taken from VERDICT.md).
- Round 1, plan: GPT 6.3 Astra raised 1 blocking point. The plan argued against `sec` with a cooperative-channel argument, but the test's observer was passive. I fixed it by arguing from the demonstrated effect: only an activity bit leaked, and no register contents or secrets were recovered. The item notes now say the same.
- Round 2, prose: TITLES.md and PLAN.md were checked. The one reader point was that the bare titles don't say why the tag changes. I fixed it with a two-sentence lead marked "for the judge, not posted".
- Round 3, prose: **RESULT: clean**. The new title is the same bytes in all three rounds.
- Records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RETITLE-11369-20261217/round-{1,2,3}/` (SUMMARY.md and RESPONSES.md in each), copied into the item's `council` key.
- style-check `--kind issue` with the new title on the unchanged body: 0 failures, 0 warnings. It printed only INFO lines about the existing body, which this item doesn't change.

## Left for the orchestrator
The executor `post_apply.py` sends the body file along with the title. The body is hash-guarded, but a concurrent body edit made between the check and the PATCH would be overwritten. Only an executor that sends `title` alone closes that gap. This is in the item notes.

## Models
| step | model |
|---|---|
| kind and priority judgement | Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon, xhigh; judge lane) |
| PLAN.md, TITLES.md, RESPONSES.md, queue item update, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5; every assistant message in this lane, no refusal fallback) |
| council critique, rounds 1-3 | GPT 6.3 Astra (openai/gpt-6.3-astra; actual gpt-6.3-astra each round) |
