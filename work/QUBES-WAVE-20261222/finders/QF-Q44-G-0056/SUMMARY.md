# Summary — Lane QF-Q44-G-0056 (Chunk Q44-G-0056)

## Scope and Counts

- **Chunk:** `Q44-G-0056` (`tree r44`, class `G`, priority `G04 qubesdb`)
- **Target file:** `qubes-core-qubesdb/daemon/db-core.c:1-275` (`275` lines, `9` functions)
- **`r43` parity:** `qubes-core-qubesdb/daemon/db-core.c` (plus `db-cmds.c`, `db-daemon.c`, `buffer.c`, `qubesdb_internal.h`, and `include/qubesdb.h`) is byte-for-byte identical between `r44` and `r43`.
- **Function ledger counts** (`python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0056 LEDGER.tsv` -> `OK Q44-G-0056 rows=9`, exit `0`):
  - **Total functions:** `9`
  - **`clean`:** `4` (`qubesdb_init`, `qubesdb_search`, `qubesdb_add_watch`, `qubesdb_remove_watch`)
  - **`lead`:** `4` (`qubesdb_insert`, `qubesdb_write`, `qubesdb_remove`, `qubesdb_fire_watches`)
  - **`unreachable`:** `1` (`qubesdb_destroy`)
  - **`not-built`:** `0`
- **Distinct leads recorded in `FINDINGS.md`:** `5` (`Q44-G-0056-01` through `Q44-G-0056-05`)

## Leads Grouped by Confidence

### High Confidence (3)

1. **`Q44-G-0056-01`** (`qubes-core-qubesdb/daemon/db-core.c:244`, `qubesdb_fire_watches`) — **NEW**
   - Uncoalesced guest watch flood on default dom0-watched keys (e.g. `/qubes-block-devices`, 0-byte value) bypasses both DB size quotas (PR `#88`) and vchan reply caps (PR `#80`), stalls single-threaded dom0 `qubesd` in synchronous `libvirt_domain.XMLDesc()` scans across all running VMs, grows `watch->client->write_queue` unboundedly in dom0 RAM (`buffer_append` O(M^2) reallocs and signed `int` overflow), ignores `write_client_buffered` errors due to the `< 0` vs `0`/`1` return mismatch at lines 263/267, and risks permanently desynchronizing `qubesd`'s socket so `qdb_read_watch()` aborts `qubesd` on `assert(hdr.type == QDB_RESP_WATCH)`. Same in `r43`.
2. **`Q44-G-0056-02`** (`qubes-core-qubesdb/daemon/db-core.c:92`, `qubesdb_insert` / `qubesdb_write`) — **Already reported** (`ADV:06-LOW-DOS`, open PR `QubesOS/qubes-core-qubesdb#88`; unfixed in `r44`/`r43`)
   - Unbounded entry and value allocation in dom0 `qubesdb-daemon` (with O(N) linear scan in `qubesdb_search` -> O(N^2) CPU on ascending writes) allows any default guest to exhaust dom0 memory.
3. **`Q44-G-0056-03`** (`qubes-core-qubesdb/daemon/db-core.c:145`, `qubesdb_write`) — **Already reported** (`ADV:17-INFO`, open PR `QubesOS/qubes-core-qubesdb#89`; unfixed in `r44`/`r43`)
   - Copies into `db_entry->value` via `memcpy()` before checking `malloc()` for `NULL` (UB/SIGSEGV on OOM, GCC `-O2` `nonnull` check elision on `data_len != 0`, and old value already freed at line 141). High confidence as a code defect; low standalone security impact because OOM already terminates the per-VM daemon.

### Medium Confidence (1)

4. **`Q44-G-0056-04`** (`qubes-core-qubesdb/daemon/db-core.c:250`, `qubesdb_fire_watches` / `qubesdb_remove`) — **Archived phase1 note only** (`audit/phase1/qubesdb.md` #8; no upstream issue/PR or advisory; unfixed in `r44`/`r43`)
   - Parent-directory `QDB_CMD_RM` (e.g. `"/"` or `"/dir/"`) deletes descendant entries but calls `qubesdb_fire_watches()` with only the directory prefix; `strncmp(watch->path, path, watch->cmp_len) == 0` fails to notify any watch registered on deeper paths (and `LocalVM._qdb_watch_reader` mirrors the one-way prefix check). Rated medium because current default watchers do not rely on guest-initiated key removal for security enforcement.

### Low Confidence (1)

5. **`Q44-G-0056-05`** (`qubes-core-qubesdb/daemon/db-core.c:165`, `qubesdb_remove`) — **Already reported & downgraded** (`audit/phase1/qubesdb.md` #1, `ADV:17-INFO-qubesdb-daemon-cleanup` Claim 1; unfixed in `r44`/`r43`)
   - Empty `QDB_CMD_RM` path `""` passes `verify_path()` and reads `path[-1]` (1-byte array underflow UB / `-fsanitize=bounds` trap). Rated low because in production `struct qdb_hdr` stack layout, `hdr->path[-1]` reads `hdr->type == 4 != '/'` with no crash or information leak.

## Exact Model Run

- **Provider:** `ai-gateway`
- **Model:** `gemini/gemini-4-neon`
- **Reasoning level:** `xhigh`
