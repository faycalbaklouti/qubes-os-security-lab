# Shape review context: PERF-QUBESD-START-MORE-sortkey (QubesOS/qubes-core-admin, base main fb2b66d8)

Tree to review: cd15dcee21f5c88c4714e8beb0e838685f9c7f4d (branch domains-sort-key: 254257db tests that pass on main, 31cad7d5 fix, 94482949 tests that
need the fix). Plan and round-1 answers: PLAN.md and round-1/RESPONSES.md of this item (option A: one sort key).

Owner note (C1.2):
1. Owner: the VM classes own the order (BaseVM, AdminVM); VMCollection.vms() (qubes/app.py) uses it for every loop.
2. Existing helpers: BaseVM.__lt__ (kept, now compares the keys), qubes.api.apply_filters (only chains filter()).
3. Siblings: QubesVM.__lt__ and AdminVM.__lt__ wrote the same order twice more; admin.vm.List sorted again.
4. Places this patch changes: qubes/vm/__init__.py, qubes/vm/adminvm.py, qubes/vm/qubesvm.py, qubes/app.py,
   qubes/api/admin.py; tests: qubes/tests/app.py (test_005_vms asserts the order; test_120 for the RemoteVM), qubes/tests/api_admin.py
   (test_002_vm_list_filter extended with qubes added out of name order, one named before dom0 and an excluded qube
   between visible ones, instead of a sixth copy of its policy-file block; test_003 for a RemoteVM; the six Admin API
   test mocks of a qube that gave __lt__ now give sort_key, so the fix commit passes on its own).

Duplication counts (C3.7), from git grep:
origin/main: def __lt__ in qubes/vm: 3; sort_key definitions: 0; sorted( over qubes in app.py and api/admin.py vm_list: 2
domains-sort-key: def __lt__ in qubes/vm: 1; sort_key definitions: 2; sorted( over qubes in app.py and api/admin.py vm_list: 1
The order (dom0 first, then by name) is written once on the branch: BaseVM.sort_key (1, name) and AdminVM.sort_key
(0, name).

Behaviour: the order is unchanged except for a RemoteVM named before "dom0", which compared as both smaller and
larger than dom0 on main (its place depended on insertion order); it now sorts after dom0. The AdminVM assert went
with its __lt__: AdminVM.qid is fixed at 0 and VMCollection.add() refuses a second qube with qid 0.

Measurements (R4.4 lab, 316 qubes, KSM off, prototype): in-process load 2078 -> 1809 ms on main, 1519 -> 1444 ms with
#1046; list(app.domains) 148 -> 78 us.

Tests: three arms (test_120 fails on main's code, passes with the fix, fails with the fix reverted;
logs/three-arms-sk4.log on this tree); every commit of the branch has the same 38 container failures in the touched modules; the
first version of the fix failed 506 more tests because six Admin API test mocks gave only __lt__, now fixed in the
fix commit; black, pylint 10.00, mypy (same 3 errors as main).

style-check --kind shape on this tree: 0 failures; WARN old-tests (11 removed test lines: test_002 and test_005 now
assert the order instead of only the contents, and the six mocks give sort_key instead of __lt__).

Round 2 (shape, shrink, 1 blocking point) was accepted: `import qubes.vm.adminvm` is gone from qubes/vm/qubesvm.py
(round-2/RESPONSES.md). On this tree: three arms as above; the full unit suite in the CI container fails the same 139
tests as main (main has one more, the flaky TC_03_FilePool.test_004_usage disk usage test); black clean, pylint
10.00/10, mypy the same 3 errors as main. An RPM built from this head is checked in the lab (functional checks and
restarts) next.
