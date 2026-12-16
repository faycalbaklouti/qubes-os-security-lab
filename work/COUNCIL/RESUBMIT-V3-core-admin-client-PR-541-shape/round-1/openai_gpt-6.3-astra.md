BLOCKING: none

NON-BLOCKING:
- Smallest fix | Fill empty power-state caches from the list reply in the existing refresh loop. The diff does only that.
- State ownership | `QubesVM` holds the cache. `VMCollection.refresh_cache()` owns list reconciliation. `qubesadmin/app.py:121-123` is the sole added check and assignment. No second loop or duplicated scheduling remains.
- Existing helpers | I searched for `_power_state_cache`, `get_blind`, `get_power_state`, `refresh_cache` and `cache_enabled`. `qubesadmin/app.py:100-105` already strips state when caching is disabled. `get_blind()` at lines 138-150 initializes new objects. Neither handles retained objects with empty caches.
- Tests | Keep both. `qubesadmin/tests/app.py:190-204` checks that an event's `Halting` state survives a stale list reply. Lines 206-224 check that reconnecting updates both retained objects without `CurrentState` calls. Neither tests only a guard. Both reuse `QubesTestCase`, `expected_calls` and `assertAllCalled()`. All 15 collection tests passed.
- Scope | Any list refresh can now fill an empty cache, including after reconnection. Existing event values, missing-state fallback, rename handling, operators, defaults and existing tests remain unchanged. No hunk needs removal.

CHOICE: n/a

VERDICT: ship
