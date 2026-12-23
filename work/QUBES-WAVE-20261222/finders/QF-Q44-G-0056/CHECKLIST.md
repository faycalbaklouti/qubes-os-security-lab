# Bug-Class Sweep Checklist: Chunk Q44-G-0056

Target: `qubes-core-qubesdb/daemon/db-core.c:1-275` (`tree r44`, class `G`, 9 functions)
Comparison tree: `r43` (`qubes-core-qubesdb/daemon/db-core.c` is byte-for-byte identical to `r44`, as are `db-cmds.c`, `db-daemon.c`, `buffer.c`, `qubesdb_internal.h`, and `include/qubesdb.h`).

## a. C Memory & Integer Safety

- **`qubesdb_init` (`db-core.c:16-42`)**:
  - Checked allocations: `malloc(sizeof(*db))` (line 19) and `malloc(sizeof(*db->entries))` (line 24) are both NULL-checked, freeing `db` on second failure.
  - Checked `db->entries->value = strdup("")` (line 34): return value is unchecked, and `db->entries->path[2..63]` is uninitialized (`malloc` rather than `calloc`). However, `qubesdb_init` runs once at daemon startup before any vchan or client connections (`db-daemon.c:1004/1007`), `db->entries->value` is never read in production, and the sentinel `db->entries` is never serialized by `handle_read`, `handle_multiread`, or `handle_list` (`while (db_entry != d->db->entries ...)`). Clean under threat model.
- **`qubesdb_destroy` (`db-core.c:44-66`)**:
  - Unreachable in production `qubesdb-daemon` (never called by `db-daemon.c` or `db-cmds.c`; only called in `fuzz/db-daemon_fuzzer.c:140`).
  - Noted hygiene gaps if ever wired into shutdown: `// TODO: free watches` (line 63) leaks `db->watches`, and `tmp_entry->path` is not zeroed before `free(tmp_entry)` (only `tmp_entry->value` is zeroed via `buffer_secure_zero`).
- **`qubesdb_search` (`db-core.c:68-90`)**:
  - Checked pointer traversal and termination: iterates `db->entries->next` until sentinel `db->entries`. All callers pass NUL-terminated paths verified by `verify_hdr` (`db-cmds.c:127-135`, `len < 64`, ASCII `[a-zA-Z0-9_/.-:@]`, all positive signed `char` values), so `strcmp` ordering is consistent and bounded.
  - Verified line 79 `return entry; /* FIXME: entry->prev? */`: returning the first entry lexicographically greater than `path` (or `db->entries` at tail) is correct for all callers (`qubesdb_insert` inserts immediately before `entry`; `handle_multiread`, `handle_list`, and `qubesdb_remove` scan forward from `entry`).
  - Algorithmic complexity: O(N) linear scan amplifies `qubesdb_insert` to O(N^2) CPU when keys are inserted in ascending order (root cause tracked under LEAD Q44-G-0056-02).
- **`qubesdb_insert` (`db-core.c:92-130`)**:
  - Checked path guards: `if (!path)` (line 95), `if (path[0] != '/')` (line 99, guaranteeing `strlen(path) >= 1` before line 102), `if (path[strlen(path)-1] == '/')` (line 102, rejecting `"/"` and trailing slashes), and `if (strlen(path) >= QDB_MAX_PATH)` (line 104, bounding length to `<= 63`).
  - Checked allocation and copy: `calloc(1, sizeof(*new_entry))` (line 114, checked at line 115) zero-initializes `new_entry->path[63] = '\0'`, and `strncpy(new_entry->path, path, QDB_MAX_PATH - 1)` (line 118) cannot overflow or omit the NUL terminator.
  - **Found (LEAD Q44-G-0056-02):** No entry-count or memory cap; guest `QDB_CMD_WRITE` creates unbounded `struct qubesdb_entry` nodes in dom0.
