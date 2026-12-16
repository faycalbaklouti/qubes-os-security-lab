# PREJUDGE-20261216-0606-5: summary

skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality (with the repository guides), clear-human-communication 2026-12-16T06:11Z

Four rework items judged on 16 Dec 2026, 06:10-06:28Z. I wrote none of these patches or texts and changed none of them. I didn't run council.py, start subagents, push, post or create anything under claimed/, held/ or done/. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, and the saved style-check output is in `checks/` in this folder.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 (qubes-mgmt-salt-dom0-virtual-machines#102, pr-keep) | post | Code and commit unchanged: a Fable 5.2 patch, with shape round 2 `ship` on tree af8ca7f5, which is the live head tree. The body is the round-4 cut text (round 4 granted by the orchestrator in GRANT-ROUND-4) with one recorded restoration. The publisher changed the proof permalinks 9bd0b3a8 -> e6bda377 (only the model table was added), and undoing that change gives the queued hash dbc0c5c4. | pr-body 0 FAIL 0 WARN; commit-msg 0/0; shape 0/0, tree af8ca7f5 |
| RESUBMIT-V3-video-companion-PR-48 (qubes-video-companion#48, pr-revision) | post | The line was written again by Claude Opus 5.5 (transcript edit), giving tree 2f7bda2e, which equals shape round 3 `ship` and the PR head tree. The new commit message drops the false unit-test claim. The body is the cut text with one recorded restoration plus the e6bda377 permalink. | pr-body 0/0; commit-msg 0 FAIL 1 WARN; shape 0/0, tree 2f7bda2e |
| RESUBMIT-V3-windows-utils-PR-11 (qubes-windows-utils#11, pr-revision) | post | The earlier hold (missing round-3 RESPONSES.md) is fixed, and nothing else changed. Tree be4cfa3e equals shape round 3 `ship` and differs from the tested tree c57ef1d9 only in two comments. The body is 08c19252 and links proof 590a2b0f. Push before or together with QubesOS/qubes-core-agent-windows#19, whose check must compare trees. | pr-body 0 FAIL 3 WARN; commit-msg 0 FAIL 1 WARN; shape 0 FAIL 6 WARN, tree be4cfa3e |
| REV-193-MARMAREK-A2-revision (qubes-gui-daemon#193, pr-revision) | hold | The code answers marmarek's review comment 4928925920 and passes every code check. But COUNCIL/REV-193-MARMAREK-A2-code/round-1 and COUNCIL/REV-193-MARMAREK-A2-body-r3/round-1 have no RESPONSES.md, and the body's three edits against the cut text are recorded only in NOTES.md. The body also links the proof and both screenshots at blob/main and raw/main, not at the published 8abb59f5 commit. Lane REV-193-MARMAREK-A2: add both RESPONSES.md files and pin the three links to 8abb59f5, changing nothing else. | pr-body 0 FAIL 1 WARN; commit-msg 0/0; shape (--last-review 2026-12-15T11:53:17Z) 0/0, tree acc76afa |

## Answers to every WARN

- PR-48 commit-msg, `prefix: 'webcam:'`: marmarek uses this prefix on the same file (69a1bcb "webcam: ignore fractional FPS", ce725b8).
- PR-11 pr-body, `lead` (first sentence names `qrexec_trigger`): the clause states the problem (any local account can connect), and the pipe name is the one this repository's maintainers know.
- PR-11 pr-body, `T6 "This PR"`: "This PR alone changes no behaviour" tells the reviewer the library change does nothing without core-agent-windows#19. That fact affects the merge decision.
- PR-11 pr-body, `S6` and REV-193 pr-body, `S6`: both are the one required `Written with AI assistance: ...` sentence.
- PR-11 commit-msg, `prefix: 'pipe-server:'`: the repository guide (section Commits, line 46) lists `pipe-server:` among its prefixes.
- PR-11 shape, `size 45`: a new exported function needs its declaration and comment, the accessor in the file's idiom, the capture, the field and the release (DECISION.md); none of them can go.
- PR-11 shape, `prod-copy` header/source: the declaration and the definition of the same function.
- PR-11 shape, `prod-copy` 861-866/822 and both `same-stmt`: the file's per-client accessor idiom, shared with QpsGetClientData() and QpsSetClientData(). A shared helper would be new machinery (C3.2).

## Final live read

At 06:24Z, git ls-remote showed every head and main unchanged: 102 0fa1b879, 48 63d4b5b8, 11 69793a08, 193 63761e0a. The public PR pages show no comment by anyone else. GITHUB-SNAPSHOT at 06:16:18Z has unchanged updatedAt for all four, and its latest activity on #193 is still marmarek's review of 2026-12-15T11:53:17Z. Missing: the anonymous API read of comments, reviews and review comments at 06:24Z failed on the shared rate limit (0 of 60). Per the brief I didn't retry, so reviews after 06:16Z are covered only by the PR pages and ls-remote.

## Follow-ups for the orchestrator (not part of any verdict)

- The tracker page proofs/QubesOS__qubes-video-companion__48/README.md says the release4.3 sender "logs nothing useful". The stock source prints the unsupported-port message (the stock run's journal `tail -2` only caught later Gdk lines). The PR body is right; the page wording is off.
- The proofs/QubesOS__qubes-gui-daemon__193-r3 page has the per-step `Models used:` line but no pipeline table (models_step.py didn't add one in e6bda377).
- When REV-193-MARMAREK-A2-revision is re-queued, the held reply REV-193-MARMAREK-A2-reply still waits for the push, as before.

## Model record

| Step | Model |
|---|---|
| Every step of this judge lane (reads, transcript checks, style-check runs, verdicts, this summary) | Claude Opus 5.5 (anthropic/claude-opus-5-5), from this session's transcript: models: [(('anthropic', 'claude-opus-5-5'), 35, 1797401409299, 1797402458368)] |

No refusal-fallback model answered in this session.
