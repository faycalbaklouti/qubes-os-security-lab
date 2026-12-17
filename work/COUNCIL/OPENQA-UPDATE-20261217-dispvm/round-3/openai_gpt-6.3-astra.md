BLOCKING: none

NON-BLOCKING:
- Smallest fix | Hold the existing startup lock across the membership check, stop and removal in `DispVM.cleanup()`. The production diff does only that.
- State ownership | `QubesVM.start()` owns startup serialization (`qubes/vm/qubesvm.py:1407`). `qubes/vm/dispvm.py:979` acquires that lock once, `:980` checks membership, `:983` stops the disposable, and `:985-988` retain the two mutually exclusive deletion paths. The similar failure handler at `:1004-1011` predates this patch.
- Existing helpers | I searched for `startup_lock`, `cleanup()`, `_delete_domain()`, `kill()` and the disposable test fixtures. `admin.vm.Remove` uses the same lock (`qubes/api/admin.py:1370`). `_delete_domain()` already owns removal (`qubes/vm/dispvm.py:948`). The test reuses `TC_00_DispVM` and `mock_coro` (`qubes/tests/vm/dispvm.py:53,106`).
- Deletions | None. `qubes/tests/vm/dispvm.py:1013-1022` schedules cleanup once, checks that the disposable remains registered without an early kill, then verifies removal after release. It exercises ordering rather than a guard. The supplied results show it fails on the base and passes with the fix.
- Scope | Concurrent cleanup calls now serialize too. No operators, defaults, deletion rules, public signatures or existing tests change. I verified tree `23f57aaf3d3363d80e07861b4572fba37be0612f` against the stated base. `git diff --check` passed. I did not rerun the tests.

CHOICE: n/a

VERDICT: ship
