# Facts for QubesOS/qubes-core-qrexec#259

Title (unchanged, the fix commit's subject plus the tag): `agent: do not wake up every second when idle [perf:mid]`
Kind: `perf:mid`. No security claim. No linked issue.
Proof link: PROOF_URL (this revision's page: the live run of 16 December, the unit checks, links to the earlier records).

## Symptom, who, when

- `qrexec-agent` wakes up once a second in every running qube while nothing happens: its main thread had 59 to 60 context switches per idle minute with the official 4.3.15 agent, and 0 with this change (bare-metal Qubes OS 4.3.2).
- Every qube, the whole time it is idle. (Not measured: power draw; don't claim a power number.)

## Cause

- The main loop passes a fixed 1 s timeout to `ppoll()`. The only timed work in that loop is dropping trigger requests that stay incomplete for `TRIGGER_CLIENT_TIMEOUT` (5 s).

## The change (behaviour terms)

- The 1 s timeout stays only while a trigger request is incomplete; otherwise `ppoll()` waits for an event. An incomplete request is still dropped within a second after its 5 s, as before.
- SIGTERM is blocked outside `ppoll()`, as SIGCHLD already is, and a pending SIGTERM ends the loop, because `ppoll()` leaves it pending when a descriptor is ready. Without this, a SIGTERM that arrives just before `ppoll()` would wait for the next event.
- The handler's flag becomes `volatile sig_atomic_t`, like `child_exited`.
- The data handling process unblocks SIGTERM again, so the programs it starts (the `logger` for a service's stderr) don't inherit it blocked. Services were never affected: they clear their mask before they run.

## Commits

- `agent: do not wake up every second when idle` (the fix), then `tests: check qrexec-agent idle wakeups and SIGTERM handling` (three tests in `TestAgent`).

## Testing and verification (fold, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 on 16 December, the change on 4.3.15 built as qube RPMs and installed in a clone of `fedora-44-xfce`, next to a qube with the official 4.3.15 agent; dom0 unchanged.
- Before and after: idle main-thread context switches per 60 s window were 60, 59, 60 with the official agent and 0, 0, 0 with the change. With the official packages put back into the template, the same qube counted 60, 59, 60 again.
- An incomplete trigger request still keeps the 1 s timeout until it is dropped after 5 s (4 switches in its first 4 s on both, one "Timed out" log line on both), and the wakeups stop after it with the change (0 in the next minute, 60 with the official agent).
- Normal use, the same with both agents: 200 allowed calls from each qube, in alternating rounds of 25, had no hang and no failure; a denied call returned 126; 200 `qvm-run` calls per qube had no failure; the data handling process and its `logger` have SIGTERM unblocked; three agent restarts and the shutdown behaved alike.
- Unit tests: the suite passes on each commit and under ASan and UBSan; the idle and busy-agent tests fail without the change. Not tested: Debian and Arch templates, a 4.4 system, power draw.

## Decisive lines (one plain fold, verbatim from logs/live/run.log on the proof page, qube names as there)

```
== 2026-12-16T05:08:47Z idle and expiry measurement in qube-stock and qube-change at the same time, no qrexec calls to them while it runs
-- qube-stock
  agent pid 602, qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64, trigger socket socket
  idle window 1: 60 switches in 60 s
  idle window 2: 59 switches in 60 s
  idle window 3: 60 switches in 60 s
  incomplete trigger request, first 4 s: 4 switches
  60 s after the agent dropped it: 60 switches
-- qube-change
  agent pid 662, qubes-core-qrexec-vm-4.3.15-1.fc44.pr259.x86_64, trigger socket socket
  idle window 1: 0 switches in 60 s
  idle window 2: 0 switches in 60 s
  idle window 3: 0 switches in 60 s
  incomplete trigger request, first 4 s: 4 switches
  60 s after the agent dropped it: 0 switches
```

## Last lines

- No `Fixes` line (no issue). The disclosure sentence is added by the lane.

## Leave out

- The earlier revision's exact-deadline code, the lane history, the aborted measurement attempts (they are on the proof page), CPU or lab names.
