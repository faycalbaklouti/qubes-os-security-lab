# Bug-Class Audit Checklist: Q44-G-0054

Chunk: `Q44-G-0054` | tree `r44` (commit `ec6e829`, version `4.3.4`; byte-identical to `r43`)
Files: `qubes-core-qubesdb/daemon/buffer.c:1-112`, `qubes-core-qubesdb/daemon/buffer.h:1-58` (7 functions, 170 lines)

## a. C memory and integer safety

- **Buffer overflows / underflows (`buffer.c:61-81`, `buffer.h:31-36`):**
  - `struct buffer` stores `buffer_size`, `data_offset`, and `data_count` as signed 32-bit `int` (`buffer.h:33-35`).
  - `buffer_append()` (`buffer.c:63`) checks `if (size + b->data_offset + b->data_count > b->buffer_size)` using unchecked signed 32-bit arithmetic. When `b->buffer_size` approaches `INT_MAX` and `b->data_offset + b->data_count + size` exceeds `INT_MAX`, signed overflow (UB in C; wraps negative in two's complement) makes the `>` comparison false, skips reallocation, and writes out of bounds past `b->buffer` in `memcpy(b->buffer + b->data_offset + b->data_count, buf, size)` (`buffer.c:78`). See **LEAD Q44-G-0054-01**.
  - `buffer_append()` (`buffer.c:64`) computes `int newsize = b->data_count + size + BUFFER_SIZE_MIN;` without overflow checking. If `b->data_count + size > INT_MAX - 8192`, `newsize` wraps negative, sign-extends to a huge `size_t` in `malloc(newsize)` (`buffer.c:66`), fails, and returns `0` (which callers ignore; see **LEAD Q44-G-0054-02**).
  - `buffer_substract()` (`buffer.c:93-97`) asserts `count <= b->data_count` (present in release builds since `daemon/Makefile` does not define `-DNDEBUG`), but does not assert `count >= 0`. All callers (`db-cmds.c:207,350,356`) reject `ret < 0` before calling and pass `ret <= buf_datacount`; however, if `b->data_count` already wrapped negative in `buffer_append()`, `buffer_substract()` triggers `SIGABRT` (or underflow under `NDEBUG`).
- **Off-by-one NUL termination:** Not applicable; `buffer.c`/`buffer.h` manage an opaque byte queue with explicit byte lengths (`data_count`), not NUL-terminated C strings.
- **Null pointer / zero-length `memcpy` UB (`buffer.c:78`):**
  - `buffer_append()` has no `if (size <= 0)` guard before `memcpy(b->buffer + b->data_offset + b->data_count, buf, size)` (`buffer.c:78`).
  - Two production flush callers invoke `buffer_append(..., NULL, 0)` on `EAGAIN`/`EWOULDBLOCK`: `db-daemon.c:540` -> `write_vchan_or_client(d, NULL, NULL, 0)` -> `db-cmds.c:201` and `db-daemon.c:568` -> `write_client_buffered(client, NULL, 0)` -> `db-cmds.c:345`.
  - This violates C11 7.24.1p2 / glibc `__nonnull` (fails UBSan), but `buf` is not null-checked afterward and glibc `memcpy(..., 0)` copies 0 bytes without dereferencing `src`, so no crash or memory corruption occurs in shipped GCC `-O2` builds. Recorded as non-security UB hygiene (previously noted in tracker `12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch` / PR #89 rev1, later dropped from PR #89 rev2).
- **Integer truncation / signedness at call boundaries (`db-cmds.c:345,364`, `buffer.c:51,71,72,78,100`):**
  - `write_client_buffered()` (`db-cmds.c:332`) takes `size_t size` and passes `size` / `size - written` to `buffer_append(..., int size)`. All current callers pass `0` (`db-daemon.c:568`) or `sizeof(struct qdb_hdr)` = `72` (`db-core.c:254`), so no truncation occurs today.
  - `buffer_secure_zero()` (`buffer.h:48-56`) takes `size_t size`; `buffer.c:51,72,100` pass `b->buffer_size` (`int`), which is always `>= BUFFER_SIZE_MIN` (8192) and `<= INT_MAX` because negative `newsize` fails `malloc()` before `b->buffer_size` is updated.
- **Format strings:** None in `buffer.c` or `buffer.h` (only constant `perror("malloc")` at `buffer.c:68,104`).
- **Uninitialized memory / residual data (`buffer.c:36,66,98-111`):**
  - `buffer_create()` (`buffer.c:36`) and `buffer_append()` (`buffer.c:66`) allocate with `malloc()`, which is safe because callers only read `[data_offset, data_offset + data_count)` via `buffer_data()`/`buffer_datacount()`.
  - `buffer_substract()` (`buffer.c:98-111`) zeroes `b->buffer` only when shrinking from `b->buffer_size > BUFFER_SIZE_MIN`, leaving drained slack bytes unzeroed in 8 KiB buffers until reallocation or `buffer_free()`. Hygiene only (per-VM daemon in dom0, single VM's own QubesDB frames, never exposed cross-qube; already tracked in `ADV:61-MEDIUM` item 11).
- **Use-after-free / double-free (`buffer.c:47-55,72-75,99-107`):**
  - `buffer_free()` checks `!b` and `b->buffer`, zeroes before freeing, and callers either unlink and free `struct client` (`db-daemon.c:140-154`) or immediately overwrite `d->vchan_buffer = buffer_create()` (`db-daemon.c:708-713`). No UAF or double-free on Linux production paths.
  - Note outside chunk: in `fuzz/db-daemon_fuzzer.c:134-137`, `d.vchan_buffer` is left `NULL` (`NB` fuzzer harness only).
- **Partial read/write handling (`db-cmds.c:190-228,341-369`):**
  - Partial writes drain via `buffer_substract()` and queue unsent tails via `buffer_append()`. Because all four `buffer_append()` call sites ignore return `0`, an allocation failure silently discards the unsent bytes while returning success (`1` in `write_vchan_or_client`), corrupting message framing. See **LEAD Q44-G-0054-02**.

## b. Shared memory and double-fetch

- `buffer.c` and `buffer.h` operate exclusively on process-private heap allocations (`struct buffer` and `b->buffer`), never directly on Xen grant rings or shared memory.
- Checked the adjacent vchan caller `vchan_write_nonblock()` (`db-cmds.c:146-155`) and `qubes-core-vchan-xen/vchan/io.c:209-239,454-458`: a guest racing shared-ring indices between `libvchan_buffer_space()` and `libvchan_write()` can cause `vchan_write_nonblock()` to return `-1` (`EWOULDBLOCK`) after `db-daemon.c:539` saw free space, which hits `buffer_append(d->vchan_buffer, NULL, 0)` (UBSan UB above), but `libvchan_write()` never returns more bytes than the requested `size <= buf_datacount`, so it cannot violate `buffer_substract()`'s `count <= b->data_count` invariant on its own.

## c. Path, filename, and filesystem safety

- Checked `buffer.c:1-112` and `buffer.h:1-58`: no path parsing, filesystem calls, symlinks, temp files, or permissions logic exist in this chunk. Clean.

## d. Protocol framing and escaping

- `buffer.c` treats queued bytes as raw binary data with no protocol parsing or escaping.
- However, `buffer_append()` (`buffer.c:67-70`) signals allocation failure by returning `0`, and callers in `db-cmds.c:201,222,345,364` ignore that return value. When a write spans two `write_vchan_or_client()` calls (`hdr` at `db-cmds.c:439` / `585`, followed by `data` at `db-cmds.c:441` / `587`) or a partial write fails mid-header (`db-cmds.c:222,364`), dropping the tail desynchronizes the binary `struct qdb_hdr` framing on vchan or local Unix sockets. See **LEAD Q44-G-0054-02**.

## e. Command and option injection (Shell/C/Python)

- Checked `buffer.c:1-112` and `buffer.h:1-58`: no shell invocation, `exec*`, `system`, `popen`, argument parsing, or environment variable reads exist in this chunk. Clean.

## f. Policy, authorization, and state machine

- No policy or authorization checks live in `buffer.c`/`buffer.h`.
- Queue state invariants (`0 <= data_offset`, `0 <= data_count`, `data_offset + data_count <= buffer_size`, `buffer_size >= BUFFER_SIZE_MIN`) hold across `buffer_create()`, `buffer_free()`, `buffer_datacount()`, `buffer_data()`, and `buffer_substract()`, but break in `buffer_append()` (`buffer.c:63,79`) upon signed 32-bit integer overflow (**LEAD Q44-G-0054-01**).

## g. Network and firewall

- Checked `buffer.c:1-112` and `buffer.h:1-58`: no networking, routing, nftables, conntrack, or DNS code exists in this chunk. Clean.

## h. Error paths and resource exhaustion

- **Unbounded memory exhaustion (`buffer.c:61-81`):** `buffer_append()` imposes no maximum size on `b->buffer_size` or `b->data_count` (contrast `qubes-core-qrexec/libqrexec/buffer.c` `BUFFER_LIMIT = 50000000` and `qubes-gui-daemon/gui-common/double-buffer.c` `BUFFER_SIZE_MAX = 10000000`). Any untrusted guest can stall reading its 4 KiB dom0->guest vchan ring while sending `QDB_CMD_RM` (for a nonexistent key) or overwriting a single key with `QDB_CMD_WRITE`, growing dom0's root `qubesdb-daemon` without bound and with zero growth in `d->db` (bypassing DB-only quotas). See **LEAD Q44-G-0054-02**.
- **Quadratic `O(N^2)` CPU and memory-bandwidth amplification (`buffer.c:64-73`):** `newsize = b->data_count + size + BUFFER_SIZE_MIN` grows linearly in 8 KiB increments, calling `memcpy()` on `b->data_count` bytes and `explicit_bzero()` on `b->buffer_size` bytes every 8 KiB (`~N^2 / 8192` bytes touched). A guest can pin a dom0 CPU core and stall local dom0 clients (`qubesd`, `qubes-guid`) of that VM's `qubesdb-daemon`. See **LEAD Q44-G-0054-02**.
- **OOM error handling (`buffer.c:33-39,67-70,101-106`):**
  - `buffer_create()` cleans up `b` if `b->buffer` allocation fails (clean).
  - `buffer_append()` preserves the existing buffer and returns `0` on `malloc` failure, but all four callers in `db-cmds.c` ignore the return value (**LEAD Q44-G-0054-02**).
  - `buffer_substract()` (`buffer.c:101-106`) frees an oversized buffer before calling `malloc(BUFFER_SIZE_MIN)` and calls `exit(1)` if that 8 KiB allocation fails; reachable only under severe dom0-wide OOM (killing only that VM's daemon), not an independent exploit primitive.

## i. Historical QSB and duplicate check

- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **No QSB** covers `qubes-core-qubesdb/daemon/buffer.c` or `buffer.h`.
  - **Open upstream PR `QubesOS/qubes-core-qubesdb#80`** (`starius`, 2026-10-08, unmerged in `r44` and `r43`): addresses unbounded `vchan_buffer` growth for stalled guests (16 MiB cap + overflow-checked `size_t` helpers); marmarek reviewed the first two commits positively but asked for a simpler cap rather than the third commit's snapshot complexity.
  - **Open upstream PR `QubesOS/qubes-core-qubesdb#88`** (`ADV:06-LOW`): rev1 included a 1 MiB queued-reply cap, but rev2 (`GITHUB-SNAPSHOT/QubesOS__qubes-core-qubesdb__88.diff`) removed the `vchan_buffer` cap and only limits `d->db->size` to 16 MiB, leaving `buffer_append()` unbounded via `QDB_CMD_RM` or single-key `QDB_CMD_WRITE`.
  - **Open upstream PR `QubesOS/qubes-core-qubesdb#89`** (`ADV:17-INFO` and `ADV:61-MEDIUM` item 11): rev1 (`12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch`) patched `buffer.c` signed overflow, `size <= 0`, and slack zeroing, but rev2 (`GITHUB-SNAPSHOT/QubesOS__qubes-core-qubesdb__89.diff`) dropped all `buffer.c` changes and touches only `db-core.c:qubesdb_write()`.
  - **Prior internal tracker notes**: `audit/phase1/qubesdb.md` item 4 and `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-*.patch` noted uncapped queues, signed overflow in `buffer_append()`, and ignored OOM returns, but none of those changes are merged into `r44` or `r43`.
  - **New details not previously recorded**: (1) the `O(N^2 / 8192)` CPU and memory-bandwidth amplification from linear `+ BUFFER_SIZE_MIN` reallocation combined with `explicit_bzero()` on every 8 KiB growth step (`buffer.c:64-73`), and (2) the continuous linear OOB heap overwrite past `b->buffer` when `b->data_offset > 0` keeps `b->data_count` positive across the signed 32-bit overflow at `buffer.c:63`.
  - **`r43` comparison**: `diff -u` confirms `trees/r43/qubes-core-qubesdb/daemon/buffer.c` and `buffer.h` are byte-identical to `trees/r44`.
