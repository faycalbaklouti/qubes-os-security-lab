BLOCKING: none

NON-BLOCKING:
- Smallest fix | Return from `update_appmenus()` before dispatch or queueing for a disposable with `auto_cleanup` set. The production diff does only that.
- State ownership | `qubesappmenusext/__init__.py:59-62` contains the sole new filter. The same function owns queueing at lines 67-73 and dispatch at lines 74-87. No handler duplicates the filter. Existing handlers still schedule the coroutine.
- Reuse | I searched for `auto_cleanup`, `update_appmenus`, `menu-update-pending-for` and the extension fixtures. `appmenus_create()` and `appicons_create()` already apply the condition at `qubesappmenus/__init__.py:307,543`. Neither provides a shared predicate. Keep `TestVM` and `TestFeatures` from `qubesappmenus/tests.py:82-113`. The existing `assertUpdateScheduled()` mocks the function under test.
- Deletions | None. `qubesappmenus/tests.py:250-262` checks the resulting queue. The supplied mutation results show that all three inputs catch distinct regressions. No test merely exercises a guard.
- Scope | The skipped update also bypasses directory initialization, copying missing `menu-items` from template defaults, desktop cache refreshes and update warnings. See `qubesappmenus/__init__.py:602-603,630-640,721-739`. Removal, existing operators, configured defaults, CLI behavior and existing tests remain unchanged.
- Evidence | Reviewed tree `7a92541d4b316c516328f37c9cf65568dc28d0cd`. The supplied CI results report 23 passing tests. The exact-tree live rerun was still pending in the supplied context.

CHOICE: n/a

VERDICT: ship
