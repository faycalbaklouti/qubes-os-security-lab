BLOCKING: none

NON-BLOCKING:
- Smallest fix | Cache each entry point group once in `qubes.utils` and reuse it for registration and lookup. The diff also makes runtime listings use the same snapshot, so they agree with lookup.
- State ownership | `qubes/utils.py:162-165` owns group discovery. `qubes/utils.py:168-180` retains the existing per-name cache and filters by name once. The existing cache comes from [b02b513c](https://github.com/QubesOS/qubes-core-admin/commit/b02b513c900ab074c902b4de9ac9af82b107d716).
- Repeated computations | VM endpoint names: `qubes/api/admin.py:1566,1583`. Device endpoint names: `qubes/api/admin.py:1878,1916,1970,2033,2100,2127,2156,2181`. The permission handler uses the same group at `qubes/ext/admin.py:238`. These existing generators consume the cached entries independently. None repeats discovery.
- Other consumers | `qubes/api/admin.py:138,1844` retains permission filtering. `qubes/storage/__init__.py:1134` lists driver names. `qubes/ext/__init__.py:69` instantiates extensions. Keep these consumers on the shared reader.
- Existing helpers and fixtures | I searched for `entry_points`, `get_entry_point_one`, entry point constants, `pool_drivers`, `get_extensions` and `substitute_entry_points`. The patch reuses `VM_ENTRY_POINT`, `STORAGE_ENTRY_POINT` and `TC_41_Utils_EntryPoint`. I found no existing cached group reader or device group constant.
- Tests and deletions | Delete no hunks, branches or tests. `qubes/tests/__init__.py:412-424` redirects group substitution before caching. `qubes/tests/init.py:681-688` isolates both caches. The new test at lines 714-736 verifies two distinct classes and one metadata read. Neither existing error test merely exercises a guard.
- Regression evidence | The main arm in `three-arms.sh` restores production files but retains the new `setUp`, which references a helper absent on main. Its failure cannot establish the scan count. Use the reverted arm, which restores the original fixture, for that comparison.
- Public behavior | A newly installed or removed plugin is no longer discovered after its group has been read until qubesd restarts. This extends the previous successful-name cache to the whole group. Keep that limitation explicit. No API operators, defaults, permission filters or existing test expectations change.

CHOICE: n/a

VERDICT: ship