- **`qubesdb_write` (`db-core.c:132-155`)**:
  - Checked `int data_len` signedness/truncation: wire field `struct qdb_hdr.data_len` is `uint32_t`, bounded by `verify_hdr` (`db-cmds.c:130`: `if (untrusted_hdr->data_len >= QDB_MAX_DATA) return 0;` where `QDB_MAX_DATA == 3072`). Hence `0 <= data_len <= 3071`; no negative or overflowing `malloc(data_len)`.
  - Checked non-NUL-terminated `db_entry->value`: every reader (`db-core.c:55,60,140,182`, `db-cmds.c:533,590`) uses `value_len` explicitly rather than string functions.
  - **Found (LEAD Q44-G-0056-03):** Line 145 calls `memcpy(db_entry->value, data, data_len)` BEFORE checking `if (!db_entry->value)` at line 149. On `malloc` failure (inducible via LEAD Q44-G-0056-02), this dereferences NULL (SIGSEGV / UB), and GCC `-O2` (`daemon/Makefile:10`) with glibc's `nonnull(1, 2)` on `memcpy` can elide the NULL check on the `data_len != 0` branch. Additionally, old `db_entry->value` is already freed (lines 139-142) and new entries are already linked before allocation succeeds.
  - **Found (LEAD Q44-G-0056-02):** No cap on total allocated value bytes in dom0.
- **`qubesdb_remove` (`db-core.c:157-188`)**:
  - **Found (LEAD Q44-G-0056-05):** Line 163 computes `cmp_len = (int)strlen(path)` and line 165 immediately indexes `if (path[cmp_len-1] == '/')` without checking `cmp_len > 0`. Because `verify_path` (`db-cmds.c:38-72`) accepts empty string `""` (`path_len == 0`), a guest sending `QDB_CMD_RM` with `path=""` triggers a 1-byte out-of-bounds underflow read `path[-1]` (strict C UB / `-fsanitize=bounds` trap; in `struct qdb_hdr` on stack it reads `hdr->type == QDB_CMD_RM == 4 != '/'`).
  - Checked sentinel safety on `QDB_CMD_RM "/"`: proved that `db->entries` (with `path = "/"`) cannot be unlinked or freed by the `while (entry->next != entry && strncmp(entry->path, path, cmp_len) == 0)` loop (line 176), because every real entry enforced by `qubesdb_insert` starts with `'/'` and has `strlen >= 2`; therefore removing `"/"` unlinks every real entry before `entry` wraps to `db->entries`, at which point `db->entries->next == db->entries` terminates the loop.
  - Checked max-length path (`strlen == 63`, non-trailing `'/'`): `cmp_len` becomes `64`, `strncmp(entry->path, path, 64)` stops at index 63 NUL byte in both `char[64]` buffers; no over-read.
  - Noted hygiene: `tmp_entry->path` is not zeroed before `free(tmp_entry)` (only `tmp_entry->value` is zeroed via `buffer_secure_zero`).
- **`qubesdb_add_watch` (`db-core.c:190-211`)**:
  - Checked `cmp_len` and empty-path guard: `calloc` checked at line 195; `strncpy` bounded to `QDB_MAX_PATH - 1` (line 203); line 207 explicitly guards `if (new_watch->cmp_len >= 2 && path[new_watch->cmp_len-2] == '/')`, avoiding underflow on empty paths. Local-only (`verify_hdr` rejects `QDB_CMD_WATCH` over vchan).
- **`qubesdb_remove_watch` (`db-core.c:213-242`)**:
  - Checked singly-linked list unlinking: advances `watch = watch->next` before `free(tmp_watch)` and keeps `prev_watch` unchanged on deletion (`continue`), cleanly handling head, middle, tail, and full-client teardown (`path == NULL`) with no UAF or double-free.
