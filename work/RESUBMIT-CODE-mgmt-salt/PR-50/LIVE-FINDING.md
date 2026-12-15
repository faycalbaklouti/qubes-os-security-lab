# The live finding after round 3, and the change round 4 judges

Author: anthropic/claude-fable-5-2, 2026-12-14. Rounds 2 and 3 judged tree c4bdb40c (11 insertions, 12 deletions). Its live run on Qubes OS 4.3.2 showed one case where that tree was worse than main. The new tree 2875bb75 (15 insertions, 12 deletions; `round3-to-round4.diff`) adds a guard for it. The commit on the PR now has 16 insertions and 12 deletions.

## The case

Real hardware, Qubes OS 4.3.2, qubes-core-dom0 4.3.53 (the version in the 4.3 `current` repository; `current-testing` has 4.3.55), packages built from the spec and installed in dom0.

`qubesctl --skip-dom0 --targets=<target> --show-output test.ping`, with SIGINT sent to its process group 0.3 s after qubesd logged "Starting qube disp-mgmt-<target>":

| qubesctl | Result |
|---|---|
| main (f3619c8a) | exit status 130. The DispVM went on starting and stayed running, with `auto_cleanup` set. The next run used it and it was removed at that run's end. |
| tree c4bdb40c | still running 90 s after the signal: one worker process alive, three defunct, the parent in a futex wait. The DispVM running. Ended with SIGKILL. The next run: "VM disp-mgmt-<target> already exists"; after `qvm-kill` it worked. |

A direct call of `salt_call()` from the installed package, with qubesctl's signal handlers and the same timing, on tree c4bdb40c:

```
salt_call raised QubesVMNotHaltedError: Domain is not powered off: 'disp-mgmt-<target>', 8.0 s after it was called
  raised while handling QubesVMNotStartedError: Domain is powered off: 'disp-mgmt-<target>'
  raised while handling SystemExit: 130
```

## Why

- qubesd in 4.3 can't cancel a start. `kill()` raises `QubesVMNotStartedError` while a start is in progress and the Xen domain doesn't exist yet (qubes-core-admin v4.3.53 and v4.3.55, `qubes/vm/qubesvm.py`). On main, `kill()` cancels the start first (9bb1f6d8, "Cancel startup on request for domain to stop", on main only).
- Tree c4bdb40c then deleted the DispVM. `admin.vm.Remove` waits for the start to finish and then refuses, because the qube runs.
- That exception replaced the `SystemExit` the signal handler had raised. `run_one()` catches it as an ordinary error and returns, so the worker did not exit. It ignores further signals (`exit_on_signal()` sets them to `SIG_IGN`), and the parent waited for it.
- The window is the time from the start request until the Xen domain exists, about 2 s per target on this host.
- With qubesd from main the case should not arise, because `kill()` cancels the start and returns. That is read from the source; no qubesd from main was run.

## Options

| | What it does | After Ctrl-C in that window, on qubesd 4.3 | Cost |
|---|---|---|---|
| G0 | Leave tree c4bdb40c. Say in the PR text that 4.3 needs 9bb1f6d8 or a guard. | qubesctl hangs until SIGKILL. | None in code. A backport to 4.3 brings the hang unless the maintainer acts on the note. |
| G1 (chosen) | Ignore `QubesVMNotHaltedError` from the deletion. | qubesctl exits with 130 once qubesd has finished the start (8 s in the probe). The DispVM stays running, as on main. The next run fails with "already exists" until `qvm-kill`. | 4 lines, one nested `try`. Dead with qubesd from main. |
| G2 | As G1, but call `kill()` again instead of `pass`. | Nothing is left. | The second `kill()` can raise too and would again replace the `SystemExit`, so it needs its own handler. |
| G3 | Delete only when `start()` was never called. | As main: exit 130 at once, DispVM stays running. | A flag or a second `try`. A start that fails on qubes-core-dom0 4.3.53 before the domain exists (not enough memory) leaves a halted DispVM with `auto_cleanup`, which would then block the next run. On main's client that leftover was used again and failed again, because a DispVM keeps the memory setting it was created with (`startfail-main-no-memory.log`). |

## Why G1

- The failure is this patch's own, and it was reproduced on the installed package. That is the bar the plan and the three rounds set for a handler around the deletion (`qubes-code-quality` C3.8, outcome (b)).
- QubesOS/qubes-issues#11412 is filed against Qubes OS 4.3.2. A fix that goes to 4.3 meets a qubesd that can't cancel a start. Ctrl-C on a qubesctl run is normal use, and QubesOS/qubes-mgmt-salt#48, merged in November, exists to make that case clean.
- G1 keeps main's result for the case (exit, DispVM left) and adds nothing else.
- The existing handler next to it does the same for `QubesDaemonNoResponseError`: the cleanup doesn't raise.

## What is tested on the new tree

The whole live run is repeated on tree 2875bb75: the restored-qube step on 4.2.4-1, main, the new tree and its revert; normal use; the failure steps, now with a failed start for lack of memory from a clean state; Ctrl-C at three points; SIGKILL; and the direct call of `salt_call()` on main and on the new tree. `TESTS-SO-FAR.md` has the state.
