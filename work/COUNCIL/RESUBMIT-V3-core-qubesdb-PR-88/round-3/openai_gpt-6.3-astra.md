BLOCKING: none

NON-BLOCKING:
- The smallest fix is to count stored entries and values and refuse qube writes whose resulting size exceeds 16 MiB. The diff does only that. | Keep all production hunks in tree `f8f464637856116dbc4ab35755c1afb03253c182`.
- `struct qubesdb` owns the counter (`daemon/qubesdb_internal.h:61`). `daemon/db-core.c:40` initializes it, `:141,146,159` account for replacements and insertions, and `:188` releases space. `handle_write()` owns admission (`daemon/db-cmds.c:418-425`). | Keep both comparisons. The first checks a new entry; the second credits an existing value. Removing the latter rejects valid replacements.
- I searched `daemon/`, `include/` and `fuzz/` for size limits, store operations, lookups and error handling. `QDB_MAX_DATA` limits individual messages. `qubesdb_search()` already provides exact lookup. | Keep the existing `discard_data_and_send_error()` call at `daemon/db-cmds.c:427`. The repeated return flagged by the shape checker reuses the helper [requested in #72](https://github.com/QubesOS/qubes-core-qubesdb/pull/72).
- `work/scratch/admit_check.c:75-77` skips the assertion that an oversized replacement preserves the old value. The preceding shrink leaves 6,088 bytes free, and the replacement adds one byte. The recorded failures at lines 72 and 91 were both equal-size replacements. | Remove the unsupported claims about rejected growth and the failing shrink from `RESPONSES.md:12-13,19`. No committed test needs deletion.
- The limit counts dom0 writes too, although only incoming qube writes face admission. A local qube client can receive success before its daemon receives the replication error (`daemon/db-cmds.c:450-461,779-785`). | Keep the distinction between the daemon's error and the client's result. No existing operator, protocol constant, configuration default or test changes.

CHOICE: n/a

VERDICT: ship