- **`qubesdb_fire_watches` (`db-core.c:244-275`)**:
  - Checked header zeroing / info leak: `struct qdb_hdr hdr = { 0 };` (line 251) zero-initializes all tail and padding bytes (fixing the earlier `QubesOS/qubes-core-qubesdb#86` stack-leak pattern). `strncpy` + explicit NUL at lines 254-255 bounds `hdr.path`.
  - Checked `strncmp(watch->path, path, watch->cmp_len)` (line 250): `1 <= watch->cmp_len <= 64`, both buffers are `char[64]` NUL-terminated at `<= 63`; no OOB read.
  - Checked format strings across entire file: only constant format strings at lines 150, 264, 268; no format-string vulnerabilities.
  - Checked re-entrancy on `db->watches`: `write_client_buffered` (`db-cmds.c:340-386`) and Windows `send_watch_notify` (`db-cmds.c:388-394`) never free `watch` or call `qubesdb_remove_watch`, so iterating `watch = watch->next` has no UAF.
  - **Found (LEAD Q44-G-0056-01):** Downstream interaction with `write_client_buffered` (`db-cmds.c:340-386`) and `buffer_append` (`buffer.c:60-76`) allows unbounded `client->write_queue` growth and eventual signed `int newsize` overflow (`buffer.c:61`) from repeated guest writes to default-watched keys, while line 263/267 checks `< 0` against a `0`/`1` callback return.

## b. Shared Memory & Double-Fetch

- Checked all 9 functions (`db-core.c:1-275`): none touch Xen grant pages, vchan ring memory, or shared X11 SHM directly. Incoming vchan frames are copied into daemon-private stack buffers (`untrusted_hdr` at `db-cmds.c:725`, `untrusted_data` at `db-cmds.c:407`) before invoking `qubesdb_write`, `qubesdb_remove`, `qubesdb_search`, or `qubesdb_fire_watches`.
- No double-fetch / TOCTOU window exists inside `db-core.c`. (The `vchan_write_nonblock` FIXME race at `db-cmds.c:149` is outside this chunk.)

## c. Path, Filename & Filesystem Safety

- Checked all path handling (`db-core.c:68-275`): QubesDB paths are in-memory key strings, never passed to filesystem syscalls (`open`, `stat`, `unlink`, etc.).
- `verify_path` (`db-cmds.c:38-72`) allows `.` and `/` (so keys like `/../foo` or `//a` can be stored), which has no filesystem effect inside `db-core.c` itself.

## d. Protocol Framing & Escaping

- Checked `qubesdb_fire_watches` (`db-core.c:251-270`) framing of `QDB_RESP_WATCH` (`struct qdb_hdr`, 72 bytes, `data_len = 0`).
- **Found (LEAD Q44-G-0056-01):** `qubesdb_fire_watches` calls `db->send_watch_notify(watch->client, (char*)&hdr, sizeof(hdr))` (`write_client_buffered`, `db-cmds.c:340-386`) and only logs if the return value is `< 0` without disconnecting the client. Because `write_client_buffered` ignores `buffer_append` failure (`db-cmds.c:354,373`), if a partial socket `write()` is followed by a failed `buffer_append()` (OOM or signed `int` overflow in `buffer.c:61`), the remaining bytes of the 72-byte `QDB_RESP_WATCH` frame are silently dropped while the client remains connected. Subsequent frames are misaligned, causing dom0 `qubesd`'s `qdb_read_watch()` (`client/qdb-client.c:805`) to abort `qubesd` on `assert(hdr.type == QDB_RESP_WATCH)`.
- No escaping / CR-LF / regex / XML / desktop-file parsing occurs in `db-core.c`.

## e. Command & Option Injection (Shell/C/Python)

- Checked `db-core.c:1-275`: pure C linked-list store; zero `system()`, `popen()`, `exec*()`, or environment-variable accesses. Clean.

## f. Policy, Authorization & State Machine

