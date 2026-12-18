# PLAN: read each entry point group once per qubesd start (QubesOS/qubes-core-admin)

Answers ben-grande on #1046 (18 Dec 10:14 UTC, "Find other such cases that could speed up qubesd start and add them
to separate PRs") and on #855 (18 Dec 10:19 UTC): "If it saves 0,1s, that is good ... Yes, separate PRs."

## Problem
Each qubesd start calls importlib.metadata.entry_points() 20 times, and every call reads and parses the metadata of all
135 installed distributions again (7 to 9 ms each in the R4.4 lab dom0, 5.9 ms on a quiet one). cProfile of one start
(316 qubes, main fb2b66d8) names the callers: 10 from the `endpoints=` generators of the QubesAdminAPI class body at
import (admin.vm.Create.*, admin.vm.CreateInPool.* and eight admin.vm.device.* methods), 1 from the AdminExtension
class body (ext/admin.py), 1 from get_extensions() and 8 from get_entry_point_one(), which ben cached per
(group, name) in b02b513c, so each new class, pool driver or device bus name still costs one full scan.

## Options
A. One cached helper in qubes/utils.py, `get_entry_points(group)` (functools.cache around
   importlib.metadata.entry_points(group=group)); get_entry_point_one() filters it by name; every other non-test
   caller (ext loading, the import-time endpoint lists, the AdminExtension decorator, admin.vmclass.List,
   admin.deviceclass.List, qubes.storage.pool_drivers()) uses it. Scans per start: 20 -> 4 (qubes.ext, qubes.vm,
   qubes.devices, qubes.storage). Prototype (fresh process, import of qubesd plus one load, 10 runs per arm,
   interleaved): 2324 -> 2217 ms on main, 1865 -> 1751 ms with #1046; import alone 177 -> 121 ms.
   Trade-off: entry points become fixed per qubesd process. A package that adds a VM class, device class or pool
   driver then needs a qubesd restart before qubesd lists or uses it. Today the API methods for VM classes and
   device classes are already fixed at import and extensions already need a restart, but a new pool driver works
   without one.
B. Same helper, used only on the startup path (import-time lists, get_extensions, get_entry_point_one); the runtime
   listings keep scanning. Same 20 -> 4, but two ways to read entry points stay, and admin.pool.ListDrivers would list
   a driver that admin.pool.Add then fails to find (KeyError from the cached get_entry_point_one, an unhandled
   exception in qubesd).
C. Read all entry points once (importlib.metadata.entry_points() without a group, cached) and select groups from it:
   1 scan instead of 4 (about 18 ms more), but each select() walks every entry point of all 135 distributions, and
   the test helper substitute_entry_points has to change its signature.

## Maintainers' preference, with evidence
- ben, b02b513c (June 2026) "Cache pure function to get entry points ... reimports the same information over and over":
  he treats entry point lookups as fixed for the process and caches them. A extends his cache to the scan itself.
- marmarek on #999: one place per idea, no duplicated logic: A (one reader) over B (two readers).
- Repository guide: tests in the module's fixtures; TC_41_Utils_EntryPoint in qubes/tests/init.py already covers
  get_entry_point_one().

## Decision
A. Behaviour stays the same except the trade-off above, which the PR text states in one sentence.

## Tests and commits
1. Fix commit: the helper and its callers, plus the two test helpers that patch importlib.metadata.entry_points and
   so must clear the new cache (qubes.tests.substitute_entry_points on enter and exit; TC_41_Utils_EntryPoint in
   setUp and cleanup). Without them the fix commit alone fails the suite, so they can't come later.
2. Commit "tests: ...": in TC_41_Utils_EntryPoint, two lookups of different names in one group read the group once
   (fails on main: two calls; passes with the fix; fails with the fix reverted).

## Proof
R4.4 lab (316 qubes, KSM off): RPMs of main and of the branch built with the repository's spec, installed in turn;
50 restarts per arm until the Admin API answers, interleaved in rounds; count of entry_points() calls per start;
qvm-ls output, admin.vmclass.List, admin.deviceclass.List, qvm-pool drivers and one qube start identical.
R4.3 bare metal (KSM off, read-only): release4.3 with and without the fix on PYTHONPATH, a fresh process per run that
imports qubesd and loads a copy of qubes.xml in offline mode, 50 runs per arm, interleaved.
Unit suite and CI lint on main and the branch.

## Choice after council round 1 (GPT 6.3 Astra; RESPONSES.md in round-1)
A, kept: one cached reader, qubes.utils.get_entry_points(group), for every non-test caller; ben asked for the
one-time read on #855, and no package Qubes ships can use a new entry point without a qubesd restart today (spec
evidence in RESPONSES.md). Changed: substitute_entry_points patches qubes.utils.get_entry_points instead of
importlib.metadata.entry_points, so substituted groups never enter the real cache; TC_41_Utils_EntryPoint clears
both caches; the new test checks that each name loads its own class and that the group is read once. The fixture
changes go with the fix (they refer to the new function); the new test is its own commit.

