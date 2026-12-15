# RESUBMIT-CODE-core-qrexec: summary

One PR was in scope, QubesOS/qubes-core-qrexec#263. Its code was written again, smaller: 44 added lines where the PR head has 79. The revision is queued for a judge as `RESUBMIT-CODE-core-qrexec-263`. This lane pushed and posted nothing.

Paths are relative to the lane dir on the lab host, `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec/`.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-core-qrexec#263](https://github.com/QubesOS/qubes-core-qrexec/pull/263) | rewrite (shrink). The fix stays in `AllowResolution.execute()`. One line now reads the name from the entry the branch already holds; the PR head added a local and a helper call. Two tests replace three. Reasons: `PR-263/DECISION.md` | before (`b545286`): `2 files changed, 79 insertions(+), 1 deletion(-)`. After (`f2ac6b7`): `2 files changed, 44 insertions(+), 1 deletion(-)`; `parser.py` +1 -1, tests +43 | `xvfb-run ./run-tests` in a Fedora 41 container: 404 passed on `main`, 406 with the commit. Vim and fuzz tests pass on both. black and pylint clean on both. The two new tests fail on `main` plus tests, pass with the commit, fail with the line reverted. CI image: policy tests 131 on `main`, 133 with the commit; the same 47 GTK prompt tests fail on both trees | bare-metal Qubes OS 4.3.2, three runs: official packages FAIL, packages built with the change PASS, official again FAIL. Twelve must-keep-working cases give the same result before and after. Folder: `proof-for-publish/QubesOS__qubes-core-qrexec__263/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-core-qrexec-263.json`, kind `pr-revision`, `not_before` empty |

## What the judge gets

| | |
|---|---|
| Commit | `f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1`, one commit on `main` `af105736920a03d5ad1baa4c0406c67578404d20`, unsigned, no trailers |
| Tree | `ce404c673990757b8aa7b1de00735face6451a8a` |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Bundle | `PR-263/qubes-core-qrexec-263-rev.bundle`, sha256 `cb9913159dab8ab24cb5e66da486fb73d87477bd39bea7ae855bc722c360e2e5`. Checked at 19:19 UTC in a fresh clone of `main`: it holds exactly this commit and tree |
| Steps | `PR-263/push.md` |
| Facts for the text | `PR-263/FACTS.md`. The PR body is not written here; the prose step writes it |
| Council | `COUNCIL/RESUBMIT-CODE-core-qrexec-263/` on the lab host, four rounds: plan (blocking, answered), patch (one blocking point, fixed in the commit message), patch (clean), shape on tree `ce404c67` (clean, three `ship` verdicts). Answers: `PR-263/round-1-RESPONSES.md` to `round-4-RESPONSES.md` |
| Checker | branch: 0 failures, 2 `test-copy` warnings, each with its sentence in `NOTES.md`. Commit message: 0 failures, 0 warnings. Run again at 19:27 UTC with the checker as reinstalled at 18:00 UTC; the output equals `PR-263/style-shape.txt` and `PR-263/style-commit-msg.txt` |
| Thread | read anonymously at 19:22 UTC on 14 Dec (`PR-263/live6/`): open, head `b545286f`, `main` unchanged, assigned to marmarek, no review and no comment by a person. So `not_before` is empty |

## Proof folder to publish

`proof-for-publish/QubesOS__qubes-core-qrexec__263/`, 85 files, to be published as `proofs/QubesOS__qubes-core-qrexec__263/`. It has to sit beside the first commit's record, `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/`, because its page links that one. The copy on the lab host and the local one have the same manifest hash (`ce96482a08be76a9...`). Claude Fable 5.2 wrote the README. `style-check --kind issue` on it: 0 failures, 0 warnings (`PR-263/style-proof-readme.txt`).

## Limits

- `main` (4.4) has the unit tests and lint only. The live runs used the same change on 4.3.15, because the test system runs Qubes OS 4.3.2 and no 4.4 system was available. This is the scope of the proof the PR already claimed.
- For the orchestrator: an R4.4 development lab image exists on aws4 since 14 Dec (lane EXP-U34). The first attempt asked for capacity for a private lab at 14:07, 14:32, 15:12 and 15:42 UTC and got `CAPACITY WAIT` each time, so none was started. At 19:33 UTC aws4 answered `CAPACITY OK`. A live run of the PR tree there is possible now. It is not part of this lane's result and would be its own lane.
- The run across two systems over SSH was done for the PR's first commit and was not repeated for this one.
- Debian-based relay qubes and a GuiVM other than dom0 were not tested.

## Duplicate check

This item revises our own open PR and opens nothing new. Our earlier records for it: the tracker's `docs/submissions.md` row for the PR, `JUDGE-QUEUE/done/ADV20-REMOTEVM-10914-pr.md` (the post of the PR), and the body edit `TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263`, which the orchestrator holds and which the new body replaces. No other PR in the repository touches this code (`PR-263/live6/search_*.json`).

## Model record

The spans come from the three session transcripts on aws2 (`notes/session_models.py`), one model per assistant message.

