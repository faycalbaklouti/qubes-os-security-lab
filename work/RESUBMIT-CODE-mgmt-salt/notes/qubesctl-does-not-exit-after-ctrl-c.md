# qubesctl from main sometimes doesn't exit after Ctrl-C

Not sent: a non-security bug in code we didn't write (QubesOS/qubes-mgmt-salt#48 and #49, merged in November 2026), seen while testing QubesOS/qubes-mgmt-salt#50. It stays in the tracker.

## What breaks

After one Ctrl-C, qubesctl built from main (f3619c8a) sometimes keeps running. Its workers have cleaned up and ended, but the parent process stays. A second Ctrl-C does nothing, because the signal handler ignores further signals. Only SIGKILL ends it.

## How it showed

Qubes OS 4.3.2 on real hardware, qubes-core-dom0 4.3.53, Python 3.13, `qubes-mgmt-salt-admin-tools` built from main and installed in dom0. One target, one SIGINT to the process group of `qubesctl --skip-dom0 --targets=<target> --show-output test.ping`:

| qubesctl | SIGINT sent | Result |
|---|---|---|
| main | while the DispVM is created | exit 130 |
| main | 0.3 s after qubesd logs the DispVM's start | exit 130 |
| main | while salt runs | still running after 279 s: two threads (one in a futex wait, one reading a pipe), four defunct workers |
| #50, an earlier tree of the revision (c4bdb40c) | while the DispVM is created | still running after 90 s, same picture |
| #50, the final tree (2875bb75) | while the DispVM is created | exit 130 |
| #50, the final tree (2875bb75) | while salt runs | still running after 90 s, same picture |

Rows 3, 4 and 6 have the same picture. Rows 4 and 6 run code that #50 doesn't change: in row 4 the signal arrives while the DispVM is created, before the code that #50 touches; in row 6 the DispVM runs, so `kill()` succeeds and the new branch isn't reached. The worker ends through the signal handler's `sys.exit()`. The same step hung on one tree and exited with 130 on the other (rows 4 and 5; c4bdb40c exited with 130 while salt ran). So it is a race in main, not an effect of #50. One run per row; no rate is claimed.

A second way to the same result is known and is not this race: when the cleanup in `salt_call()` raises an ordinary exception, it replaces the `SystemExit` of the signal handler, `run_one()` returns it as an error, and the worker stays alive with its exit signals ignored. An earlier tree of the #50 revision did that after Ctrl-C early in the DispVM's start (one live worker, three defunct); the final tree ignores that exception. On main the same can happen when `kill()` raises "No such domain" during a signal-triggered cleanup (see `10243-start-error-replaced.md`); that was not run.

In row 3 the DispVM was removed and no qrexec rule was left, so the cleanup itself worked. The two runs on main that did exit printed `OSError: Signal 15 ignored due to race condition` from `multiprocessing/process.py`, and normal runs print `resource_tracker: There appear to be 1 leaked semaphore objects`.

Logs: `interrupt-main-while-salt-runs.log` and `.hang.txt` (process state before it was ended), and `interrupt-fix-while-salt-runs.log` (row 6, with the process state), in the proof folder of #50; the row 4 log is in the lane's first-pass folder (`e2e-logs/pass1/interrupt-fix-while-the-DispVM-is-created.log`).

## Cause

Not diagnosed. The test host has no debugger, so there is no Python stack of the stuck parent. Two things in the code may matter, and neither is shown to be the cause: `exit_on_signal()` sets the three exit signals to `SIG_IGN` in every process that gets one, so a worker never reacts to the pool's later SIGTERM; and a pool that is closed but still waits for a result starts new workers for the ones that ended.

## What would settle it

A Python stack of the stuck parent (`py-spy dump`), on a private lab where a debugger can be installed, with 20 or more runs per timing to get a rate.
