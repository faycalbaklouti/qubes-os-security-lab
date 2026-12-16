

## Disclosure hold fix, 16 Dec 2026 (2026-12-16T18:08:47Z, session 01a27ff6, Claude Opus 5.5)

The pre-judge held REV-193-MARMAREK-A2-revision-icccm because style-check --kind pr-body FAILed on the body's closing sentence: on a PR it has to name the models that wrote and reviewed the code and the text. Only that sentence changed. It now names, from the r4 proof page's per-step list: Gemini 4 Carbon (finding), Claude Opus 5.5 (first commit, earlier tests), Claude Fable 5.1 (the other two commits and the final tests, and running them), Claude Fable 5.1 and Claude Opus 5.5 (text, drafted and revised), GPT 6.3 Astra (plan, patch and text reviews), Gemini 4 Neon (final-tree review), and "nothing was checked by hand".

- Plan: PLAN-disclosure-icccm.md, council REV-193-MARMAREK-A2-icccm-disclosure. Rounds 1-2 were blocking and answered: the review and test-running credits were fixed, the 70.8% claim was shown in the linked logs/run-1.log, and points outside the hold went to the orchestrator. Round 3 was clean. RESPONSES.md in each round.
- Prose: REV-193-MARMAREK-A2-icccm-body round 3 (cut-only, reader test, with the title) was clean with 0 open reader points. The body cuts were not taken (outside the hold). The title cut was not taken because it changes the meaning. RESPONSES.md.
- style-check --kind pr-body: 0 FAIL, 7 WARN. Six are S6 on the one-sentence disclosure, one is S6 on line 1, unchanged.
- Queue item updated in place at 18:08:24Z. body-icccm.md sha256 is 1d33a889... Tree 04b30a80, commits, bundle, commit messages, patch, title, proof page and the reply item are unchanged (hashes checked). The thread had no comment newer than 4946180773 and the PR head was still e8336df4 when I checked.
- Open for the orchestrator (in the item's notes): line 1's trial counts and the trace folds' missing commands, raised by the plan reviewer. The round-3 cutter's shorter body sentences.
- Files rewritten this session: body-icccm.md (last line only), PLAN-disclosure-icccm.md, the RESPONSES.md files named above, the queue item. Backups: tmp/body-icccm.before-disclosure-*.md, tmp-revision-icccm-item-before-disclosure-*.json.
