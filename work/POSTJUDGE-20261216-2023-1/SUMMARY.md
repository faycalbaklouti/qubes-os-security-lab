# POSTJUDGE-20261216-2023-1: summary

Judge: Claude Opus 5.5 (all assistant messages in this session's transcript are claude-opus-5-5). I wrote none of the judged code or text.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| EXP-U33-F01-issue | hold | The body still has the literal placeholder `UPSTREAM_ARCHIVE_URL`. The upstream mail went out at 20:14Z and is archived at https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html. EXP-U33-F01-FABLE or the publisher step must put that link in, update the item's sha256 and requeue. Every other check passed. | `--kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"`: 0 failures, 0 warnings |

Verdict file: `JUDGE-QUEUE/verdicts/EXP-U33-F01-issue.json` (body sha256 e9b11ab3267fcf567b55ed07e0b59bef08132f979b1f06a2f7706d5818354e3d). The lane's SUMMARY.md says "the judge replaces UPSTREAM_ARCHIVE_URL". Judges don't edit bodies, so this step has to move to the writer lane or the publisher. The style checker doesn't flag that token, so it may be worth adding to its placeholder list.

No mail item was assigned. EXP-U33-F01-mail already has a send verdict from the mail judge and was sent.

## Steps and models (from transcripts on aws2)

| Step | Lane | Models (assistant messages) |
|---|---|---|
| Finding | EXP-U33 | Gemini 4 Neon (869), Gemini 4 Carbon (333), Claude Fable 5.2 (108), Claude Opus 5.5 (213) |
| Verification | EXP-U33-ver | Claude Opus 5.5 (270), Gemini 4 Neon (240) |
| Cross-family review | EXP-U33-XFAM | Claude Opus 5.5 (156) |
| Reference change, test runs, first drafts | EXP-U33-F01-FABLE attempts 1-5 | Claude Fable 5.2 (1320), Claude Opus 5.5 (423), GPT 6.3 Astra (306, status checks) |
| Text revisions, final rounds, queuing | EXP-U33-F01-FABLE attempts 6-11 and current | Claude Opus 5.5 (1383), GPT 6.3 Astra (75); Claude Fable 5.1 (186, provider errors only) |
| Council critics | COUNCIL/EXP-U33-F01-issue rounds 1-6 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (round 6: GPT 6.3 Astra) |
| This judgement | POSTJUDGE-20261216-2023-1 | Claude Opus 5.5 |
