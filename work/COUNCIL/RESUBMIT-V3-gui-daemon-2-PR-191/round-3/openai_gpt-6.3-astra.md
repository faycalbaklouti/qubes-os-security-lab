BLOCKING: none

NON-BLOCKING:
- The smallest fix is to allocate one `long` per CARDINAL value, and the diff does only that. | Keep `gui-daemon/xside.c:4666`.
- `parse_cmdline_prop()` owns the array. It counts elements at `gui-daemon/xside.c:4661-4664`, allocates at line 4666 and writes them at line 4674. | No duplicate calculation, filtering or scheduling to remove.
- Searched `parse_cmdline_prop`, `value_c`, `extra_props`, allocation calls, `include/util.h` and the test directory. The adjacent atom branch at `gui-daemon/xside.c:4648` already sizes storage by element type. | No applicable allocation helper, constant or C test fixture.
- No hunk, branch or test to delete. The malformed-input assertion at `gui-daemon/xside.c:4682` predates the patch. | No new guard-only tests.
- No changes to parsing, defaults, X11 property format, existing tests or public behavior beyond correcting the allocation. | Verified tree `4e9650aa4770fa462ebe3ca1119480165ae83de9` and clean `git diff --check`. Live testing is documented in `DECISION.md`, not independently rerun.

CHOICE: n/a

VERDICT: ship
