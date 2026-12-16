# Plan: QubesOS/qubes-core-qrexec#259, rewrite (author: Claude Opus 5.5)

## Problem

`qrexec-agent`'s main loop passes a fixed 1 s timeout to `ppoll()`, so the agent wakes up once a second in every running qube while nothing happens (59 to 62 main-thread context switches per idle minute on Qubes OS 4.3.2, tracker proofs/QubesOS__qubes-core-qrexec__259). The only timed work in that loop is dropping trigger requests still incomplete after `TRIGGER_CLIENT_TIMEOUT` (5 s); everything else wakes it through a descriptor or SIGCHLD. `[perf:mid]`, no issue.

## Why a rewrite

The posted commit 5bd47686 carries `Co-authored-by: sisyphus-dev-ai`, computes the exact time to the next expiry (+33 -9 of `timespec` code), adds a one-caller helper and changes the type of `terminate_requested` in passing ("Also ..."). The 15 Dec rework of another lane can't be reused: its transcript is not readable. Every changed line is written again here.

## Owner note (C1.2)

1. Owner: `main()` in `agent/qrexec-agent.c` picks the timeout and the signal mask; `expire_trigger_clients()` owns the only timed state (`trigger_clients[].accepted_at`).
2. Existing pieces: SIGCHLD is already blocked outside `ppoll()` and unblocked by `selectmask` inside it; `ppoll_vchan()` hands the timeout pointer to `ppoll()`, so NULL waits for an event; `do_exec()` and the wait-for-session child already clear their whole signal mask.
3. Siblings: the data handling process forked by `handle_new_process()` inherits the main loop's mask and starts `logger` through `open_logger()`, which doesn't reset it.
4. Places this patch will change: `expire_trigger_clients()` (return whether a client still waits; `true` when `clock_gettime()` fails, keeping today's timeout), the main loop (timeout only then; SIGTERM in the blocked set; a pending SIGTERM ends the loop), `handle_new_process()` (unblock SIGTERM in the child).

## Options

A. Keep the posted code. Rejected (above).
B. Chosen: as in the owner note. With a client pending, the 1 s timeout keeps today's expiry exactly (within a second after the 5 s).
C. Only drop the timeout. Rejected: a SIGTERM that arrives after the loop's check and before `ppoll()` would wait for the next event, so `systemctl stop` would hang until its stop timeout.
D. A self-pipe or signalfd for SIGTERM. Rejected: it adds a descriptor to the index-based `fds[]` layout of the loop, and the file already handles SIGCHLD by blocking it outside `ppoll()`; B follows that idiom.

Why the pending check: `ppoll()` returns without delivering an unblocked pending signal when a descriptor is ready, so a busy loop could postpone termination. Why the unblock in the child: otherwise the data handling process and its `logger` keep SIGTERM blocked, and the shutdown's SIGTERM to leftover processes (the unit has `KillMode=process`) would not reach them.

## Tests (qrexec/tests/socket/agent.py, existing classes and helpers)

- Idle: after one handled request, the agent's main thread sleeps in `ppoll()` and has no context switch over 3 s (fails on main: 2 or 3).
- SIGTERM while busy: SIGTERM while a descriptor is ready still ends the agent with exit code 0 before it accepts a new trigger connection (passes on main; fails without the pending check).
- The data handling process runs with SIGTERM unblocked (passes on main; fails without the unblock).
Commits: (1) the fix, (2) the three tests. Each commit passes `xvfb-run ./run-tests`.

## End-to-end proof

perf2bm (bare metal, KSM off): the fix on v4.3.15 built as qube RPMs for Fedora 44, installed in a throwaway template clone next to a stock qube. Idle main-thread context switches per 60 s window (three windows each), stock, patched, and the patched qube back on the stock packages. Must keep working: allowed and refused calls between qubes, 200 `qvm-run` calls (default user and root), an incomplete trigger request that expires, three `systemctl restart` (SIGTERM), shutdown time, the signal masks of a data handling process and its logger.

## Text

Short, from FACTS.md: what users get (no wakeups while idle), why the signal handling changes in one sentence each, testing fold with the table of idle switches. Maintainers' preference: event-driven loops (Marek, c3513ad "Avoid ppoll timeout if there is prefix data already ready to send"), the SIGCHLD idiom of this file, tests for each case (#182).

## Decision after round 1 (16 Dec)

Option B (the critic's choice too). Changes from round 1: the busy-loop test now asserts that SIGTERM is blocked while the loop waits outside ppoll(), which tells B from C; the live run adds alternating rounds of allowed calls with per-call timeouts and records hangs; the proof records the 4.3.15 backport against the reviewed tree. Kept as answered: the expiry scan returns whether the loop must wake up later. Round 2 (patch) then asked for `volatile sig_atomic_t` on the flag (accepted, with the in-file precedent `child_exited`). Answers: COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-259/round-1 and round-2 RESPONSES.md.
