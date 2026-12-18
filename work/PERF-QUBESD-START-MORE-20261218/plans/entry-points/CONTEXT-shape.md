# Shape review context: PERF-QUBESD-START-MORE-entrypoints (QubesOS/qubes-core-admin, base main fb2b66d8)

Tree to review: af23c83d4b5c61fe638c9f0e7eff7ca4a85f438c (branch entry-points-once: 34a2a472 fix, af882cdb tests). Plan and round-1 answers:
PLAN.md and round-1/RESPONSES.md of this item (option A kept: one cached reader for every non-test caller).

Owner note (C1.2):
1. Owner: qubes.utils, which already owns get_entry_point_one() and its per-name cache (ben, b02b513c).
2. Existing helper reused: get_entry_point_one(); the new get_entry_points(group) is the one reader it and the other
   callers share.
3. Siblings: the 10 endpoint generators in the QubesAdminAPI class body, the AdminExtension decorator, get_extensions(),
   admin.vmclass.List, admin.deviceclass.List and qubes.storage.pool_drivers() read entry points directly on main.
4. Places this patch changes: qubes/utils.py, qubes/ext/__init__.py, qubes/ext/admin.py, qubes/api/admin.py (12 call
   sites), qubes/storage/__init__.py; tests: qubes/tests/__init__.py (substitute_entry_points patches the reader),
   qubes/tests/init.py (TC_41 clears both caches; new test in its own commit).

Duplication counts (C3.7), from git grep:
origin/main: importlib.metadata.entry_points( in non-test code: 16; ep.name for ep in ... qubes.devices: 12
entry-points-once: importlib.metadata.entry_points( in non-test code: 1; ep.name for ep in ... qubes.devices: 12
The "ep.name for ep in ..." generator appears 8 times for qubes.devices on main and on the branch (one per device
API method); each one now reads the cached group.

Measurements (prototype and profile, 316 qubes, R4.4 lab, KSM off): 20 scans per start on main (10 QubesAdminAPI
class body, 1 AdminExtension, 1 get_extensions, 8 get_entry_point_one); 4 with the change. Fresh process import of
qubesd plus one load: 2324 -> 2217 ms (10 runs per arm, interleaved). R4.3 (release4.3, no b02b513c) makes 331 scans
for 316 qubes.

style-check --kind shape: 0 failures; WARN size (61 changed non-test lines: the 12 call sites, each one call shorter),
WARN same-stmt (the 8 pre-existing device generators), WARN old-tests (the substitute helper rewritten to patch the
reader). Unit tests: TC_41 three arms (main fails, fix passes, reverted fails); touched modules identical failure
sets on main and branch (container environment); black, pylint 10.00, mypy (same 3 errors as main).
