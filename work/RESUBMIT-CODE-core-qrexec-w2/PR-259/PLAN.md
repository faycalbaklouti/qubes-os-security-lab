# Plan: QubesOS/qubes-core-qrexec#259 revision (author: Claude Opus 5.5)

## Problem

`qrexec-agent`'s main loop passes a fixed 1 s timeout to `ppoll()`, so an idle agent wakes up once per second in every running qube. The only timed work in the loop is closing trigger requests still incomplete after `TRIGGER_CLIENT_TIMEOUT` (`expire_trigger_clients()`); everything else is event driven (vchan, trigger socket, fork-server connections, SIGCHLD unblocked inside `ppoll()`). `[perf:mid]`, no security claim.

## Options

A. Keep the PR's code, replace only the commit (forbidden `Co-authored-by` trailer). 64 changed non-test lines.

B. Shrink, same design (chosen):
   - `expire_trigger_clients()` returns whether a trigger client is still pending (+6 -2) instead of the time until the next expiry (+33 -9 on the PR).
   - Main loop: 1 s timeout while a trigger client is pending, NULL (no timeout) otherwise; `ppoll_vchan()` passes the pointer to `ppoll()`.
   - SIGTERM joins SIGCHLD in the set blocked outside `ppoll()`, so its handler runs only inside `ppoll()`. The loop condition also checks `sigpending()` for SIGTERM, because `ppoll()` returns without delivering a pending signal when a descriptor is ready.
   - `handle_new_process()` unblocks SIGTERM in the data-handling child, which otherwise inherits the blocked set. The service exec path and the wait-for-session child already clear their masks.
   - Dropped: `volatile sig_atomic_t` for `terminate_requested` (not part of the fix).

C. Minimal timeout only: no timeout when idle, no signal changes. Rejected: a SIGTERM that arrives after the loop's check and before `ppoll()` would wait for the next event, and the agent would block shutdown until systemd's stop timeout.

D. Long finite timeout (for example 60 s) instead of none. Rejected: still wakes every qube, and it still leaves the race of C, bounded by the timeout instead of fixed.

## Trade-offs of B

- A trigger request may expire up to 1 s after `TRIGGER_CLIENT_TIMEOUT`, as on `main` today; the PR's exact deadline is shorter but adds 20 lines of `timespec` code.
- One `sigpending()` call per busy-loop iteration, none while idle.
- Tests: `test_no_wakeups_when_idle` (fails on `main`: 2-3 context switches in 3 s), `test_sigterm_while_busy` and `test_data_process_sigterm_not_blocked` (pass on `main`; each fails when its guard is removed). The last two protect behaviour that this design puts at risk (the agent stops on SIGTERM while busy; the data process can be terminated), so they are kept. Each test gets read again for lines it doesn't need. The idle test reads `/proc/<pid>/status` (context switches, signal mask), which needs Linux; the socket tests run only on Linux anyway.

## Verification plan

- CI image (Fedora 41): `xvfb-run ./run-tests`, `USE_ASAN=1 ./run-tests` for the agent tests, vim and fuzz tests, black and pylint; three arms for the idle test; for each guard test, the guard removed (fails) and restored (passes).
- End to end on bare-metal Qubes OS 4.3.2: the commit on `v4.3.15`, built as the qube RPM and installed in a throwaway template clone next to a stock qube. Idle main-thread context switches per 60 s (3 windows each); must keep working: 200 `qvm-run` calls, refused calls, three agent restarts by SIGTERM, qube shutdown time, a trigger request left incomplete until it expires. Throwaway qubes removed, `rpm -V` clean in dom0.

Maintainers' preference, evidence: event-driven loops instead of polling ("Avoid ppoll timeout if there is prefix data already ready to send", `c3513ad`, Marek); signal masks handled around `ppoll()` as for SIGCHLD in this file; smallest change that fixes the cause (#227); tests for each case named (#182).

## Decision after round 1 (15 Dec)

Option B (both valid critics' choice). Changes from the round-1 answers: the reason for the unblock in handle_new_process() is that the programs the data handling process starts (logger from open_logger(), which doesn't reset the mask) would inherit SIGTERM blocked; expire_trigger_clients() returns true when clock_gettime() fails; the sigpending() check is inline, no one-caller helper; the mask test moved to TestAgent with a bare command; the live list gained the post-expiry idle window, qube-to-qube calls, a root call with the logger's mask, and fork-server calls. Answers: council round-1/RESPONSES.md.
