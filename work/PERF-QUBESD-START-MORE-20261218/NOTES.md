# PERF-QUBESD-START-MORE-20261218 notes

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, lane.conf; Fable unavailable at start, family.note).
Request: ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC): "Find other such cases that could speed up
qubesd start and add them to separate PRs. Even if the mehtod is not slow, also consider that it may be called several
times, as it was done for `__lt__` in this case." Resume note (orchestrator, 10:35 UTC): ben on #855 (10:19 UTC) wants
two of them as separate PRs first: the one-time entry point scan (about 0.1 s counts as worthwhile) and a sort key for
`vms()` with tests that pin the order admin.vm.List and other callers rely on. Maintainer priority.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-18T10:30Z
guide read: qubes-core-admin 2026-12-18T10:31Z (repos/qubes-core-admin.md and families/core-admin.md)
rules read: BRIEF, PROOF-RULES, EXP-RULES, REVIEW-RULES, ISSUE-FIX-RULES, CLARITY-RULES 2026-12-18T10:31Z

## Base
- Upstream main fb2b66d8a11b8d11ded97decce978ce9b18c6f28 (clone 10:32 UTC, same as the earlier lane's base);
  release4.3 d092db8bd99f77b08eefa6e63e39b3313c26db34 (version 4.3.55).
- Not to touch: #1046 (REV-1046-BEN revises its text), #1047's scope (qubes/ext/block.py and qubes/ext/pci.py listings,
  including the block extension's domain-load cost).

## Duplicate check (10:33-10:36 UTC): logs/dup-check.log
No PR or issue, ours or anyone's, on the entry point scans, a sort key in vms(), or the netvm and guivm loop checks at
load. Related: #827 (marmarek asked about the sort in VMCollection.vms, Jul), #849 (ben, merged: memoize API methods),
#165 (qubesuser 2017, open, stale: property_list caching and other property-path changes; a property-path candidate
must be checked against it). The last qubes-issues query hit the search rate limit; rerun later.

## Lab and hosts
- Lab pqm on aws: qcow2 overlay /srv/e2e/pqm/vm/pqm.qcow2 on /srv/e2e/p855/vm/p855.qcow2 (base unmodified; note
  IN-USE-AS-BACKING-FILE.txt in /srv/e2e/p855). lab-capacity.sh 18: CAPACITY OK (private_labs 0/5, load 1.33/24,
  mem_avail 57G). Booted 10:37 UTC, dom0 ready after 71 s; 8 vCPU, 16 GiB, mem-merge=off; host KSM run=0, dom0 KSM
  run=0; dom0 boot_id 7f361de6-ea16-4165-93bd-70a1f47b6824; qubes-core-dom0 4.4.1-1.99, python3 3.13.9, xen 4.22.0,
  libvirt 12.8.0. 300 halted AppVMs e2e-pqs-000..299 created (same composition as the earlier lane's 316-qube
  qubes.xml) and defined in libvirt with define-qubes.py; 4 qubes running (sys-net, sys-firewall, sys-usb, a
  preloaded disposable).
- Bare metal: amd1bm chosen (11:37 UTC xentop: dom0 25% CPU and no other domain; perf3bm dom0 121% plus a Windows qube
  52%; perf2bm Tor Browser GUI batch with LOCK.display). Read-only runs, no lock taken (no dom0-global change);
  REV-1045-BEN held /root/e2e/LOCK and swapped qubes-core-dom0 during the run (SWAP.log 11:54 and 12:02 UTC); one stock
  run of 750 printed no result (KeyError 'AppVM' during a swap) and is left out.

