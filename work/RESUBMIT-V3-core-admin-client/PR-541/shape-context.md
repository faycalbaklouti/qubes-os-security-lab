# Shape review input: QubesOS/qubes-core-admin-client#541, rebased onto main 5045a7b

Base: main 5045a7bb0ea811a5b9f75b17c20086b26b2992ae, which merged #445 (`refactor VMCollection`) on 17 Dec 2026. Branch head 6ae22af73fd469793a8a04966d50c2991d8ebedb, tree 63b99eb1cc0b9277092e34c03a778c45aaed54f1. Three commits: a test that passes on the base (711a7df), the fix (456f758), a test that needs the fix (6ae22af), the repository's rule since 15 Dec: tests in their own commits.

Symptom: at start and after every qubesd restart (`connection-established`), qvm-start-daemon and the domains widget make one `admin.vm.CurrentState` call per qube they handle, although the `admin.vm.List` reply they fetch first carries `state=` for every qube. On main 5045a7b, `QubesBase._invalidate_cache_all()` still sets `_power_state_cache = None` on every existing object, and `VMCollection.refresh_cache()` gives the listed state only to objects it creates (the `QubesVM(..., power_state=power_state)` call).

`git diff --shortstat origin/main`: 2 files changed, 40 insertions(+) (4 non-test lines, 36 test lines).

pr-current.diff is the PR's current diff (posted head 3e3dbeb on e0746d6, before #445): the same 40 lines in the old loop, which no longer applies. main-excerpt.py shows `VMCollection`, the two cache helpers of `QubesBase`, `QubesVM.get_power_state()` and `EventsDispatcher.handle()` on main 5045a7b, so the owner and every place that touches `_power_state_cache` can be checked.
