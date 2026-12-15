# Plan: QubesOS/qubes-core-admin-client#541, revision of the code

Author of this plan and of the new code: Claude Opus 5.5 (the writer gate's choice while Fable 5.2 and 5.1 are
unavailable). The posted commit 873d64a6 was written by Claude Opus 5.5 too. Second version of the plan: it answers
the two critiques of round 1 (`round-1/RESPONSES.md`; the third critic of that round never finished).

## Problem

The domains widget and qvm-start-daemon ask qubesd separately for the power state of each existing qube they read
after they reconnect (at their start and after each qubesd restart). The `admin.vm.List` reply they just fetched
already carries that state, but the client uses it only for VM objects created after the reply. The posted commit
also carries a tool `Co-authored-by` trailer, which the 14 Dec rules forbid, so its commit is replaced in any case.

## Owner note (C1.2)

1. Owner: `VMCollection.refresh_cache()` in qubesadmin/app.py. It parses the reply into `_vm_dict` and reconciles the
   existing objects with it in one loop (drop removed, drop changed class, follow a rename). The state itself is
   `QubesVM._power_state_cache`, kept by `EventsDispatcher` through `QubesBase._update_power_state_cache()`.
2. Reused: `get_blind()` already takes `self._vm_dict[item].get("state")` for new objects (79c7392, Marek); with the
   cache off, `refresh_cache()` already drops `state` from the reply, so no second `cache_enabled` check is needed.
3. Siblings: `_invalidate_cache_all()` (connection-established) and `clear_cache()` empty the caches;
   `get_power_state()` asks qubesd only when the cache is empty.
4. Places this patch will change: one branch at the end of the existing reconcile loop in `refresh_cache()`.
   C3.7 count, "loops over `_vm_objects` in `refresh_cache()`": 1 on main, 2 on the posted head, 1 on this plan.

## Options

A. Keep the posted code: a second loop after the reconcile loop, inside `if self.app.cache_enabled:`, a five-line
   comment, a `typing.cast`; three tests (52 lines).
B. One more `elif` in the existing loop: an object whose name and class are unchanged and that has nothing cached
   takes the state from the reply. Two-line comment on why a cached state wins. Tests: the fill, with two different
   list replies so the test proves the second reply reaches the original objects without `admin.vm.CurrentState`;
   and a state set by an event that the fill must not overwrite.
C. Elsewhere: drop the objects on reconnect (breaks object identity, test_012), or let `get_power_state()` read
   `_vm_dict` (older than events applied since). Rejected.
D. Withdraw, as our core-admin #1007 was withdrawn. Rejected: Marek is processing these PRs (PipelineRetry on 15 Dec,
   03:05 UTC) and the guide asks for fewer Admin API calls on the common path (#499); the gain is shown live.

## Trade-offs

B is 5 changed non-test lines instead of 12 and one pass over the objects, as on main. B doesn't fill a renamed
object, which can't occur: `name` is `write_once=True` in qubesd (qubes/vm/__init__.py, since 9f88fa7f, 2017). A's
third test feeds a reply without `state=`, which qubesd never sends (`vm_list()` in qubes/api/admin.py always writes
`state=`): it tests a guard, so it goes (C4.3).

## What the maintainers would prefer, with evidence

- 79c7392 (Marek): the list reply fills the power-state cache, with `.get("state")` and no guard.
- #499 (Marek): "it makes the common case execute yet another requests".
- core-admin #999 (Marek): "This now iterates 3 times over the rules": one pass, not two.
- Commit subject in the file's history style, no `app:` prefix (79c7392 "Cache power state when caching is enabled").

## Must keep working (C1.5)

Object identity across refreshes (test_012); a changed class drops the object; with the cache off nothing is cached
(test_011); a state set by an event survives a later refresh; connection-established still empties every cache;
both tools reconnect after a qubesd restart and react to later power changes; `qvm-ls` shows the right states.

## Base, tests, proof

- One commit on current `main` e0746d6 (refresh_cache() is the same as on 9bd168a; main has 38dc70d for pylint).
- CI's two jobs in the CI image (same digest as GitLab's): pylint, and `python3 -m build` plus `xvfb-run
  ./run-tests` with ENABLE_SLOW_TESTS=1, on main and on the commit. Three arms of TC_00_VMCollection.
- Live: bare-metal Qubes OS 4.3.2 (KSM off in dom0), whole `main` stack as RPMs under the host's lock: qubes-core-dom0
  main, client main, this commit, main again. In each arm qui-domains and `qvm-start-daemon --all --watch` run on the
  library, qubesd is restarted, and qubesd's `--log-dom0-call` log counts dom0 calls for 30 s. Then the regression
  checks: both tools alive, a throwaway qube started and stopped (qvm-start-daemon starts its qubes-guid), `qvm-ls`
  states right. New counts are reported on their own, not mixed with the posted run.

## Choice

B.