- Checked vchan vs local command authorization in callers (`db-cmds.c:96-138`): `QDB_CMD_READ`, `QDB_CMD_LIST`, `QDB_CMD_WATCH`, and `QDB_CMD_UNWATCH` are rejected on vchan (`vchan == 1`), so guests cannot register or remove watches in dom0 (`qubesdb_add_watch`/`qubesdb_remove_watch` are local-only). Guests CAN invoke `qubesdb_search` (via `QDB_CMD_MULTIREAD`, once before `remote_connected`), `qubesdb_write`/`qubesdb_insert` (`QDB_CMD_WRITE`), `qubesdb_remove` (`QDB_CMD_RM`), and `qubesdb_fire_watches` (side effect of `QDB_CMD_WRITE` and `QDB_CMD_RM`).
- **Found (LEAD Q44-G-0056-04):** Watch-matching state-machine gap between `qubesdb_remove` (`db-core.c:157-188`) and `qubesdb_fire_watches` (`db-core.c:244-275`). When `QDB_CMD_RM` removes a parent directory prefix (e.g. `"/"` or `"/dir/"`), `qubesdb_remove` deletes all descendant entries and returns `1`, and `handle_rm` (`db-cmds.c:498`) calls `qubesdb_fire_watches(d->db, hdr->path)` with only the prefix. Line 250 checks `strncmp(watch->path, path, watch->cmp_len) == 0`, which requires `watch->path` to be a prefix of `path` — never matching watches on deeper paths (e.g. `/qubes-block-devices`, `/qubes-usb-devices`, `/audio-input-request/`, `/audio-input-config/<vm>`, `/qubes-firewall/<ip>`), so those watchers are never notified of the deletion.
- Checked `qubesdb_remove` with `path = "/"`: deletes all entries in the VM's QubesDB instance; within QubesDB's bidirectional per-VM design (dom0 reads via `untrusted_qdb`), a VM can already modify/remove individual keys in its own QubesDB, though parent-dir removal adds silent watch bypass (LEAD Q44-G-0056-04).

## g. Network & Firewall

- Traced interaction with `qubes-core-agent-linux/qubesagent/firewall.py:355-357` (watches `/qubes-firewall/`, `/connected-ips`, `/connected-ips6`) and `qubes-core-admin/qubes/vm/mix/net.py:514` (`self.untrusted_qdb.rm("/qubes-firewall/<ip>/")`).
- In `net.py:514`, dom0 removes `/qubes-firewall/<ip>/` (a subdirectory beneath watched `/qubes-firewall/`), which does match `strncmp("/qubes-firewall/", "/qubes-firewall/<ip>/", 16) == 0`, and `firewall.py` intentionally triggers reload on the subsequent `/qubes-firewall/<ip>` write (`net.py:521`). Downstream AppVMs cannot write to `sys-firewall`'s QubesDB. No direct firewall-rule bypass in `db-core.c` under current callers (though LEAD Q44-G-0056-04 would silently drop watches if a parent prefix like `"/"` were ever removed on a NetVM's QubesDB).

## h. Error Paths & Resource Exhaustion

