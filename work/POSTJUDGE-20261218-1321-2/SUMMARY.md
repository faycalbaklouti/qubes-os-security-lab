# POSTJUDGE-20261218-1321-2: summary

Judge model: anthropic/claude-opus-5-5 (all 47+ assistant messages of this session's transcript). Checked 2026-12-18T13:28:17Z.

| item | decision | reason | style-check (exact bytes) |
|---|---|---|---|
| PERF-QUBESD-START-MORE-netvmloop (new-pr, QubesOS/qubes-core-admin, "Check for netvm loops by walking up the netvm chain [perf:low]") | post | Answers ben-grande on #1046 (10:14Z) and #855 (10:19Z) asking for separate qubesd start speedups; tree 2b2ce247 is the clean round-3 shape-reviewed tree, every claim is on the published proof (tracker 7c3e0fff), no duplicate, upstream main still fb2b66d8 | pr-body: 0 failures, 1 warning; commit-msg x3: 0/0; shape: 0/0 |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-QUBESD-START-MORE-netvmloop.json (body sha256 c105c3bd..., head c1ae1db1, tree 2b2ce247).

## WARN answered

- S6 long_sentence on line 97: the required one-sentence disclosure `Written with AI assistance: ...`, in the form the rules ask for (naming the models that wrote and reviewed the code and text).

## Notes

- The approved body differs from the reviewed body (c8cfcdf9...) only by the published permalink in place of PROOF_URL (checked by putting PROOF_URL back: sha256 matches).
- The final body differs from the council cut text only by the restorations listed in RESPONSES-prose-r1.md (lead, walk direction, dropped #1047 sentence, KSM off, 4 running qubes, the one extra main failure, disclosure punctuation).
- The proof page has no "Models used for each step" section: models_step.py adds it only for RESUBMIT-V3 rework items. Its closing sentence names the model for each step, which matches the transcripts.
- The restart fold's rows are not stored literally on the proof page. Running the published method/summarize2.py on the published files prints them exactly (stock 2901 (2790-3293) 0.52-0.81, nv 2617 (2480-2804) 0.43-0.91).
- Non-blocking: the restart fold shows table-like command output in a text block. ben noted code-rendered tables in #1046's description, but here the main table is real markdown and the fold is verbatim output.
- Priority perf:low: so far judged only by Claude (writer lane and this judge). This is the lowest tag on a non-security item, so it can't overclaim.
- No mail items in this batch.

## Steps and models (from the transcripts)

| step | model |
|---|---|
| profile, duplicate check, plan, code, tests, commit messages, benchmarks, proof README (writer lane PERF-QUBESD-START-MORE-20261218 on aws2: 2045 + 57 assistant messages) | anthropic/claude-opus-5-5 |
| PR text (prose_writer.py WRITER-OUT) | claude-opus-5-5 |
| plan review, shape reviews rounds 2-3, cut and reader of the PR text (council SUMMARY "actual: gpt-6.3-astra") | openai/gpt-6.3-astra |
| this judgement, style-checks, reproduction of the restart fold from published files | anthropic/claude-opus-5-5 |

Style-check outputs: checks/style-pr-body.txt, checks/style-commits.txt, checks/style-shape.txt in this lane dir.
