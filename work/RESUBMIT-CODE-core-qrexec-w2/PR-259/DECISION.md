# QubesOS/qubes-core-qrexec#259: decision

Decision: **rewrite** (shrink), same design. Wait without a timeout when no trigger request is pending, block SIGTERM outside `ppoll()` and check for a pending one at the top of the loop, unblock it in the forked data handling process. The time-to-next-expiry arithmetic, the one-caller helper and the `volatile sig_atomic_t` change go. Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained), after council round 1 (Gemini 4 Neon and Gemini 4 Carbon chose this option).

## State of the PR when read (GitHub snapshot of 15 Dec 13:08Z; no change since 12 Dec)

- Open, not a draft. Title `agent: do not wake up every second when idle [perf:mid]`, branch `agent-no-idle-wakeup`. One commit, `5bd4768654d828f09ce9b7fde9ecd246dce5ac76`, on `main` `af105736`. No review, no comment by a person; only Codecov. No linked issue.
- The commit carries `Co-authored-by: sisyphus-dev-ai` (forbidden since 14 Dec), so it has to be replaced in any case.

## Why keep it

Every running qube's `qrexec-agent` wakes up once a second while idle, because its main loop passes a fixed 1 s timeout to `ppoll()`. The only timed work in that loop is dropping trigger requests that stay incomplete for `TRIGGER_CLIENT_TIMEOUT` (5 s). Before `e40196d` ("daemon, agent: unify main loop", 2020) the agent's loop had no timeout; the unification gave it the daemon's 1 s one. It is a performance change on a PR that already exists, and the revision makes it smaller.

## Owner note (C1.2, CG1)

1. Owner: `main()` of `agent/qrexec-agent.c` chooses the `ppoll()` timeout and the signal mask; `expire_trigger_clients()` owns the only timed state (the trigger clients and their `accepted_at`).
2. Existing pieces: SIGCHLD is blocked outside `ppoll()` and unblocked by its `selectmask` in the same function; `ppoll_vchan()` passes the timeout pointer through, so NULL waits without a timeout; `do_exec()` and the wait-for-session child clear their whole mask.
3. Siblings: the data handling process forked by `handle_new_process()` inherits the main loop's mask and starts other programs: `open_logger()` forks and execs `logger` without touching the mask.
4. Places changed: `expire_trigger_clients()` returns whether a trigger client is still waiting (and `true` if `clock_gettime()` fails, keeping today's 1 s timeout), the main loop (timeout only while one is waiting, SIGTERM in the blocked set, the `sigpending()` check), `handle_new_process()` (unblock SIGTERM in the child).

## Why each part of the design is needed

- No timeout while idle: the point of the change.
- SIGTERM blocked outside `ppoll()`: without a timeout, a SIGTERM that arrives after the loop's check and before `ppoll()` would wait for the next event, and systemd would kill the agent only after its stop timeout.
- The `sigpending()` check: `ppoll()` returns without delivering a pending signal when a descriptor is ready, so a busy loop could postpone termination.
- The unblock in the forked child: the programs the data handling process starts would otherwise inherit SIGTERM blocked (the `logger` from `open_logger()`; services are not affected, `do_exec()` clears the mask). Unblocking in the main process instead would reopen the window above.

## What the posted code did, and why each part goes

- `expire_trigger_clients()` computed the exact time until the oldest pending request expires (+33 -9 of `timespec` code). The loop only needs to know whether one is waiting: with one waiting, 1 s keeps today's behaviour exactly (expiry within a second after 5 s). +7 -2 instead.
- `sigterm_pending()`: a helper with one caller (C3.2). Inline.
- `terminate_requested` as `volatile sig_atomic_t` ("Also ..." in its message): correct C but not part of the wakeup; the handler set it before this change too. Left alone to keep one change per commit (C1.6, C3.3).

## The revision

`041bbcd8` (tree `53fa0f16`), one commit, author faycalbaklouti, no trailer. Diff against `main`: before `3 files changed, 173 insertions(+), 11 deletions(-)` (64 changed non-test lines); after `3 files changed, 136 insertions(+), 4 deletions(-)` (23 changed non-test lines; the three tests are 113 lines).

## Tests (CI image, Fedora 41)

- `test_no_wakeups_when_idle` fails on `main` plus the tests and with the fix reverted (`logs/259-arm1.log`, `logs/259-arm3.log`), passes with the revision (`logs/259-rev-agent-repeat.log`).
- `test_sigterm_while_busy` fails with the `sigpending()` check removed (`logs/259-guard1.log`); `test_data_process_sigterm_not_blocked` fails with the unblock removed (`logs/259-guard2.log`). Both pass on `main`, where SIGTERM is never blocked; they guard what this design could break.
- Full suite: 407 passed (`logs/259-rev-suite.log`); ASan/UBSan agent tests: 81 passed (`logs/259-rev-asan.log`); black, vim and fuzz tests pass; pylint gives the same two messages as on `main` (`logs/259-checks.log`).
- Test size: 113 lines for 23 changed lines is in the WARN band of C4.3 (61 to 120). Each test guards one behaviour named in the commit message, and none can be dropped without losing a guard.

## Live run

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off), the revision built as qube RPMs from `v4.3.15` and installed only in a clone of `fedora-44-xfce`: `e2e/results/run-259.log` (summary in FACTS.md).
