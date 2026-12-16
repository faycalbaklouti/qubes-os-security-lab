# QubesOS/qubes-core-qrexec#259: decision

Decision: **rewrite, same design, smaller.** Decided on 16 Dec 2026 by this lane (RESUBMIT-V3-core-qrexec-2), running on Claude Opus 5.5, after council plan round 1 and patch round 2 (GPT 6.3 Astra).

## State read

Open, head `5bd47686` on `main` `af105736`, one commit, no review, no comment by a person (Codecov only). No linked issue. `[perf:mid]`.

## Why rewrite

- The commit carries `Co-authored-by: sisyphus-dev-ai`, forbidden since 14 Dec, and mixes the tests into the fix.
- It computes the exact time to the next expiry (+33 -9 of `timespec` code) where knowing whether a request is pending is enough, and adds a helper with one caller.
- The 15 Dec rework (lane RESUBMIT-CODE-core-qrexec-w2) ran on lanes4 (boot_id f5499e3c is not this host's), so its code has no readable transcript and counts as unverified. Nothing of it is reused; every changed line here was written in this session. The posted commit itself was Claude Opus 5.5's (attribution record), but it is replaced anyway.

## Owner note (C1.2)

1. Owner: `main()` of `agent/qrexec-agent.c` picks the `ppoll()` timeout and the signal mask; `expire_trigger_clients()` owns the only timed state, `trigger_clients[].accepted_at`.
2. Existing pieces reused: SIGCHLD is blocked outside `ppoll()` and let in by its `selectmask`; `ppoll_vchan()` passes the timeout pointer through, so NULL waits for an event; `do_exec()` and the wait-for-session child clear their whole mask.
3. Sibling: the data handling process forked by `handle_new_process()` inherits the main loop's mask and starts `logger` (via `open_logger()`), which doesn't reset it.
4. Places changed: `expire_trigger_clients()` returns whether the loop must wake up later (true on `clock_gettime()` failure); the main loop uses the 1 s timeout only then, blocks SIGTERM like SIGCHLD and ends on a pending SIGTERM; `terminate_requested` becomes `volatile sig_atomic_t` like `child_exited`; `handle_new_process()` unblocks SIGTERM in the child.

Duplication counts (C3.7), base -> head: `sigprocmask(` in agent/: 3 -> 4 (the child's unblock, which no other place does); `sigpending(` 0 -> 1; `expire_trigger_clients(` 2 -> 2; the expiry test is still written once.

## Commits and size

- `ae77282` `agent: do not wake up every second when idle` (fix, tree `9cf99e1d`), `b760cb4` `tests: check qrexec-agent idle wakeups and SIGTERM handling` (three tests in `TestAgent`, tree `d1bfa463`). The checks ran on `f6da9b4` and `53946a8`, the same trees before the tests commit message was reworded. Shape round 3 said ship on `d1bfa463`.
- Diff against `main`: posted head `3 files changed, 173 insertions(+), 11 deletions(-)` (64 non-test lines); revision `3 files changed, 133 insertions(+), 5 deletions(-)` (30 non-test lines, 108 test lines: in the WARN band of the test ratio; each test guards one behaviour named in the commit message and goes red without its part of the change).

## Checks (Fedora 41 container with the CI package list)

`main` 404 passed; fix-only commit 404; both commits 407; ASan/UBSan 407; black and pylint clean on each commit; vim tests pass. Arms: on `main` plus the tests (also the fix reverted from the final tree) the idle and busy tests fail and the data-process test passes; without the `sigpending()` check only the busy test fails; without the unblock only the data-process test fails.

`style-check --kind shape` on the final tree: 0 FAIL, 3 WARN. test-ratio (69 test code lines for 17 non-test lines): three tests, one per behaviour the fix commit names, and each goes red without its part of the change (the arms). test-copy at agent.py:205-211: the new idle test ends start-up with the existing trigger-and-refuse sequence, which `main` writes 7 times without a helper; a helper would change seven untouched tests. test-copy at agent.py:375-380: the data-process test sends the exec message itself, like the existing test at `main` line 283, because `TestAgentStreams.execute()` connects the data vchan at once and the test must read the mask while the data handling process still waits for it.

Live run: bare-metal Qubes OS 4.3.2 (perf2bm, KSM off), the fix on v4.3.15 (changed lines identical to the fix commit; only the context of `handle_new_process()` differs, which lacks `cmdline_for_logging` on 4.3.15), qube RPMs `4.3.15-1.fc44.pr259` in a clone of `fedora-44-xfce`. Results in FACTS.md.