| Attempt and span (UTC, 14 Dec) | Model | Messages | What it wrote |
|---|---|---|---|
| First, 13:47 to 16:07 | Claude Fable 5.2 (`anthropic/claude-fable-5-2`) | 235, 3 of them provider errors | the decision and plan, the commit `f2ac6b7`, the same change for 4.3 (`75ebe5b`), the commit message, the council answers, every test and live run, the cleanup of the test machine, the proof page and its assembly script, the lane notes |
| First, 16:09 to 16:14 | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) | 10 | `CREDIT-BLIP-HANDOFF.md`, an interim `SUMMARY.md` and `STATUS`. It also ran the checker and the unchanged assembly script and copied files to the lab host. Cause: Anthropic answered "credit balance is too low" at 16:08, and the retry engine moved the session |
| Second, 16:16 to 18:44 | Claude Fable 5.2: 132 messages direct, 11 through the gateway route `ai-gateway-anthropic` | 143, 38 of them provider errors | `PR-263/FACTS.md`, `PR-263/push.md`, the bundle, `TRACKER-NOTES.md`, edits to the proof page, the proof folder assembled again and copied to the lab host, the notes on the second attempt. It ended on provider timeouts before the queue item |
| Third, from 19:12 | Claude Fable 5.2 (`anthropic/claude-fable-5-2`) | 33 up to 19:29, all on this model | this file, the queue item, the notes on the third attempt, `STATUS`; the edits listed below |

Council critics, twelve sessions, each only on its own model (`notes/critic_models.py`; messages in rounds 1 to 4):

| Critic | Round 1 plan | Round 2 patch | Round 3 patch | Round 4 shape |
|---|---|---|---|---|
| GPT 6.3 Astra (`openai/gpt-6.3-astra`) | 113 | 17 | 17 | 14 |
| Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) | 17 | 15 | 17 | 17 |
| Claude Opus 5.5 (`anthropic/claude-opus-5-5`) | 25 | 13 | 6 | 9 |

The code is by Claude Fable 5.2, so GPT 6.3 Astra and Gemini 4 Neon are the shape reviews from other model families.

For the `Models used:` line of the PR text, see the table at the end of `PR-263/FACTS.md`. The finding step is Gemini 4 Carbon, from the attribution record `RESUBMIT-ATTRIB/attribution.json`; the issue itself was reported by marmarek.

## What was redone after the Gemini span

The first attempt's transcript shows every file the ten Gemini turns wrote. Each one is listed here with what replaced it.

| File | In the Gemini span (16:09 to 16:14) | Now |
|---|---|---|
| `SUMMARY.md` | interim version by Gemini | written again by Claude Fable 5.2 in the third attempt (this file) |
| `STATUS` | `blocked: ...` by Gemini | `done`, by Claude Fable 5.2, written last |
| `CREDIT-BLIP-HANDOFF.md` | written by Gemini | kept unchanged as the record of that span. It is an internal note and no text of it is reused. Its claims were checked again from the files and transcripts (`NOTES.md`) |
| `proof-for-publish/QubesOS__qubes-core-qrexec__263/` | assembled by Gemini with Fable's unchanged script | assembled again in a Claude Fable 5.2 session and replaced on the lab host at 17:51 |
| `PR-263/FACTS.md` | not written | by Claude Fable 5.2 at 18:02; thread times updated at 19:28 |
| `PR-263/push.md` | not written | by Claude Fable 5.2 at 18:05; thread times and one sentence updated at 19:28 |
| `PR-263/qubes-core-qrexec-263-rev.bundle` | not built | built by Claude Fable 5.2 at 18:03; checked again at 19:19, tree `ce404c67` |
| `JUDGE-QUEUE/items/RESUBMIT-CODE-core-qrexec-263.json` | not written | by Claude Fable 5.2 in the third attempt |
| `NOTES.md` | not touched | by Claude Fable 5.2 in all three attempts |

Edits of the third attempt to files of the second: the thread times in `PR-263/FACTS.md` and `PR-263/push.md` (17:54 became 19:22), and one sentence each in `PR-263/push.md` and `PR-263/DECISION.md` that named the 24-hour wait. That wait was dropped on 14 Dec (code skill C6.2 and the queue README, both as reinstalled after the second attempt had read them). The two notes in `TRACKER-NOTES.md` were written again with the same facts, because the checker gave 12 warnings on their sentences.

## Tracker notes, not queued

`TRACKER-NOTES.md` has two things seen on the way that are not part of the fix: a socket test of the C agent that can fail with `BrokenPipeError`, and a warning that says "RemoveVM". Neither has a security impact and nobody has reported them, so no PR or issue is prepared. The same file has two notes for the orchestrator about the shared bare-metal test machine.

## Cleanup

- Bare-metal test machine, checked at 19:27 UTC: no qube, policy file or service file of this lane; official `qubes-core-qrexec` 4.3.15-1 installed; `rpm -V` exit 0; no lock held by this lane. The test RPMs were removed there; the kit and the logs stay.
- aws2: this lane's four container images and its copy of the checker's Python environment were removed. No process, container or council run of this lane is left. No VM was started on aws3 or aws4.
