# POSTJUDGE-20261217-1646-1

skills loaded: qubes-description-quality style-check (tool run on the exact bytes); rules from AGENTS.md in context, 2026-12-17T16:50Z

| Item | Decision | Reason | Style check |
|---|---|---|---|
| EXP-U70-F01-ISSUE-WRITER-20261217 (new-issue, QubesOS/qubes-issues, [sec:low]) | hold | Template conflict. The item names "Minor bug report (Markdown template)", but check 12 and post_apply.py (lines 178-181) require "Bug report (Markdown template)" for every tag except [bug:low], so the executor would refuse the item. All other checks pass. The orchestrator must decide (Minor for sec:low, as #11413 did, with post_apply.py changed to match; or the writer lane switches the item to Bug report). Then re-judge with no text change. | issue: 0 FAIL, 1 WARN (S6 long sentence on the required one-sentence disclosure that names every model; accepted) |

Verdict: JUDGE-QUEUE/verdicts/EXP-U70-F01-ISSUE-WRITER-20261217.json. Approved-if-fixed bytes: body sha256 01ca41e2f94a26ebf39b4cf7259a5c5e54f1b74003a7a022f97d79be23b9481e (round-2 cut text plus the two PROOF_URL permalinks), title sha256 5fac0f14e42ab5f8dda16019afaf5225bf0fc57cad6fb5ad86d2975a7689152f.

Recommendation for the orchestrator: use the Minor template. Rule 7b maps ':low' to P: minor on qubes-issues, #11413 ([sec:low]) went out with P: minor, and the priority judge asked for it. Adjust qubes_issues_template() in post_apply.py for (sec, low), or, if the brief's check-12 mapping stands, have the writer lane set the item's template to Bug report.

## Steps and models (from transcripts on aws2; no lanes4 lane involved)

| Step | Lane | Model (assistant messages) |
|---|---|---|
| finding, harness, prototype, first run, its README | EXP-U70 | Claude Opus 5.5 (795/795) |
| independent verification | EXP-U70-ver | Gemini 4 Neon + Gemini 4 Carbon fallback (attempt-1: 210 Neon, 55 Carbon; final: 65 Neon); no Claude |
| README of the second run | EXP-U70-VER-README | Claude Opus 5.5 (120/120) |
| kind, priority, routing | PRIORITY-EXP-U70-F01-20261217 | Gemini 4 Neon (90/90) |
| duplicate check, plan, proof README, issue title and text | EXP-U70-F01-ISSUE-WRITER-20261217 | Claude Opus 5.5 (605/605) |
| council (plan critique; cut and reader passes) | COUNCIL/EXP-U70-F01-ISSUE-WRITER-20261217 | GPT 6.3 Astra |
| this judgement | POSTJUDGE-20261217-1646-1 | Claude Opus 5.5 |

The message counts above come from out.jsonl, so they are higher than the counts in the proof page's table, which counted differently. The model mix matches.

No mail items were in this batch.
