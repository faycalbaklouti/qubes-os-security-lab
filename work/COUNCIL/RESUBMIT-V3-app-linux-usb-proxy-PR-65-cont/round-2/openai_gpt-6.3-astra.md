BLOCKING: none

NON-BLOCKING:
- The smallest fix to the cached listing is to construct the port with the backend named by the cache entry (`qubesusbproxy/core3ext.py:655-660`). The diff also restores cached listing after the revert and corrects two demonstrated failures that restoration exposes. | Keep both rollback hunks.
- `USBDeviceExtension` owns `devices_cache`. `on_device_list_attached` filters it once at `core3ext.py:655-657`. Attach writes and undoes its entry at `:700-701,717`; detach does the inverse at `:744-745,756`. | Keep the local dictionary references. A QubesDB refresh can replace the dictionary during the service call, and rollback must not overwrite that replacement.
- I searched `core3ext.py`, `utils.py` and `tests.py` for cache access, attachment enumeration and fixture setup. `device_list_change` replaces the backend mapping, `compare_device_cache` computes event differences, and `added_assign_setup` supplies the test qubes. None implements the missing rollback. | Keep the existing helpers and fixtures. No additional deletion handler is needed.
- `qubesusbproxy/tests.py:1038-1096` checks the detach service destination, the listing after failed attach, and the listing after failed detach. None merely exercises a guard. The supplied results show that reverting each fix breaks its corresponding tests. | Keep all three tests.
- Compared with reverted main, listing now reads the cache rather than enumerating running backends. The attachment comparison, frontend running check, defaults, exception types and existing tests are unchanged. Rollback covers `CalledProcessError`; the supplied evidence establishes unit behavior, not a live Qubes run. | Keep the verification claim within that scope.

CHOICE: n/a
VERDICT: ship
