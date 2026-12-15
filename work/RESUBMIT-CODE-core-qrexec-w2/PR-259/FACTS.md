# QubesOS/qubes-core-qrexec#259: facts for the PR text (D1 list)

Written from the final diff (`041bbcd8`, tree `53fa0f16`) and the live runs, by the lane RESUBMIT-CODE-core-qrexec-w2 on Claude Opus 5.5. Placement: V visible, F fold, P proof folder only, X leave out. The prose step writes the body from this list; the body now on the PR describes the old head and is replaced, not edited.

Title (unchanged, the commit subject plus the tag): `agent: do not wake up every second when idle [perf:mid]`. No security claim. No linked issue.

## Symptom, who, when (V)

- Every running qube's `qrexec-agent` wakes up once a second while nothing happens. Measured on bare-metal Qubes OS 4.3.2: the agent's main thread had 59 to 60 context switches per idle minute with the 4.3.15 agent, and 0 with this change.
- That is every qube, the whole time it is idle: wakeups for nothing, on battery too. (Not measured: power draw. Don't claim a power number.)

## Cause (V, one sentence)

- The main loop passes a fixed 1 s timeout to `ppoll()`. The only timed work in that loop is dropping trigger requests that stay incomplete for 5 s (`TRIGGER_CLIENT_TIMEOUT`). (F or X: before `e40196d`, "daemon, agent: unify main loop", 2020, the agent's loop had no timeout; the unification gave it the daemon's 1 s.)

## The change (V, in behaviour terms)

- The 1 s timeout stays only while a trigger request is incomplete; otherwise `ppoll()` waits for an event. An incomplete request still expires within a second after its 5 s, as before.
- SIGTERM is blocked outside `ppoll()`, like SIGCHLD already is, and checked at the top of the loop. Reason, if a maintainer would ask (V, one sentence): without a timeout, a SIGTERM that arrives just before `ppoll()` would wait for the next event, and `ppoll()` leaves it pending when a descriptor is ready.
- The forked data handling process unblocks SIGTERM again, so the programs it starts (the `logger` for a service's stderr) don't inherit it blocked. Services were never affected: they clear their mask before they run.

## Why this design (V only if needed, one clause)

- Knowing whether a request is pending is enough; computing the exact next deadline would add `timespec` code for no visible change.
- Left as is on purpose (X unless asked): the type of `terminate_requested` (`volatile sig_atomic_t` was in the old head); one change per commit.

## Verification (V: one or two sentences and one table; F: one fold per run; P: the proof folder)

Live, bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off, dom0 packages unchanged). The change was built as qube RPMs from `v4.3.15` (the installed release) plus the commit and installed only in a clone of `fedora-44-xfce`; the stock qube ran the official `qubes-core-qrexec-vm-4.3.15-1.fc44`. Idle measurement: the agent main thread's context switches per 60 s window, read inside each qube by a detached sampler, no qrexec traffic during the windows.

| | 4.3.15 agent | with this change |
|---|---|---|
| idle, three 60 s windows | 59, 60, 60 | 0, 0, 0 |
| 60 s after an incomplete trigger request was dropped | 60 | 0 |

Must-keep-working, same on both (F): 4 switches during the 4 s an incomplete request was pending, and the agent logged one "Timed out waiting for trigger request"; 20 allowed calls between qubes all returned the service output; a denied call returned 126 "Request refused"; 200 `qvm-run` calls (100 default user, through the fork server; 100 root, through a forked data handling process) had 0 failures (32.9 s and 35.0 s); three `systemctl restart qubes-qrexec-agent` took 22 to 50 ms and 27 to 49 ms, and the agent answered after them; shutdown took 2.5 s and 2.8 s.

Signal masks during a root service call (F): with this change the data handling process has no blocked signal and its `logger` only SIGCHLD (0x10000), exactly as with 4.3.15; SIGTERM (0x4000) is blocked in neither.

Unit tests in the repository's CI image (F): `test_no_wakeups_when_idle` fails on `main` and with the fix reverted, passes with it; `test_sigterm_while_busy` and `test_data_process_sigterm_not_blocked` pass on `main` and fail when the `sigpending()` check or the unblock is removed; suite 407 passed; ASan/UBSan agent tests 81 passed; black, vim and fuzz tests pass, pylint as on `main`.

Proof: PROOF_URL (README, the two run logs, the scripts, the RPM hashes, the unit-test logs).

## Limits (V at most one clause; the rest F or X)

- An incomplete trigger request still keeps the 1 s timeout until it is dropped, as before (X: it is the old behaviour).
- Tested on Fedora 44 qubes only; Debian and Arch templates build the same agent code but weren't run (F).

## References

- Commit to replace: `5bd47686` (forbidden tool trailer; time-to-expiry code, a one-caller helper and a type change that the revision drops).
- Diff against `main`: posted head `3 files changed, 173 insertions(+), 11 deletions(-)`, revision `3 files changed, 136 insertions(+), 4 deletions(-)`.

## Models (for the `Models used:` line; from the attribution record and this lane)

- Finding: not recorded separately; the performance-review session that wrote the first patch ran on Claude Opus 5.5.
- First live verification (12 Dec): Claude Opus 5.5. Re-verification of this revision (unit arms, guard arms, bare-metal runs): Claude Opus 5.5 (this lane).
- Patch (this revision): Claude Opus 5.5 (this lane; Fable 5.2 access constrained, 15 Dec rule).
- Review: council RESUBMIT-CODE-core-qrexec-w2-259 (round 1: Gemini 4 Neon, Gemini 4 Carbon; later rounds in the queue item).
- Text: the prose step.
