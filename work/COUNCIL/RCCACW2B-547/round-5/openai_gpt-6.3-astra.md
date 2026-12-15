BLOCKING: none

NON-BLOCKING:
- Smallest fix | Select the requested qube's record from the existing `admin.vm.List` reply before reading its class. The production diff does only that.
- State ownership | `QubesVM.klass` owns the cached class. `qubesadmin/vm/__init__.py:511-515` indexes the reply and selects the record once. Lines 516-517 parse and cache its class. No other changed site computes it.
- Reuse | I searched the reviewed tree for `admin.vm.List`, `vm_list_data`, class lookups and list parsers. `VMCollection.refresh_cache()` at `qubesadmin/app.py:86-112` uses the same record format but refreshes the collection and calls `vm.klass` itself. It isn't a reusable parser. The test uses the existing `VMTestCase` and `expected_calls` fixture.
- Deletions | Keep both hunks. `qubesadmin/tests/vm/properties.py:337-345` checks the returned class with dom0 between two AppVMs, catching selection of either endpoint. It tests behavior, not a guard. No new branch needs removal.
- Scope | `qubesadmin/vm/__init__.py:515` raises `KeyError` instead of `AssertionError` when the reply omits the requested name. The policy-filtered case remains untested. The access-denied fallback, API request, defaults and existing tests are unchanged.

CHOICE: n/a

VERDICT: ship
