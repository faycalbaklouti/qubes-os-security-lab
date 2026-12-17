# Round 2 (patch): release4.3 fix for the dispvm openQA regression

Target: QubesOS/qubes-core-admin, base `release4.3` (d092db8b, version 4.3.55). Author of the code and messages:
anthropic/claude-opus-5-5. The plan of round 1 chose option A (backport of four more #867 commits); the live run
on perf2bm dropped it (see PLAN.md, "Decision revised"). This round reviews option C, the two patches in `patch/`.

## Why C now

- Faithful backport (A) on a bare-metal 4.3.2 dom0: `qvm-kill` or `qvm-shutdown` during an early `qvm-start`
  cancels the start, but the `qvm-start` client never gets an answer (rc 124 after the 150 s timeout, twice, journal
  "Cancelling domain startup"). The Admin API `respond()` catches `Exception` only, so a cancelled handler neither
  replies nor closes the connection. Signed 4.3.55: `qvm-start` returns in all four cases.
- A also needs an extra commit to avoid a cycle between `_domain_stopped_coro()` (waits for the startup task under
  `_domain_stopped_lock`) and the cancelled disposable start (waits for the stop future and for that lock).
- C does what the release4.3 bug needs and nothing else: `DispVM.cleanup()` no longer deletes a disposable whose
  start is still running. It takes `self.startup_lock` around its existing kill-or-delete logic, as `admin.vm.Remove`
  (`qubes/api/admin.py`, `vm_remove`) and `Qubes.stop_storage()` already take a qube's startup lock before acting on
  it.

## Owner note (C1.2)

- Owner: `DispVM.cleanup()` in `qubes/vm/dispvm.py`, the only code that decides "not running, so delete".
- Existing helper: `BaseVM.startup_lock`, already used for this purpose by `admin.vm.Remove` and `stop_storage()`.
- Siblings: `DispVM.start()`'s failure path calls `kill()`/`_delete_domain()` after `QubesVM.start()` released the
  lock; the preload code calls `cleanup()` only from its own tasks (`ensure_future`) or from the template's
  `domain-remove-from-disk` handler, never inside the same qube's start.
- Places this patch changes: `DispVM.cleanup()` only; test in `TC_00_DispVM` (existing fixtures, `mock_coro`).

## Checked so far

- Unit (Fedora 41, Python 3.13, as dom0): touched modules on base, test-only, fix-only and branch; the new test fails
  without the fix (480 tests, one more failure than base) and the fix alone changes nothing else. The 34 failures on
  every arm are `api_admin` device tests that fail the same way on the untouched base in this container.
- black clean; pylint and mypy compared with base.
- Live run with corrected scenarios in progress (signed 4.3.55, backport build, this patch): preload drop while the
  preload is listed, starting and activating; external destroy during `qvm-run --dispvm`; kill and shutdown during a
  start; integration tests TC_04, TC_10, TC_21 and TC_20 on fedora-44-xfce.

Questions for the critic: is holding the startup lock across `kill()` and `_delete_domain()` right, or should
`cleanup()` only wait for the lock and then act without it? Is anything in the diff or the test beyond the bug?
