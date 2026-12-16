# QubesOS/qubes-core-qrexec#257: decision

Decision: **keep the code, split the commit, drop the tool trailer; narrow the help text.** Decided on 16 Dec 2026 by this lane (RESUBMIT-V3-core-qrexec-2), running on Claude Opus 5.5. A withdrawal recommendation is recorded for the orchestrator (below).

## State read

Open, head `3f4e0451` on `662cbf08` (one CI-only commit behind `main`), mergeable. Label `Low priority`, set by a maintainer. No review, no comment by a person (Codecov only). No linked issue.

## Why keep the code

The retry sits in `handle_data_client()`, the only place that creates the client's data vchan; it reuses `VCHAN_BUFFER_SIZE`; calls without `--buffer-size` are unchanged; the three tests are in the existing `TestClientVm` fixtures. The patch was written by Claude Opus 5.5 (OpenCode session ses_db22eea24ffehu7pH2980DG7r1, 7 Dec, RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB from the 8 Dec backup store). The retry code is kept byte for byte.

## What changed

- The commit carried `Co-authored-by: sisyphus-dev-ai` (forbidden since 14 Dec) and mixed the tests into the fix. Now: `e6f803e6` the retry with its usage line and manpage, `70eace14` the tests (message rewritten here: which two tests fail without the retry).
- Shape round 2 (GPT 6.3 Astra) said shrink: the usage line and manpage promised the fallback for any failed allocation, but the code retries only sizes larger than the default. Both texts now say so, and the Xen aside in the manpage is gone. These two text lines are written in this session.
- Diff against `662cbf08`: posted head `4 files changed, 67 insertions(+), 3 deletions(-)`; revision `4 files changed, 66 insertions(+), 3 deletions(-)`. Final tree `babe5c6d45d63e1a950276f4ec50e68e9b0b4131`; shape round 3 said ship for it.

## Checks

Base 404 passed; retry-only commit 404 (first run: one `BrokenPipeError` in `test_service_close_stdout_stderr_early`, which failed 1 of 20 on the untouched base and 0 of 20 on this commit, so it is a pre-existing flake); both commits 407; ASan/UBSan 407; vim tests pass; black and pylint clean. On the base plus the tests commit (also the retry reverted from the final tree) the two fallback tests fail and the no-retry test passes. End to end: the 12 Dec bare-metal run of the same retry code (tracker `c6cdab7c`); no new run, because only the help text changed.

## Withdrawal recommendation (for the orchestrator, not acted on)

Council round 1 (GPT 6.3 Astra) and the 15 Dec rework lane both recommend closing the PR: no user report, no caller in the audited repositories except our own unmerged QubesOS/qubes-core-agent-linux#703, and the fallback turns a documented minimum into a best effort. This lane's brief is to bring each listed PR to the current standard; closing one of our PRs is a public decision it doesn't give this lane. The body states the behaviour change and asks the maintainer whether `--buffer-size` should stay strict.
