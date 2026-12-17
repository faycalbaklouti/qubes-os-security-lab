BLOCKING: none

NON-BLOCKING:
- Smallest fix | Fill an existing qube’s empty power state cache from the list reply without overwriting a newer event state. The diff does only that.
- State ownership | `QubesVM` holds the cache. `VMCollection.refresh_cache()` parses the state once at `qubesadmin/app.py:118`, passes it to new objects at `:123-126` and fills existing objects at `:130-132`. No duplicate computation or scheduling.
- Reuse | I searched the supplied base excerpt for `_power_state_cache`, `refresh_cache`, `_update_power_state_cache`, `_invalidate_cache_all` and `get_power_state`. None already fills an existing object from a list reply. Both tests reuse `TC_00_VMCollection`, `EventsDispatcher`, `expected_calls` and `assertAllCalled`.
- Deletions | Keep both tests. `qubesadmin/tests/app.py:268-282` catches a stale list overwriting `Halting`. Lines `284-302` catch stale states, unexpected `CurrentState` calls and replacement of existing objects. Neither tests only a guard.
- Scope | The fill applies on any refresh of an unchanged object with an empty cache. Rename handling, class replacement, disabled-cache reads, missing-state fallback, existing operators, defaults and existing tests remain unchanged. I reviewed the supplied diff and source excerpts; I did not run the tests.

CHOICE: n/a
VERDICT: ship
