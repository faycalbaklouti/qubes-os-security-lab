# PERF-QUBESD-STARTUP-20261217 notes

Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, lane.conf; Fable unavailable at start, family.note).
Request: ben-grande on QubesOS/qubes-core-admin#855 (17 Dec 10:14 UTC): study why a qubesd restart takes so long,
benchmark, open a PR that speeds up qubesd startup; check whether the VM classes' `__lt__` is slow when looping
`app.domains`, and how to fix it. Maintainer priority.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, qubes-maintainer-review,
clear-human-communication 2026-12-17T22:00Z
guide read: qubes-core-admin 2026-12-17T22:00Z (repos/qubes-core-admin.md and families/core-admin.md)

## Duplicate check (22:00-22:06 UTC)
No duplicate: logs/dup-check.log. marmarek asked the same question on #827 (21 Jul): "looks like significant time is
spent on sorting the collection when iterating it (`VMCollection.vms`). How does it look if you skip sorting there?"
Nobody changed the sort since.

## Base and lab
- Upstream main fb2b66d8a11b8d11ded97decce978ce9b18c6f28 (git ls-remote 22:04 UTC).
- Lab pqs on aws: qcow2 overlay on the stopped R4.4 lab image of PERF-855-BEN (/srv/e2e/p855/vm/p855.qcow2, left
  unmodified; note IN-USE-AS-BACKING-FILE.txt there). lab-capacity.sh (tracker ops/tools copy, the /srv/e2e/scripts
  path doesn't exist on aws): `CAPACITY OK host=<cloud-host> private_labs=1/5 load=0.65/24 mem_avail=96G need=18G`.
- Booted 22:07 UTC, dom0 ready after 66 s; 8 vCPU, 16 GiB, guest RAM not KSM-mergeable (mem-merge=off), host KSM
  run=0, dom0 KSM run=0. dom0 boot_id 744a8e9c-d44b-4c5a-8c98-4ddb9b68f25f.
- dom0: qubes-core-dom0-4.4.1-1.99.fc41 (weekly devel ISO 2026-12-06 plus the R4.4 current-testing state of the
  p855 image), python3-3.13.9, xen 4.22.0, libvirt 12.8.0. 15 qubes defined plus one preloaded disposable.

## Code read on main (owner note, C1.2)
1. Owner: `VMCollection` in qubes/app.py holds the qubes (`_dict`, qid -> qube) and defines iteration order and
   lookups. `vms()` (also `__iter__` and `values`) returns `iter(sorted(self._dict.values()))`, so every loop over
   `app.domains` sorts through `QubesVM.__lt__` -> `BaseVM.__lt__` (two `name` property reads per comparison);
   `AdminVM.__lt__` puts dom0 first. `__getitem__` by name or UUID and `__contains__` loop `for vm in self`, so each
   lookup sorts first, then scans.
2. Existing helpers: `self._dict` (qid index), `qids()`, `names()`; nothing indexes names.
3. Siblings: `get_vms_based_on`, `get_vms_connected_to`, `get_new_unused_dispid` loop `self` (sorted);
   `add()` calls `value.qid in self` and `value.name in self`.
4. Load path (`Qubes.load`): stage 2 `domains.add()` per qube (two `in` checks each); stage 4 `load_properties` per
   qube, each VMProperty (template, netvm, default_dispvm, ...) resolves its name with `app.domains[name]`;
   stage 5 fires `domain-load` per qube. qubesd then runs `stop_storage()` (a task per halted qube) and opens the
   sockets; on SIGTERM it saves qubes.xml before exiting, so a restart includes one save.
qubes.xml is written in iteration order, so on load the dict is already sorted and timsort needs about N
comparisons per sort: each loop or name lookup is O(N), and load is O(N^2) in lookups.

## Measurements before any change (installed qubes-core-dom0-4.4.1-1.99, lab pqs, results/ in dom0 /root/pqs)
restart = `systemctl restart qubesd` until `qvm-ls --raw-list` answers, 3 warm-ups + 20 runs, median (min-max) ms:
| scene | total | stop | start | answer | in-process load (10 runs) |
|---|---|---|---|---|---|
| 16 qubes (4 running) | 701.0 (661.3-778.4) | 91.5 | 469.9 | 132.5 | 72.8 (68.1-76.5) |
| 116, 100 never started | 4105.4 (3966.5-4957.7) | 126.0 | 3809.1 | 162.4 | 3063.7 (3014.7-3151.0) |
| 116, all defined in libvirt | 1251.3 (1189.4-1287.5) | 114.5 | 986.2 | 136.0 | 516.7 (498.3-534.7) |
| 316, all defined in libvirt | 2840.8 (2749.5-3041.0) | 159.7 | 2528.2 | 142.8 | 1973.5 (1914.0-2002.9) |
Where the time goes (qubesd under cProfile, profile-*.txt): with never-started qubes the block extension's
domain-load (`get_device_attachments()` runs `is_running()` on every qube for every qube; a qube libvirt doesn't know
costs a lookupByUUID each time: 12,699 calls at 116 qubes) is 4.0 of 5.1 s; that handler is changed by our queued
#855 follow-up (f639630e), so not here. With defined qubes (116): block 0.62 s, VMCollection sorts 0.47 s (1,494
sorts, 158k `__lt__`), entry_points 0.34 s (20 scans, 5.9 ms each unprofiled), property defaults 0.28 s.
Sorting lookups (116 defined, qubesd profile): default_guivm lambda 461, default_audiovm lambda 230, VMProperty set
121, get_vms_connected_to 106 (object key) of 924; `__contains__` 234 more sorts.

## Prototype, methods swapped in-process (proto.py), load ms median (min-max), 10 loads each
| variant | 116 defined | 316 defined |
|---|---|---|
| stock | 503.6 (492.5-531.9), 512.5 | 1942.4 (1890.7-2048.3), 1941.6 |
| name lookups + in (chosen) | n/a | 1521.6 (1497.1-1615.5), 1531.1 |
| + UUID lookups | 444.0 (432.6-467.5) | 1471.9 (1418.2-1531.3) |
| sort key only | 485.2 (467.5-501.3) | 1663.1 (1589.3-1704.5) |
| both | 437.9 (427.1-460.6) | 1372.8 (1346.6-1443.6) |

## Council round 1 (plan): blocking, 2 points, both accepted (round-1/RESPONSES.md)
Fix narrowed to the name scan and `__contains__` (UUIDs aren't unique by construction); bare-metal A/B added.

## Branch perf-qubesd-startup (Claude Opus 5.5)
03d729bf tests (pass on main), 8df78ecc fix (qubes/app.py +5 -2), e906ab5a test that needs the fix.
Duplication (C3.7): `for vm in self._dict.values()` 0 places on base, 2 on head (the name scan, `__contains__`);
both replace `for vm in self`, no new helper. Changed non-test lines: 7.
Three arms (logs/three-arms.log): new test fails on main's code (AssertionError), passes with the fix, fails with it
reverted; TC_30_VMCollection passes at every commit (11, 12, 12, 13).
Unit suite in the CI container: main 983 passed / 103 failed / 36 errors, head 985 / 103 / 36; failure sets
identical (139 lines each; container lacks pools, loop devices, mkfs.xfs, the testclass entry point).
Lint as CI: black clean, pylint 10.00/10 on both; mypy the same 3 errors on main and head (identical output).
release4.3: VMCollection identical; the fix cherry-picks cleanly (c43785e5 on d092db8b).