- **Found (LEAD Q44-G-0056-01 — NEW):** Unbounded watch-queue growth and dom0 `qubesd` event-loop amplification through `qubesdb_fire_watches` (`db-core.c:244-275`). Under Qubes OS defaults, dom0 `qubesd` watches `/qubes-block-devices` (`qubes/ext/block.py:340`), `/qubes-usb-devices` (`qubesusbproxy/core3ext.py:564`), and `/audio-input-request/` (`qubesguidaemon/mic.py:248`) on every running VM (`qubes/vm/qubesvm.py:1361,1706`). Repeated guest `QDB_CMD_WRITE` to the single key `/qubes-block-devices` (0-byte value) keeps DB size at 1 entry / 0 bytes (bypassing open PR `#88`) and drains `QDB_RESP_OK` (bypassing open PR `#80`), while firing an uncoalesced 72-byte `QDB_RESP_WATCH` per write. Each event forces single-threaded dom0 `qubesd` to invoke `libvirt_domain.XMLDesc()` + `lxml.etree.fromstring()` for all running VMs (`qubes/ext/block.py:358-385`), stalling `qubesd` and backpressuring its Unix socket so `write_client_buffered` -> `buffer_append` grows `watch->client->write_queue` without bound (with quadratic O(M^2) realloc+memcpy+`explicit_bzero` CPU cost in 8 KiB increments) in per-VM dom0 `qubesdb-daemon` (spawned without a systemd memory limit at `qubesvm.py:2657`). Line 263/267 also checks `< 0` on a `0`/`1` callback (`write_client_buffered` returns `0` on hard errors and accidentally `-1` only on first `EAGAIN` buffering at `db-cmds.c:372-374`).
- **Found (LEAD Q44-G-0056-02):** Unbounded entry and value allocation in `qubesdb_insert` (`db-core.c:92-130`) + `qubesdb_write` (`db-core.c:132-155`) plus O(N) linear scans in `qubesdb_search` (`db-core.c:68-90`) -> guest-triggered dom0 OOM and O(N^2) CPU exhaustion.
- **Found (LEAD Q44-G-0056-03):** `qubesdb_write` (`db-core.c:139-152`) frees the previous value and links new entries before checking `malloc`, copies into NULL before the check, and terminates dom0 `qubesdb-daemon` via SIGSEGV or `_exit(1)` on OOM.
- Checked `qubesdb_destroy` (`db-core.c:63`): leaks `db->watches` (unreachable in production).

## i. Historical QSB & Duplicate Check

Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- **`QubesOS/qubes-core-qubesdb#86` / `QubesOS/qubes-issues#11322` / `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak`** (uninitialized `struct qdb_hdr` stack/padding leak): **Already fixed** in `r44` and `r43` (`db-core.c:251` zero-initializes `struct qdb_hdr hdr = { 0 };`; `db-cmds.c:132-135` zeroes tail/padding). No sibling uninitialized-header leak remains in `db-core.c`.
- **`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` / open PR `QubesOS/qubes-core-qubesdb#88`**: Unbounded DB entry/value growth in `qubesdb_insert`/`qubesdb_write` — **already reported**, still unfixed in `r44` and `r43` (LEAD Q44-G-0056-02).
- **`ADV:17-INFO-qubesdb-daemon-cleanup` / open PR `QubesOS/qubes-core-qubesdb#89`**: `memcpy` before `malloc` NULL check in `qubesdb_write` — **already reported**, still unfixed in `r44` and `r43` (LEAD Q44-G-0056-03).
- **`audit/phase1/qubesdb.md` #1 & `ADV:17-INFO-qubesdb-daemon-cleanup` ("Claim 1")**: Empty-path `QDB_CMD_RM` `path[-1]` underflow in `qubesdb_remove` — **already reported and partially refuted/downgraded** (not a heap OOB in `db-cmds.c`'s stack `struct qdb_hdr` layout, but still C UB), still unfixed in `r44` and `r43` (LEAD Q44-G-0056-05).
- **`audit/phase1/qubesdb.md` #8**: Directory `QDB_CMD_RM` missing deeper child watches in `qubesdb_fire_watches` — **noted in archived phase1 notes only (no upstream issue/PR or standalone advisory)**, still unfixed in `r44` and `r43` (LEAD Q44-G-0056-04).
- **LEAD Q44-G-0056-01 (NEW)**: Guest single-key watch flood via `qubesdb_fire_watches` (`db-core.c:244-275`) bypassing PR `#88` and PR `#80` to wedge dom0 `qubesd` (`XMLDesc()`), grow `client->write_queue` unboundedly in dom0 RAM, ignore `write_client_buffered` errors via `< 0` mismatch, and risk `qdb_read_watch` `assert()` crash of `qubesd` on partial-write `buffer_append` failure — **not in `history.tsv`, not in `audit/phase1/qubesdb.md`, and not fixed by `#80`, `#88`, or `#89`**.
