BLOCKING: none

NON-BLOCKING:
- The smallest fix is to move the value copy after the existing allocation check. The diff does only that. | Keep both hunks.
- `qubesdb_write()` owns the entry value and length at `daemon/db-core.c:132–154`. The sole copy moves from base line 145 to line 152, after the check at lines 148–151. | No duplicated logic to remove.
- I searched for `qubesdb_write`, `db_entry->value`, `memdup`, `xmalloc`, `failmalloc` and the allocation diagnostic. The existing check handles both allocations. `fuzz/db-daemon_fuzzer.c:127–142` exercises protocol handling but doesn't inject allocation failures. | Reuse the existing check.
- No added branches or tests to delete. The supplied failure runs distinguish a segmentation fault from a diagnostic and exit status 1. They test observable behaviour rather than guard coverage. | Keep the evidence outside the patch.
- Empty writes now call `memcpy` with length zero. Both callers pass valid arrays (`daemon/db-cmds.c:407,427–429,671,689`). The live run confirms empty values still round-trip. No operators, defaults, public interfaces or existing tests change. | No further change.

CHOICE: n/a

VERDICT: ship
