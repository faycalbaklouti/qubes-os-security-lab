# POSTJUDGE-20261215-1350-1

One item judged: EXP-U51-01-FABLE-pr, a new PR to QubesOS/qubes-mgmt-salt-dom0-virtual-machines (main) that fixes QubesOS/qubes-issues#11416. Verdict: R/JUDGE-QUEUE/verdicts/EXP-U51-01-FABLE-pr.json.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| EXP-U51-01-FABLE-pr | post | Council round 6's clean body with only the proof permalinks and issue number filled in; bundle head 1b75990b has the shape-reviewed tree af8ca7f5 on current upstream main; all folded trace lines are verbatim in the published logs; no duplicate; nothing owed on #11416 or #101 | pr-body 0 FAIL / 1 WARN; commit-msg 0 / 0; shape 0 / 0 (tree af8ca7f5) |

The one WARN is S6 (long sentence) on the `Models used:` line. That line stays one line because the executors look for a line starting `Models used:`. The INFO prompts (W7, S3, S2) were re-read: each names its subject in the sentence before, so none needs a change. Outputs are in checks/style-pr-body.txt, checks/style-commit-msg.txt and checks/style-shape.txt.

Body sha256 720563d22424d566f008be1f4fc04194fd583bf24fdc3976a3a5adf96e9ebf28, bundle sha256 6ff339371611423d122d9ea1bac64dd4c9a9c992f12157703bfd605d9dd6c233, head 1b75990bbdc767e9c7b9eed73998c64f8f1c2bd5, tree af8ca7f581a7fdd41994033969cd7b267706592d.

Note for the executor: the commit is unsigned. post_apply.py signs it and must keep tree af8ca7f5.

## Steps and models (from the transcripts on aws2; lanes4 does not resolve from here)

| Step | Model | Evidence |
|---|---|---|
| Finding | Claude Opus 5.5 | EXP-U51/out.jsonl: 462 of 462 assistant messages anthropic/claude-opus-5-5 |
| Verification | Gemini 4 Neon; lab before/after proof by Claude Fable 5.2 | EXP-U51-ver/out.jsonl: 68 of 68 ai-gateway/gemini/gemini-4-neon; EXP-U51-01-FABLE attempts 1-2 |
| Patch | Claude Fable 5.2 | Both edits of qvm/template-gui.jinja (14 Dec 18:03 and 19:05 UTC) were made by claude-fable-5-2 |
| Commit message | Claude Fable 5.2, Claude Opus 5.5 | attempt-2 (Opus after 21:08 UTC), final run (Fixes line) |
| Text | Claude Fable 5.2, Claude Opus 5.5; Claude Fable 5.1 only pasted the proof permalinks into placeholders (attempt 6) | Writer lane attempts 1-9 and out.jsonl: only claude-fable-5-2, claude-fable-5-1 and claude-opus-5-5; no Gemini message |
| Review (council) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 | COUNCIL/EXP-U51-01-FABLE rounds 1-9 (shape round 3, prose round 6) |
| This judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5) | POSTJUDGE-20261215-1350-1/out.jsonl: every assistant message |

No mail item was assigned, council.py was not re-run, and no subagent was started. Nothing was posted, and nothing was created under claimed/, held/ or done/.
