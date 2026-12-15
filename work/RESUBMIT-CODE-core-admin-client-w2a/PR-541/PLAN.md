# Plan: QubesOS/qubes-core-admin-client#541, revision of the code

Author of this plan and of any new code: Claude Opus 5.5 (the writer gate's choice while Fable 5.2 and 5.1 are
unavailable). The posted commit 873d64a6 was also written by Claude Opus 5.5.

## Problem

After `connection-established` (each start of a tool that listens to events, and each qubesd restart),
`QubesBase._invalidate_cache_all()` drops the cached power state of every existing `QubesVM` object, and
`VMCollection.refresh_cache()` passes the `state=` field of the next `admin.vm.List` reply only to objects created
after it (`get_blind()`). So qvm-start-daemon and the domains widget make one `admin.vm.CurrentState` call per qube
when they read power states after they connect. The posted commit fills the empty caches from the reply; it also
carries a tool `Co-authored-by` trailer, which the 14 Dec rules forbid, so the commit is replaced in any case. This
plan decides what the replacement contains.

## Owner

`VMCollection.refresh_cache()`: it parses the reply into `_vm_dict` and reconciles the existing objects with it in
one loop (drop removed, drop changed class, follow a rename). `get_blind()` already hands the reply's state to new
objects. The state itself is `QubesVM._power_state_cache`, kept up to date by `EventsDispatcher` through
`QubesBase._update_power_state_cache()`. Places this patch will change: `refresh_cache()` only.

## Options

A. Keep the posted code: a second loop over `_vm_objects` after the reconcile loop, inside
   `if self.app.cache_enabled:`, with a five-line comment and a `typing.cast`; three tests (52 lines).
B. The same behaviour as one more branch of the existing reconcile loop: an object that stays and has nothing cached
   takes its state from the reply. No `cache_enabled` guard: with caching off the reply's `state` is already dropped
   a few lines above, which is what `get_blind()` relies on too. No cast (the attribute is untyped). Two tests: the
   fill (fails on `main`) and a cached state that is kept (fails if the fill overwrites it).
C. Elsewhere. (1) Drop the objects in `_invalidate_cache_all()` so that `get_blind()` creates them again: breaks
   object identity, since qvm-start-daemon and the widgets hold VM objects across events. (2) Let `get_power_state()`
   read the collection's `_vm_dict`: the list can be older than events applied since, and a VM object would read the
   collection's private state. Both rejected.

## Trade-offs

B is about 5 non-test lines instead of 12 and loops over the objects once, as `main` does. In B a renamed object
isn't filled; it reads its state with one call, as today. The third test of A feeds a reply without `state=`, which
current qubesd never sends (`vm_list()` in qubes/api/admin.py always writes `state=`); with `.get()` that case
behaves like `get_blind()`, so the test checks a guard, not a behaviour (C4.3).

## What the maintainers would prefer, with evidence

- Marek added the list-to-cache path in 79c7392 ("admin.vm.List returns a power state, so the cache can be
  populated early"): `get_blind()` reads `.get('state')` without a guard, tested by two tests in `TC_00_VMCollection`
  (test_010, test_011). B extends that path to existing objects in the same form; its tests go next to those.
- The repository guide: "Every property read is an Admin API call. Keep the common path cheap" (#499).
- Marek on our core-admin #999: "This now iterates 3 times over the rules"; C3.7: one pass, not two.

## Base and message

New commit on current `main` e0746d6 instead of 9bd168a: `main` has 38dc70d since, which fixes a pylint failure that
CI reports on every branch based on 9bd168a; `refresh_cache()` is unchanged between the two. Commit message rewritten
in the repository's form (body of a few lines, no tool trailer).

## Proof

The PR claims a live result (127 -> 0 `admin.vm.CurrentState` calls in the 30 s after `systemctl restart qubesd`).
The re-proof uses the same recipe as the posted one on the bare-metal Qubes OS 4.3.2 host: whole `main` stack as
RPMs, with qui-domains and `qvm-start-daemon --all --watch` running, counted by qubesd's `--log-dom0-call`; three
arms (`main`, this commit, `main` again) and the same regression check.

## Choice

B, pending this council round.
