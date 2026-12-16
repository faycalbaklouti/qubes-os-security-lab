# Round 1 (plan) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (3 blocking, 11 non-blocking).

## BLOCKING

1. Two independent fixes in one PR (choose B). **Rejected, with evidence.** This repository's maintainer merges PRs that fix two issues with one commit per issue: qrexec#164 (merge d123700: 50bc9db `Fixes QubesOS/qubes-issues#9429`, 3658079 `Fixes #9142`, `#9248`) and qrexec#138 (merge 2e407b4: c6ec6ef `Fixes #9036`, 07ec597 `Fixes #9073`), and #109 (e5c78a0) likewise. HW42's request on #11331 was for separate *issues*, which was done (#11399). Both issues name #256 as their fix, both carry the maintainers' `pr submitted` label, and the two issue edits already queued by other lanes say #256 fixes #11399 and covers #11331; B would make those texts wrong and leave #11331 with no fix in flight, because no new non-security PR can go out from us in this repository (the lane brief's stop on new non-security submissions, and four of our non-security PRs are already open here, so the one-open-per-repo pacing would block it too). The changes stay separable: one commit per issue, each followed by its test commit, so a maintainer can drop either pair.
2. The test proves refusal but not slot cleanup. **Rejected, with reason.** Freeing the slot (`policy_pending[i].pid = 0` and the `policy_pending_max` loop) is the existing unconditional path after the `status != 0` block; the fix does not touch it, it only stops skipping the block. A daemon that refuses but keeps the slot would need new code that this change does not contain. The only outside observable of a freed slot is a 257th call when 256 are pending: the PR's earlier 154-line test did that with 256 children and blocked on `main`, which is the kind of test C4.3 rules out. The commit message names the slot as part of the symptom, not as a new behaviour.
3. The signal test lacks a synchronization point. **Fixed in the test (already so in the code; the plan's wording was loose).** The test waits (bounded, `util.wait_until`, as `wait_for_policy_program_call()` does) until the daemon has exactly two descendants: the handler it forked and the policy program that handler started. The daemon records the slot's pid in the same call that forks (`policy_pending[slot].pid = pid` right after `fork()` in the parent, before it returns to the main loop that reaps), so by then the call is pending. It takes the daemon's direct child as the handler (`daemon.children()`), the handler's child as the policy program, registers `addCleanup(policy_program.kill)` before sending the signal, and bounds the response read with `agent.conn.settimeout(10)` (idiom from `tests/socket/agent.py`). Three arms: fails on main after 10 s, passes in 0.35 s, fails with the fix reverted (logs a1/a2/a3-399).

## NON-BLOCKING

- Child status handling: agreed; that is the code (WTERMSIG only under WIFSIGNALED, normal exit unchanged).
- Already answered calls: agreed, no second log block. A handler killed after an allow now gets the existing "exited with code 137, but the response (allow) was already sent" line and sends nothing; checked in the end-to-end run (call answered, then handler killed) rather than with another unit test.
- Unexpected connection logging: agreed; log `buf`, keep `strncmp`, drop the validator, `strcmp`, the bounds change and the `connect_daemon_socket()` hunk.
- Logging test: agreed; extend `test_client_service_connect_unexpected` with optional stderr capture. The text will call the removed out-of-bounds read a source-level conclusion (the index is gone), with the earlier UBSan harness as the only run that showed it.
- Commit structure and authorship: agreed; rewritten in this lane by Claude Opus 5.5, no trailer, tests in their own commits.
- Verification: agreed; adding `USE_ASAN=1 xvfb-run ./run-tests`; the vchan-socket build is in the CI image (`/opt/vchan-socket.rev`); upstream `main` result (af105736) and the 4.3.15 dom0 RPM result are named separately.
- Priority: `bug:low` kept; trigger needs dom0 (killed dom0 process, dom0-only socket); no data on frequency beyond that, recovery is restarting the call.
- Title: decided in the prose step; the suggested subject names only #11399, but the PR fixes both.
- Test subject: accepted, `tests: check refusal after the policy handler is killed`.
- Description wording: passed to FACTS.md.
- "non-security PRs are stopped" wording: internal only; answered in point 1 with both rules.
- Description layout: the PR body comes from prose_writer.py with the bold Testing and verification fold.

## Decision

Option C. `git diff --shortstat` against `main` before this round: posted head `3 files changed, 204 insertions(+), 25 deletions(-)`; plan target about 2 files, +60 -5.
