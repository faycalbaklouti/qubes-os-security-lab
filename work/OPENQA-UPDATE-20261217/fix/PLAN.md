# PLAN: fix the release4.3 dispvm regression from our backport #1005

## Problem

Since qubes-core-dom0 4.3.54, `DispVM.cleanup()` on release4.3 deletes an auto-cleanup disposable as soon as
`kill()` reports it as not running, even while its `start()` is still in progress. The preload code does this every
time it drops a preload that is still starting (lower `preload-dispvm-max`, outdated preload), so qubesd removes the
qube from `app.domains`, fails to remove its in-use volumes, and the start then finishes on a qube it no longer
tracks. openQA `system_tests_dispvm` fails from `TC_21_DispVM_Preload.test_016_preload_race_less` on (the leaked
object fails every later teardown). Cause: our PR #1005 cherry-picked two commits of #867 ("Give insightful name to
domain removal method", "Skip cleanup of named disposables") but not the commits that make `kill()`/`shutdown()`
cancel a start in progress. Ben's 9bb1f6d8 message describes this exact race; main has had the fix since 22 Sep.

## Options

A. Backport the missing #867 commits with `git cherry-pick -x`, adapted to release4.3, on top of release4.3
   (d092db8b, version 4.3.55): 9bb1f6d8 "Cancel startup on request for domain to stop", 0be71ade "Shield start
   cleanup from cancellation", eac5a540 "Add tests for async_shield", 4baafb2b "Skip halted exception on kill if
   cancelled start". release4.3 lacks main's lifecycle-waiter refactor and `notify_failed_startup()`, so the hunks
   go into the same places of release4.3's `start()`, `kill()`, `shutdown()` and `_domain_stopped_coro()`, and the
   shield wraps release4.3's inline `domain-start-failed` calls. Ben stays the author; each commit keeps its message
   and gets the `(cherry picked from commit ...)` line plus one bracketed line naming the adaptation.
   Cost: about 60 non-test lines; upstream's tests come with the commits (basic.py test_208, dispvm.py TC_10
   cancel-start subtests, init.py TC_40 async_shield tests).
   Known behaviour carried over from main: cancelling a start also cancels a netvm start that this start awaits.
B. Revert the #1005 merge (8c29e525) on release4.3. Smallest diff, back to 4.3.53 behaviour, but it reopens
   QubesOS/qubes-issues#11348 (a failed-start disposable left behind) and the weekly
   `test_012_preload_low_mem_early_startup` failure that #1005 fixed.
C. A release4.3-only change in `DispVM.cleanup()` (wait for `startup_lock`, or skip deletion while a start runs).
   Small, but it is logic main doesn't have, and `kill()`/`shutdown()` still can't stop a starting qube.

## Maintainers' preference: A

- The repository guide: `release4.3` receives cherry-picks from main ("Marek cherry-picks fixes to release4.3 with
  `-x`", 137 such lines there since June 2025); C would be new logic on a stable branch only.
- #1005 was merged on the premise "keeping upstream commits untouched for reviewability"; finishing the same
  backport keeps release4.3 equal to main in this area. 9bb1f6d8 names this race.
- B stays the fallback the maintainers can pick; the PR text and the Matrix reply say so.

## Tests and the tests-in-own-commit rule

Ben's commits carry their tests inside them. The user's rule puts tests in their own commits, and C3.5 says to keep a
maintainer's commit as is. For cherry-picks I keep upstream's shape and add no test code of ours. Question for the
critic: is that the right call, or should the test hunks be split out of the cherry-picks?

## Verification

- Unit: `./run-tests qubes/tests/init.py qubes/tests/vm/dispvm.py qubes/tests/vm/qubesvm.py` on base and branch;
  black `-l80`, pylint, mypy as CI runs them.
- Built as shipped: qubes-core-dom0 RPM from the branch in a Fedora 41 container (method of an earlier lane).
- End to end on perf2bm (bare metal 4.3.2, idle, KSM off) under `/root/e2e/LOCK`: before = signed 4.3.55, after =
  branch RPM. User-level repro with a throwaway disposable template: `preload-dispvm-max` 1, then 0 while the preload
  starts; check `xl list` against `qvm-ls` and the journal. Integration tests with qubesd stopped: TC_21 test_016,
  TC_10, basic test_200, test_201, test_207, test_208. Regressions: plain `qvm-run --dispvm`, named disposable,
  failed start removed, `qvm-kill` and `qvm-shutdown` of a running qube, preload refill and use. Restore the signed
  4.3.53, `rpm -V` clean, throwaway qubes removed.

## PR

Base `release4.3`, one PR with the four cherry-picks, `Fixes` not needed (regression of #1005, linked).
Title (judge sets the priority): `Backport startup cancellation from #867 to release4.3 [bug:mid]`.

## Decision (after round 1)

Option A. Ben's four commits are cherry-picked as is, tests included, with only release4.3's context resolved
(ben on #1005: "I'd prefer that my commit was included as is, and then a separate commit made on top of it with
your changes"). Any change of ours goes into our own commit on top, with its test in a separate commit. Gates before
anything is queued: (1) an external destroy of a disposable during its start must not hang (candidate cycle between
`_domain_stopped_coro()` waiting for the startup task and that task waiting in `_delete_domain()` or
`remove_from_disk()`); (2) killing a client during a start that also starts its net qube, base against branch.
The PR item is queued held until ben or marmarek choose between this PR and a revert of #1005.

## Decision revised after the first live run (17 Dec, 15:18-15:30 UTC, perf2bm)

The gates failed for option A, so A is dropped and C is chosen.

- Gate (1), by code reading: an external stop during a disposable start makes `_domain_stopped_coro()` hold
  `_domain_stopped_lock` and wait in `cancel_start()` for the startup task, while that task waits for the stop
  future in `_delete_domain()` and for the same lock in `remove_from_disk()`. It took an extra commit of ours to
  avoid it. The live check of this path is in the second run.
- New, seen live on the backport build: `qvm-kill` or `qvm-shutdown` during an early start cancels the start and
  returns 0, but `qvm-start` never gets an answer (rc 124 after 150 s, twice). The Admin API `respond()` catches
  `Exception` only, so a cancelled `admin.vm.Start` handler neither replies nor closes the connection. main has the
  same `respond()`. On signed 4.3.55, `qvm-start` returns in all four cases.
- C instead: `DispVM.cleanup()` takes `self.startup_lock` around its kill-or-delete logic, as `admin.vm.Remove`
  already does before it deletes a qube (`qubes/api/admin.py`, `vm_remove`). No cleanup() caller runs inside the
  same qube's start, and kill() and the domain-shutdown handlers don't take that lock, so the wait can't deadlock.
  Diff: 7 changed lines in one function, plus a unit test in its own commit (`TC_00_DispVM.test_029`).
- B (revert of #1005) stays the alternative for the maintainers; A's findings on main go to ben as a separate note
  (C3.8 c), not into this PR.
