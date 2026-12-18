# PLAN: speed up qubesd startup (QubesOS/qubes-core-admin), answering ben-grande on #855

## Problem
A qubesd restart (until the Admin API answers) takes 0.70 s with 16 qubes, 1.25 s with 116 qubes that libvirt
already knows (as after their first start) and 4.1 s with 116 never-started qubes (R4.4 nested lab, 20 runs each).
ben asked on #855 why, for a PR that speeds startup up, and whether the VM classes' `__lt__` is slow when looping
`app.domains`.

## What the profile shows (cProfile of qubesd start, 116 qubes defined in libvirt; load 1.61 s under the profiler)
- block extension `domain-load`: 0.62 s; for never-started qubes 4.0 s (each `is_running()` of a qube libvirt doesn't
  know is a libvirt call, and the handler runs `is_running()` on every qube for every qube: 12,699 lookupByUUID).
- `VMCollection` sorting: 0.47 s, 1,494 sorts, 158k `__lt__` calls. 924 sorts come from `__getitem__` by name and
  234 from `__contains__`, which iterate the sorted collection; 691 of the 924 are `app.domains["dom0"]` from the
  `default_guivm`/`default_audiovm` property defaults. Only about 330 sorts come from real loops.
- 20 `importlib.metadata.entry_points()` scans: 0.34 s under the profiler, 5.9 ms each without it (135 dists).
- imports about 0.25 s; stop (save of qubes.xml) 0.11 s.

## Options
A. Lookups without sorting: `__getitem__` (name, UUID) and `__contains__` iterate `self._dict.values()`. Two lines, no
   new state, iteration order unchanged; names and UUIDs are unique, so the order of a scan doesn't matter.
   Prototype (in-process load, 10 runs, 116 qubes): 504 -> 444 ms; `app.domains[name]` 70 -> 17 us.
B. Sort with a key in `vms()`: `(not isinstance(vm, AdminVM), vm.name)`. Loops 55 -> 31 us, load -20 ms. The order
   would then be written twice (the key and the classes' `__lt__`, which `sorted(domains)` in admin.vm.List and the
   tests still use).
C. A name index kept in `add()`/`__delitem__`: O(1) lookups, but new state, and tests write `app.domains._dict`
   directly (api_admin.py six times, vm/mix/net.py), where an index would go stale.
D. Read entry points once (cached helper): about -110 ms per start at any size. Tests patch
   `importlib.metadata.entry_points` per test (`substitute_entry_points`, TC_41_Utils_EntryPoint), so a cache needs
   clearing there too; a separate change.
E. Block handler: skip the attachment scan for backends without devices. Our queued #855 follow-up (PR prepared,
   not posted yet: "ext/block: look attachments up once per device listing") already removes that scan from
   `on_domain_init_load`; doing it here would duplicate and conflict with it.

## Maintainers' preference, with evidence
- marmarek on #827 (21 Jul), on a profile line `0.368 __lt__ qubes/vm/qubesvm.py`: "looks like significant time is
  spent on sorting the collection when iterating it (`VMCollection.vms`). How does it look if you skip sorting
  there?" Skip the sort where order doesn't matter: A.
- marmarek on #999: no "excessive micro-optimization", one place per idea: against B (order twice) and C (state).
- ben, b02b513c "Cache pure function to get entry points": he takes entry point caching when it pays (D), but it is
  another change with test-helper changes; offered in the reply with its numbers, not in this PR.

## Decision (before the 316-qube numbers)
A as the PR. B only if the 316-qube profile shows loops as a clear part of startup. D in the reply as a measured
follow-up. E stays with the queued #855 follow-up; the reply names it as the largest cost.

## Tests (repository's fixtures, qubes/tests/app.py)
1. Commit "tests: ..." passing on main: order of `app.domains` (dom0 first, then by name, not qid) in TC_90_Qubes;
   lookups and `in` by qid, name, UUID and object, and misses (KeyError, not in).
2. Fix commit.
3. Commit with the test that needs the fix: in TC_30_VMCollection, with a VM class whose `__lt__` raises, lookups by
   name and UUID and `in` still work (fails on main, passes with the fix, fails with it reverted).

## Proof
R4.4 lab: stock (main fb2b66d8) and PR built as RPMs with the repository's spec, installed interleaved (stock, PR,
stock, PR) at 116 and 316 qubes; restart until the Admin API answers (3 warm-ups, 20 runs), in-process load (10 runs),
call counts; functional checks: qvm-ls output and order identical, qubes.xml written on stop identical, lookups of
qubes by name, unit suite on main and branch (same failure set), lint as CI runs it.

## Choice after council round 1 (GPT 6.3 Astra; RESPONSES.md in round-1)
A narrowed to the name scan of `__getitem__` and to `__contains__`; the UUID and object path stays sorted, because
`add()` doesn't enforce unique UUIDs (TestVM shares one), and a scan in insertion order could return another qube
there. B, C, D dropped from this PR (D measured in the reply as a possible saving only). E stays with the queued #855
follow-up. Tests in TC_30_VMCollection with its two qubes. Proof adds a bare-metal A/B of the qubes.xml load (offline
mode, KSM-free bare-metal Qubes OS 4.3.2 dom0, stock and fix trees on PYTHONPATH, interleaved); nested restart runs
kept and labelled as nested.
