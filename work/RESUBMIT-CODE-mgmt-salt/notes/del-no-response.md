# qubesctl cleanup: no handler when qubesd stops answering during the removal of a DispVM that never started

Not sent: no failure was reproduced. A reviewer named it in the shape round of the QubesOS/qubes-mgmt-salt#50 revision (14 Dec 2026). It stays in the tracker.

## The case

With the #50 revision, the cleanup in `ManageVM.salt_call()` removes the management DispVM by name when `kill()` reports that it never started. That removal runs inside the handler for `QubesVMNotStartedError`. If qubesd stopped answering between `kill()` and the removal, the removal would raise `QubesDaemonNoResponseError`. The handler next to it, which ignores that exception from `kill()`, doesn't cover an exception raised inside another handler. So the error would leave `salt_call()` and replace the exception that was on its way out. If that was the `SystemExit` of the signal handler, the worker would not exit (the same mechanism as in the live finding of the #50 revision).

On main, the only call there is `kill()`, and its `QubesDaemonNoResponseError` is ignored.

## Why it isn't fixed in #50

The failure wasn't reproduced. It needs qubesd to stop answering in the moment between two Admin API calls, for example a qubesd restart during a qubesctl run. Under the rule for that revision, a new branch goes in only for a failure reproduced on the built package.

## What would settle it

Restart qubesd on a scratch dom0 at the right moment of a run (for example by holding the DispVM's start with a failing feature write, as the injected-failure steps of the #50 proof do) and see whether qubesctl exits. If it doesn't, the fix is to add `QubesDaemonNoResponseError` to the handler around the removal, beside `QubesVMNotHaltedError`.
