# Shape review context: PERF-QUBESD-START-MORE-netvmloop (QubesOS/qubes-core-admin, base main fb2b66d8)

Tree to review: 2b2ce247b1ef0e3c5691dfdc0a17eefc654ff572 (branch netvm-loop-walk: 57bfe691 tests, ba67ded5 fix, c1ae1db1 test). Plan and round-1
answers: PLAN.md and round-1/RESPONSES.md of this item (option A: one walk-up helper for the three checks).

Owner note (C1.2):
1. Owner: qubes/vm/mix/net.py, which owns the netvm property, its setter and the domain-load loop check; the
   default_netvm setter in qubes/app.py asks the same question.
2. Existing helpers: VMCollection.get_vms_connected_to() (kept, public, no other caller in the audited Qubes
   repositories); GUI.displays_itself() in qubes/ext/gui.py is the walk-up precedent for guivm.
3. Siblings: the three membership tests "x in get_vms_connected_to(y)" (load check, _setter_netvm,
   _setter_default_netvm).
4. Places this patch changes: qubes/vm/mix/net.py (helper, setter, load check), qubes/app.py (default_netvm setter,
   import); tests in qubes/tests/vm/mix/net.py and qubes/tests/app.py.

Duplication counts (C3.7), from git grep:
origin/main: get_vms_connected_to( outside tests: 4; walk-up loops with a seen set in net.py: 0
netvm-loop-walk: get_vms_connected_to( outside tests: 1; walk-up loops with a seen set in net.py: 1

Measurements (prototype, 316 qubes, R4.4 lab, KSM off): in-process load 2078 -> 1730 ms on main, 1519 -> 1209 ms with
#1046; netvm of every qube after load identical. R4.3 bare metal count run: get_vms_connected_to calls per load of
316 qubes 313 -> 0.

style-check --kind shape: 0 failures, 0 warnings. Unit tests: test_149 three arms (main fails, fix passes, reverted
fails); black, pylint 10.00, mypy (same 3 errors as main).

Round 2 (shape, shrink, 1 blocking point) was accepted: the line pointing netvm2 back to netvm1 is gone from test_149
(round-2/RESPONSES.md). Three arms on this tree: test_149 fails on main's code, passes with the fix, fails with the fix
reverted (logs/three-arms-nv2.log). Full unit suite in the CI container: the branch fails a subset of main's failures
(main 104 failed, 982 passed, 36 errors; branch 103 failed, 987 passed, 36 errors; the one test only main failed is
TC_03_FilePool.test_004_usage, a host disk usage comparison that flaked while three suites ran on one disk).
