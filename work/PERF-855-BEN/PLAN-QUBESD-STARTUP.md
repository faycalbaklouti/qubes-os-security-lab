# PLAN-QUBESD-STARTUP: ben's separate request on #855 (17 Dec), for the orchestrator

Written by PERF-855-BEN (Claude Opus 5.5) as a plan only; this lane does not start the work.

## The request, verbatim (QubesOS/qubes-core-admin#855, issuecomment 7802603899, 17 Dec 10:14 UTC)

> > qubesd load 	312 XML reads 	26 reads
>
> Related to qubesd restart, but unspecific to this PR, study why does a qubesd restart takes so long, benchmark and
> open a PR that can help speed up qubesd startup. There are also other points of speed improvements on qubesd, please
> check if VM classes `__lt__` is slow and how to fix it, this is noticeable when looping `app.domains`.

A maintainer asked for it, so the stop on non-security work doesn't apply. Performance item: `[perf:...]`, separate
PR(s) on QubesOS/qubes-core-admin, measured on R4.4 as ben asked on 17 Dec ("always do against R4.4").

## What the code shows (main fb2b66d8, read 17 Dec)

1. `VMCollection.__iter__` and `values` are `vms()`, which returns `iter(sorted(self._dict.values()))`
   (qubes/app.py:790-798). Sorting uses `QubesVM.__lt__` (qubes/vm/qubesvm.py:1326), which checks for AdminVM and
   then calls `BaseVM.__lt__` (qubes/vm/__init__.py:316): `self.name < other.name`, two `qubes.property.__get__`
   calls per comparison. Every loop over `app.domains` therefore makes about N log2 N Python-level comparisons.
   The docstring says "vms are sorted by qid"; the order is in fact dom0 first, then by name.
2. `VMCollection.__getitem__` with a name or a UUID, and `__contains__`, loop `for vm in self` (qubes/app.py:838-858,
   875), so each name lookup sorts the whole collection first. Name lookups are everywhere: VMProperty values
   (template, netvm, default_dispvm, management_dispvm, guivm, audiovm, ...) resolve through `app.domains[name]`
   while qubes.xml loads, so load time grows faster than N log N.
3. `domain-load` handlers of the extensions run once per qube at load. The block extension's handler read every
   running qube's XML for every qube on main (312 XMLDesc calls with 13 running qubes on the R4.3 host); the #855
   work cuts that to one pass per backend that has devices (26). Other extensions' handlers (usb-proxy, gui, audio,
   core-features, ...) are not profiled yet.

## Method (repeatable, R4.4)

- Where: an R4.4 lab (the p855 lab on aws if still up, or an overlay of aws4's base-r44dev image); nested, so the PR
  states it. Two scales: the default install (about 12 qubes), and the same with 100 and 300 extra halted AppVMs
  created by a script (`qvm-create` in a loop), to show how load time grows with N.
- Timed: (a) `systemctl restart qubesd` until `qvm-ls --raw-list` answers, 3 warm-ups, 20 runs, median and min-max;
  (b) `qubes.Qubes()` load in a separate process on a copy of qubes.xml, with cProfile (top functions by cumulative
  and own time) and counts of `__lt__` calls and `VMCollection.__getitem__` calls; (c) a loop over `app.domains`
  and a name lookup, timed with timeit, at each N.
- Before/after: stock qubes-core-dom0 from rdevel current-testing vs the same plus the PR, RPMs built with the
  repository's spec (bench/build-core-dom0-r44.sh in this lane), installed and interleaved (stock, PR, stock, PR).

## Fix options (to be chosen after the profile)

1. Sort with a key in `vms()`: `sorted(..., key=lambda vm: (not isinstance(vm, AdminVM), vm.name))` gives the same
   order with N key computations instead of N log N `__lt__` calls. Small, no new state.
2. Look names and UUIDs up without sorting: `__getitem__` and `__contains__` loop over `self._dict.values()`;
   names and UUIDs are unique, so the order doesn't matter there. O(N) instead of O(N log N) per lookup. Small.
3. A name index kept on add, delete and rename (`property-set:name`): O(1) lookups, but new state that every
   rename path must keep in step. Only if 1 and 2 leave load time dominated by lookups.
4. Startup-specific: profile the domain-load handlers and fix the costliest one the way #855 fixed the block handler.
Maintainers' preference, with evidence: no extra state or passes, no micro-optimisation without a measured gain
(marmarek on QubesOS/qubes-core-admin#999: "excessive micro-optimization"); so 1 and 2 first, each only if the
profile shows it, with the before/after numbers in the PR's testing spoiler.

## Tests

Unit tests in qubes/tests/app.py beside the existing VMCollection tests: iteration order unchanged (dom0 first, then
by name), lookups by qid, name, UUID and object, `in` for each key kind, a renamed qube found by its new name. Tests
in their own commits (before the fix where they pass on main).

## Risks

Callers may rely on the iteration order (option 1 keeps it exactly). `__contains__` compares a key with the qube,
its qid, name and UUID; option 2 keeps that. Benchmarks in a nested lab can exaggerate or hide gains; report call
counts beside times.

## Not in this plan

Anything in the #855 PR (device caches). The client side (qubesadmin) of `qvm-ls` and the widgets.
