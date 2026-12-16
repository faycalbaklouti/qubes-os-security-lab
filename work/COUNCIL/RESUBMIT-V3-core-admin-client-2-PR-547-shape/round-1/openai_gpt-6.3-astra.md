BLOCKING: none

NON-BLOCKING:
- The smallest fix is to select the requested qube by name from the existing `admin.vm.List` reply. The diff does only that for valid replies. | Keep the production hunk.
- `QubesVM.klass` owns `_klass`. `qubesadmin/vm/__init__.py:511-515` indexes the reply and selects the matching entry once. Lines 516-517 parse and cache its class. | No duplicate lookup or new request to remove.
- I searched for `admin.vm.List`, `vm_list_data` and class lookup helpers. `VMCollection.refresh_cache` (`qubesadmin/app.py:86-120`) parses the full list but calls `vm.klass` itself at line 112. `get_blind` at lines 129-147 supplies a class only when already cached. | Neither replaces the uncached lookup.
- `test_021_klass_dom0` (`qubesadmin/tests/vm/properties.py:337-344`) uses `VMTestCase` and checks that the second entry supplies `AdminVM`. Choosing the first entry would fail. | Keep the test. No test exercises only a guard.
- A missing name now raises `KeyError` instead of `AssertionError`. The parser also accepts a reply without a trailing newline. No defaults, existing tests, cache policy or access-error fallback change. | No additional branch or deletion warranted for malformed replies.

CHOICE: n/a
VERDICT: ship
