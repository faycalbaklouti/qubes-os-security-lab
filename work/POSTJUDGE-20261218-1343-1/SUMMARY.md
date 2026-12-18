# POSTJUDGE-20261218-1343-1

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council (rules as in context) 2026-12-18T13:44Z

| item | decision | reason | style-check |
|---|---|---|---|
| PERF-QUBESD-START-MORE-entrypoints (new-pr, QubesOS/qubes-core-admin, "Read each entry point group once [perf:low]") | post | The hold fix did what the 13:27 verdict asked: the three summarize2.py tables are real Markdown tables, as ben-grande asked on #1046. Prose round 2 is clean, and the final body is the round-2 cut text with 4 cuts rejected, each with its reason. Code, bundle, tree af23c83d and title are unchanged from the shape-reviewed tree, base fb2b66d8 is still upstream main, and there is no newer maintainer comment. | pr-body 0 FAIL / 1 WARN (S6 on the fixed one-sentence disclosure); commit-msg x2 0/0; shape 0 FAIL / 6 WARN (size 61: twelve call sites each made one call shorter; same-stmt x4: the per-method generator pattern already on main; old-tests: the substitute helper now patches the cached reader). Full output: style-check-entrypoints.txt |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-QUBESD-START-MORE-entrypoints.json (body sha256 269a2755..., head af882cdb, tree af23c83d).

Notes on checks:
- Proof page (tracker 7c3e0fff): the Testing-table values are in the README. The fold values (dom0 load ranges, cache43/ep43 rows, counts) are printed exactly by the published method/summarize2.py run on the published results, the command the README names. I re-ran it to check.
- The sibling items in prejudge (sortkey, netvmloop-tables) were not assigned to this lane.

## Models per step (from transcripts)

| step | model |
|---|---|
| profile, plan, code, tests, commit messages, benchmarks, proof README | Claude Opus 5.5 (anthropic/claude-opus-5-5): aws2 out.jsonl 117, attempt-1 43, attempt-2 1227 assistant messages, all claude-opus-5-5 |
| PR text and hold-fix edits | Claude Opus 5.5 (same transcripts) |
| plan review, shape review, prose cut and reader (rounds 1 and 2), hold-fix plan review | GPT 6.3 Astra (openai/gpt-6.3-astra, per council records) |
| this judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5): this lane's out.jsonl, 44 assistant messages, all claude-opus-5-5 |

lanes4 doesn't resolve from aws2. None of this lane ran there, so no transcript is missing.
