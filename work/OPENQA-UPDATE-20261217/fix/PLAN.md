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

## Decision after ben's request (17 Dec, 20:45 UTC): maintainer-view review of release4.3 against main

ben: "I never tested those commits from my PR on R4.3 ... It is not clear why it didn't work ... Also try to fix it,
instead of reverting it." So B is out; the choice is A2 (finish the backport as main has it) or C (held patch).

Correction to the section above: main's `respond()` is not the same. ben's "Clean return logic on transport success
or failure" (0124bd1b, main only, merged with PR #751) moves the close/abort into `finally:`, so a cancelled handler
closes the connection there. In-process check (real `QubesDaemonProtocol`, `admin.vm.Start` handler and
`cancel_start()`, stub qube; `work/cancelcheck/run2.log`): main and release4.3 + cherry-picks + 0124bd1b give the
client EOF (qubesadmin turns it into an error); release4.3 + cherry-picks alone: no reply, no EOF in 3 s. That is
why `qvm-start` hung on 4.3 with the cherry-picks.

A2. Cherry-pick 0124bd1b (context differs: release4.3's `respond()` predates 0843cf91; the change maps 1:1) and
    9bb1f6d8, 0be71ade, eac5a540, 4baafb2b with `-x`. Closest to main. Still open on A2, independent of `respond()`:
    1. Outside destroy of a starting disposable (`xl destroy` during `qvm-run --dispvm`) hung (arm-B1tv2 S2).
       `_domain_stopped_coro()` holds `_domain_stopped_lock` while it awaits the cancelled start; that start's
       cleanup runs `_delete_domain()` -> `remove_from_disk()` -> `_ensure_shutdown_handled()`, which waits for the
       same lock, since `_domain_stopped_event_handled` is set only after `cancel_start()`. Our #1005 follow-up adds
       a second wait there (`_domain_stopped_future`), but the lock part is also on main (code reading).
    2. A start cancelled by `qvm-kill`/`qvm-shutdown` left the qube Halted with the 3 volumes its start created
       (6 LVs vs 3; arm-B1tv2 S3): the cleanup in `start()` is in `except Exception` blocks, which `CancelledError`
       skips. Same code on main.
    3. `qvm-kill` of a client whose start was starting its net qube left the net qube Paused, qrexec to it failing
       (arm-B2 S5): the net qube's start runs inside the client's task, so it is cancelled with it. Same on main.
    Signed 4.3.53/4.3.55 have none of these (arm-B0v2: kill/shutdown during an early start have no effect).
    Fixing 1-3 changes the cancellation design itself; that belongs on main first and is ben's call (C3.8 c).
C.  The held patch, unchanged (tree 23f57aaf, shape "ship" in COUNCIL/OPENQA-UPDATE-20261217-dispvm round 3).
    `cleanup()` waits for a start in progress under `startup_lock`, as `admin.vm.Remove` does. Touches only the
    regression's path; kill/shutdown during a start behave as on 4.3.53. Diverges from main by one `async with`;
    a later backport of a fixed cancellation would drop it.

Maintainers' preference: marmarek cherry-picks main fixes with `-x` (guide), which favours A2's shape. But A2 brings
three failure modes to a stable branch that has none of them today, and marmarek has asked not to push the current
packages to stable. ben asked for a fix, not a revert, and on #1005 asked that his commits stay as is with ours on top:
C keeps #1005 as is and adds one commit on top.

Decision: C for release4.3. The reply to ben explains why the cherry-picks hung (missing 0124bd1b) and lists 1-3 as
what I'd expect on main too (not tested there), so he can decide about main and a later backport.

Proof still owed for C (the orchestrator asks for the failing case and the rest of the job, before and after):
- test_016 itself doesn't hit the race on the bare-metal machine. A CPU limit on the test process (50/30/20/10 %)
  moves the limit drop, but never into the window openQA hit: at 50 % the drop came 79 ms into the start and the
  deleted preload's start then failed in libxl ("libxenlight failed to create new domain"), a second symptom of the
  same bug; at 30 % and below the drop came before the start. The openQA outcome (running untracked qube, volumes in
  use) is reproduced at user level by the net qube scenario (arm-B0z vs arm-Cz, twice each).
- Rest of the job: TC_21 and TC_20 fedora-44-xfce on both packages, TC_10 and TC_04 with the fix, all on tree
  23f57aaf (session 3 to 5). openQA job 209536 itself shows TC_04 and TC_10 passing on 4.3.55. No Whonix templates
  on that machine.
- Session 6 was stopped early: while qubesd was stopped for TC_04+TC_10 on 4.3.55, another lane's Admin API calls
  (ENTRY-XEN-20261217-ver creating e2e-xenver-*) went to our test process, its domain-add counter made
  test_010_failed_start fail (3 != 1), and our cleanup destroyed that lane's two domains. That run is no evidence;
  the incident is in perf2bm's SWAP.log. No more qubesd-stopped integration runs from this lane on shared hosts, so
  TC_20 debian-13-xfce stays untested (said in the PR's testing fold).
