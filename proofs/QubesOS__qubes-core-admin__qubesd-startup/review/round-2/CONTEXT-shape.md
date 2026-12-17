# Shape review context: "Look up qubes by name without sorting them" (QubesOS/qubes-core-admin, base main fb2b66d8)

Requested by ben-grande on #855 (17 Dec): study why a qubesd restart takes long, open a PR that speeds startup up,
and check whether the VM classes' `__lt__` is slow when looping `app.domains`.

## Owner note (C1.2)
1. Owner: `qubes.app.VMCollection` (qubes/app.py) holds the qubes in `_dict` (qid -> qube) and defines iteration
   order (`vms()`: `sorted(self._dict.values())`, dom0 first, then by name through the classes' `__lt__`) and lookups.
2. Existing helpers: `self._dict` is the only state; `__getitem__` with an int already uses it directly.
3. Siblings: `__getitem__` by name and `__contains__` looped `for vm in self`, i.e. sorted the whole collection on
   every call. `get_vms_based_on`, `get_vms_connected_to`, `get_new_unused_dispid` also iterate `self`; they are not
   on the measured hot paths and are left as they are.
4. Places changed: `VMCollection.__getitem__` (name branch only) and `VMCollection.__contains__`.

## Why these two and nothing else
- Measured (qubesd start under cProfile, 116 qubes): 1,494 sorts per start; 924 come from `__getitem__` and 234 from
  `__contains__`; 691 of the 924 are `app.domains["dom0"]` from the `default_guivm`/`default_audiovm` defaults.
- Names are unique (`add()` rejects a duplicate name), and `any()` returns the same in any order, so scanning
  `self._dict.values()` gives the same result as scanning the sorted collection.
- The UUID/object branch of `__getitem__` stays sorted: `add()` doesn't reject duplicate UUIDs (the test `TestVM`
  shares one class-level UUID), so with duplicates an unsorted scan could return another qube (council round 1).
- Not done, with reasons: a sort key in `vms()` (would state the order a second time beside `__lt__`); a name index
  (new state; tests write `app.domains._dict` directly in api_admin.py and vm/mix/net.py); caching entry points
  (tests patch `importlib.metadata.entry_points` per test); the block extension's per-qube attachment scan (changed by
  our separate #855 follow-up, not posted yet).

## Duplication count (C3.7)
`for vm in self._dict.values()` (or the generator form): 0 places on base, 2 on head (the name scan and
`__contains__`), both replacing `for vm in self` in place; no new helper, no new state. Changed non-test lines: 7
(`git diff --numstat`: qubes/app.py +5 -2, the +3 of `__contains__` being black's wrapping of one expression).

## Tests (qubes/tests/app.py, TC_30_VMCollection and its two TestVMs)
- 03d729bf `test_009_getitem_contains_by_name` (passes on main): qubes added in reverse order; name lookup of each,
  `in` by name, qid and object, a missing name (not in, KeyError).
- e906ab5a `test_010_getitem_contains_without_sorting` (needs the fix): with `TestVM.__lt__` raising, name lookup and
  `in` still work. Three arms: fails on main's code, passes with the fix, fails with the fix reverted.

## Evidence summary
- Unit suite in the CI container: failure sets identical on main and head (pre-existing environment failures only);
  lint as CI runs it: black clean, pylint 10.00/10, mypy the same 3 errors on both.
- Call counts during one load: the sorts drop to 2 (the two loops in `load()` itself).
- Timings: installed-RPM A/B in an R4.4 nested lab and a bare-metal A/B of the qubes.xml load (numbers in the commit
  message and the proof page).