## Owner notes (C1.2) and duplication counts (C3.7)
- Entry points: owner qubes.utils (get_entry_point_one and its per-name cache, ben b02b513c). Places: utils.py,
  ext/__init__.py, ext/admin.py, api/admin.py (12 call sites), storage/__init__.py; test helpers substitute_entry_points
  and TC_41. importlib.metadata.entry_points( outside tests: 16 on base, 1 on head (the reader). The 8 device-method
  generators are 8 on base and 8 on head (each now reads the cached group).
- Sort key: owner the VM classes (BaseVM, AdminVM) and VMCollection.vms(). def __lt__ in qubes/vm: 3 on base, 1 on
  head; sort_key definitions 0 -> 2 (BaseVM, AdminVM override); sorts of qubes in vms() and admin.vm.List: 2 -> 1.
  import qubes.vm.adminvm in qubesvm.py kept although its only use went with QubesVM.__lt__: six modules (ext/pci.py
  and five test modules) use qubes.vm.adminvm without importing it.
- Netvm loops: owner qubes/vm/mix/net.py (netvm property, setter, load check); app.py's default_netvm setter asks the
  same question. get_vms_connected_to( outside tests: 4 on base (definition + 3 membership tests), 1 on head (the
  definition); walk-up helpers in net.py 0 -> 1.

## Review findings triaged (C3.8)
- Entry points round 1 (plan): 4 blocking -> 1 rejected with package evidence, 3 accepted (fixtures, selection test).
  Round 2 (shape): ship; non-blocking evidence point fixed in the evidence (three-arms-ep2.sh, clean main arm).
  shortstat 7 files, +64 -44 before and after round 2.
- Sort key round 1 (plan): 3 blocking -> 2 accepted (filtered admin.vm.List test, RemoteVM test), 1 rejected with code
  evidence (AdminVM qid fixed at 0 and add() refuses a second qid 0). Before the shape round the full module run
  found 506 more failures at the fix commit (six Admin API test mocks gave only __lt__; a TypeError in vms() left
  objects alive and failed the leak check of every later test): fixed in the fix commit (outcome a). The extra
  admin.vm.List test was folded into test_002 instead of a sixth copy of its policy block (style-check test-copy).
- Netvm round 1 (plan): 2 blocking accepted (indirect default_netvm test, iteration-guard test). Round 2 (shape):
  shrink, 1 blocking accepted (outcome a): one test line removed; shortstat +84 -5 -> +83 -5. Round 3 (shape): ship.

## style-check WARN answers
- Entry points shape: size 61 (12 call sites, one call each); same-stmt (the 8 device generators exist on main too, one
  per API method, each now reads the cached group); old-tests (substitute_entry_points now patches the cached reader).
- Sort key shape: old-tests 11 (test_002 and test_005 now assert the order; six mocks give sort_key).
- Netvm shape: none.
- Commit messages: all 0 warnings (ep-1's long sentence split before committing).


## Evidence record
- Unit, CI container (localhost/qubes-ci-ca, Python 3.15, pytest): full suite on main 104 failed / 982 passed / 36
  errors; entry points 103 / 984 / 36; netvm 103 / 987 / 36; sort key (final head 94482949) 103 / 985 / 36. Failure
  sets of the branches equal main's except TC_03_FilePool.test_004_usage (host disk usage changed between two reads
  while three suites shared the disk; failed only on main).
- Three arms: entry points with clean bases (three-arms-ep2.log: main plus the test commit fails "Called 2 times",
  fix passes, reverted fails); sort key on the final tree (three-arms-sk4.log); netvm on the final tree
  (three-arms-nv2.log). Every commit of every branch has the same failure count in its touched modules as the
  tests-only or base commit.
- Lint (CI commands): black clean, pylint 10.00/10, mypy the same 3 errors as main, on all three heads.
- R4.4 lab restart A/B (ab-main4, 11:46-12:15 UTC): stock, ep, sk, nv, 5 rounds x (1 warm-up + 10 restarts), order
  rotated; then checks per arm. ab-on1046 (12:15-12:28 UTC): #1046 (pqspr, tree 12a7c7a7 = #1046 head f191e17f) and
  #1046 + sort key (pqm1046sk). ab-sk2 (12:28-12:31 UTC): RPM of the final sort key head (pqmsk2), 10 restarts and the
  checks. Original package restored after each set (rpm -V: only the mode of /var/run/qubes, as for the earlier lane).
- RPMs: built with build-core-dom0.sh (repository spec, Fedora 41 container, Qubes devel repo checked with its key);
  pqsmain (fb2b66d8) and pqspr (#1046) reused from PERF-QUBESD-STARTUP-20261217 after checking SOURCE_COMMIT and
  sha256; pqmep af882cdb, pqmsk 074476df (before the restructure and the import removal; non-test code differs from
  the final head only by the qubesvm import), pqmnv 33292fd6 (final non-test code; test_149 one line longer),
  pqm1046sk e1ac4926, pqmsk2 94482949 (final).
- R4.3 bare metal (amd1bm, 11:44-12:06 UTC): bm-ab2.sh, 5 arms x 3 sizes x 50 runs, read-only.
- R4.4 lab import and load (lab-inproc.sh, after 12:31 UTC): 6 arms x 3 sizes x 50 runs, read-only for qubesd.


## Cleanup (18 Dec)
- 12:50 UTC: lab VM stopped (qemu SIGTERM, ssh mux closed), /srv/e2e/pqm removed, note on p855 removed; p855.qcow2
  untouched (mtime 17 Dec 18:28).
- 12:52 UTC: /root/e2e/PERF-QUBESD-START-MORE-20261218 on amd1bm removed after its bm-ab.log was copied (sha256 equal).
  No lock taken there, no SWAP.log line.
- 13:16 UTC: /srv/lanes/PERF-QUBESD-START-MORE-20261218/{src,rpms,tmp} removed (clones, 9 worktrees, RPMs, scratch).
  out/ stays as the lane record; it is mirrored to the lane folder on the lab host.

2026-12-18T13:41:39Z hold fix 1 done: tables as Markdown in entrypoints, sortkey and #1049 edit item; prose rounds 2 clean; see SUMMARY.md
