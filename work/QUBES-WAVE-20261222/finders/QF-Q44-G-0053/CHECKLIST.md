# Bug-Class Sweep Checklist: Q44-G-0053 (`qubes-core-qubesdb/client/qdb-client.c:1-818`)

## a. C Memory & Integer Safety
- **Integer wraparound & unvalidated allocation size (`LEAD Q44-G-0053-03`)**:
  - `qdb-client.c:410` (`qdb_read`) and `qdb-client.c:591` (`qdb_multiread`): `hdr.data_len` (`uint32_t`) is never checked against `QDB_MAX_DATA` (3072). `malloc(hdr.data_len+1)` performs 32-bit unsigned addition; when `hdr.data_len == 0xFFFFFFFFu` (`\xff\xff\xff\xff`, zero NUL bytes), `hdr.data_len + 1` wraps to `0`, `malloc(0)` succeeds on glibc, and the `while (got_data < hdr.data_len)` read loop (`qdb-client.c:414-426`, `598-612`) writes arbitrary stream bytes past the small heap chunk.
- **Missing NUL-termination before `strdup()` (`LEAD Q44-G-0053-01`, `02`, `03`, `04`)**:
  - `qdb-client.c:355` (`get_response`), `487` (`qdb_list`), `638` (`qdb_multiread`), `809` (`qdb_read_watch`): `strdup(hdr.path)` assumes `hdr.path[64]` is NUL-terminated. Under normal framing `qubesdb-daemon` guarantees NUL termination, but after any stream desynchronization 64 non-NUL bytes cause a stack out-of-bounds read past `hdr.path`.
- **Unchecked `strdup()` return values**:
  - `qdb-client.c:272` (`qdb_open`): `h->vmname = strdup(vmname)` is unchecked; on OOM `h->vmname` becomes `NULL`, silently opening the local daemon (`dom0`) instead of the requested VM's daemon. Noted as OOM-only reliability/domain-confusion flaw (not realistically guest-triggerable).
  - `qdb-client.c:355` (`get_response`): `w->path = strdup(hdr->path)` is unchecked; on OOM a `path_list` node with `w->path == NULL` is pushed onto `h->watch_list`, causing a later `qdb_read_watch()` call to return `NULL` with stale `errno`.
- **Signedness & integer truncation**:
  - `qdb-client.c:29`: `typedef int rw_ret_t;` holds `read()` return values (`ssize_t`). On Linux `read()` is capped at `0x7ffff000` (`< INT_MAX`), so truncation cannot turn a valid positive read into negative, though `ssize_t` should be used.
  - `qdb-client.c:255` (`send_command_to_daemon`): `write(h->fd, data, hdr->data_len) < hdr->data_len` compares `ssize_t` with `uint32_t`. Safe on x86_64 (`long` widens `uint32_t`), buggy on 32-bit targets where `-1` converts to `0xFFFFFFFFU` and masks write failure.
  - `qdb-client.c:498` (`qdb_list`) and `617,627` (`qdb_multiread`): `int count` grows by `1` per entry; `(count+1) * sizeof(char*)` / `2*(count+2)*sizeof(char*)` would only overflow `int` near `2^30` entries (unreachable in RAM, though unbounded growth causes OOM; see section h).
- **Uninitialized memory / padding leaks**:
  - `qdb-client.c:375,441,534,668,709`: all outbound command `struct qdb_hdr hdr = { 0 };` structs are zero-initialized (fixing `#11322` / PR `#86`; `include/qubesdb.h:129` defines explicit `uint8_t padding[3]`).
  - `qdb-client.c:781` (`qdb_read_watch`): `struct qdb_hdr hdr;` is uninitialized on stack, only populated by `read()`, never transmitted; safe on complete reads, though stack bytes exist past `hdr.path` if `strdup` over-reads on desync.
  - `qdb-client.c:72-85,285-289` (`_WIN32` + `BACKEND_VMM_wni`): if `GetUserName` fails before `qh->read_pipe`/`write_pipe` are set to `INVALID_HANDLE_VALUE`, `qdb_open`'s `error:` path passes uninitialized heap values to `CloseHandle()`. Not built on Linux or Xen QWT.
- **Buffer bounds on outbound paths / payloads**:
  - `verify_path()` (`qdb-client.c:363-372`) enforces `path != NULL`, `path[0] == '/'`, and `strlen(path) < QDB_MAX_PATH` (64), making `strcpy(hdr.path, path)` (`qdb-client.c:390,457,552,684,721`) safe against stack overflow.
  - `qdb_write` (`qdb-client.c:676`) allows `value_len == QDB_MAX_DATA` (3072) whereas `daemon/db-cmds.c:127` rejects `>= QDB_MAX_DATA` (off-by-one mismatch, safely rejected with `QDB_RESP_ERROR`).
- **Use-after-free / double-free**:
  - Audited `free_path_list` (`qdb-client.c:51-60`), `qdb_close` (`300-317`), `free_multiread_entries` (`522-530`), and all `qdb_list` / `qdb_multiread` error paths (`466-518`, `559-646`): no UAF or double-free found.
- **Partial `read()` / `write()` on `AF_UNIX` `SOCK_STREAM` (`LEAD Q44-G-0053-01`, `02`, `03`, `04`)**:
  - `qdb-client.c:330,346-349` (`get_response`) and `qdb-client.c:800-805` (`qdb_read_watch`) perform a single `read(h->fd, &hdr, sizeof(hdr))` and abort on `0 < len < 72` without looping or closing `h->fd`, causing deterministic stream desynchronization when `qubesdb-daemon` `write_client_buffered()` flushes a `>SO_SNDBUF` `client->write_queue` in a non-multiple-of-72 chunk.
  - `qdb-client.c:234-259` (`send_command_to_daemon`) does not loop on partial writes, does not close `h->fd` on partial header or payload write failure, and uses `write()` without `MSG_NOSIGNAL`.

## b. Shared Memory & Double-Fetch
- Checked entire file (`qdb-client.c:1-818`): `qdb-client.c` does not map Xen grant pages, vchan rings, or X11 SHM directly; it communicates exclusively with the local `qubesdb-daemon` over `AF_UNIX` `SOCK_STREAM` (Linux) or named pipes (Windows). No shared-memory double-fetch exists in this chunk.
- Multi-step QubesDB TOCTOU in callers (e.g., `list()` then `read()` in `qubes/api/misc.py:56-60`) is outside `qdb-client.c` and returns `ENOENT` if a key is removed between calls.

## c. Path, Filename & Filesystem Safety
- `connect_to_daemon` Linux (`qdb-client.c:113-118,136-141`): formats `/var/run/qubes/qubesdb.%s.sock` and `.ro.sock` into `remote.sun_path[108]` via `snprintf()` without checking truncation (`>= 108`) or rejecting `/` / `..` in `qh->vmname`. Verified all callers across `r44` (`qubes/vm/qubesvm.py:1209`, `adminvm.py:326`, `vm/__init__.py:687`, `qubesdb-cmd.c:388`, `pacat-simple-vchan.c:977,1005`, `vm-log.c:89`): `vmname` is always `NULL`, a `validate_name()`-checked VM name (`^[a-zA-Z][a-zA-Z0-9_-]*$`, max 31 chars), or a local dom0 CLI `-d` argument. No untrusted guest controls `vmname`; hardening note only.
- `connect_to_daemon` Win32 (`qdb-client.c:67-82`): uses `StringCbPrintf` on `pipe_name[256]`; unchecked `HRESULT` and no separator filter, intra-VM Windows guest only.
- `verify_path` (`qdb-client.c:363-372`): checks leading `/` and `< QDB_MAX_PATH`; QubesDB keys are in-memory strings, not filesystem paths, and daemon `verify_path()` (`daemon/db-cmds.c:39-71`) restricts characters to `[a-zA-Z0-9_.:/@-]` with no leading `-`.

## d. Protocol Framing & Escaping
- **Critical framing bug (`LEAD Q44-G-0053-01`, `02`, `03`, `04`)**:
  - `qdb_read_watch` (`qdb-client.c:800-809`) and `get_response` (`qdb-client.c:330-359`) assume a 72-byte `struct qdb_hdr` is always delivered atomically by a single `read()` on `AF_UNIX` `SOCK_STREAM`. On Linux, `daemon/db-cmds.c:342` (`write_client_buffered`) flushes `client->write_queue` via non-blocking `write()`, which stops at kernel `sk_sndbuf` boundaries that are not multiples of 72 bytes (verified empirically: `219264 % 72 == 24` and `182720 % 72 == 56`). A short `read()` drops the partial header bytes while leaving `h->fd` open (`h->connected == 1`), permanently shifting frame boundaries for every subsequent read.
  - Because `client/Makefile` and `rpm_spec/qubes-db.spec.in` build without `-DNDEBUG`, `assert()` is active in dom0 `/usr/lib64/libqubesdb.so` (`qdb-client.c:351,405,408,475,694,697,698,737,739,740,808`), turning stream desynchronization directly into `SIGABRT` crashes of `qubesd`!
  - `qdb_read` (`qdb-client.c:411-424`), `qdb_list` (`qdb-client.c:467-493`), and `qdb_multiread` (`qdb-client.c:575-644`) all return `NULL` without closing `h->fd` or setting `h->connected = 0` when `get_response()`, payload `read()`, or `malloc`/`realloc`/`strdup` fails mid-response, leaving unread daemon responses (including guest-controlled value bytes) in the socket stream.
  - In `qdb_read` and `qdb_multiread`, if the stream is offset into a guest-controlled QubesDB value (up to 3,071 arbitrary non-NUL bytes), the guest can embed a valid non-NUL fake `struct qdb_hdr` (`type = 0x0a`/`0x0b`, `data_len = 0xFFFFFFFF`), triggering the `malloc(hdr.data_len+1)` wraparound heap overflow (`LEAD Q44-G-0053-03`).

## e. Command & Option Injection (Shell/C/Python)
- Checked entire file (`qdb-client.c:1-818`): no `system()`, `popen()`, `exec*()`, format-string injection (`snprintf` uses fixed format macros `QDB_DAEMON_PATH_*`), or environment-variable reads. Clean.

## f. Policy, Authorization & State Machine
- **Reconnection drops watches (`qdb-client.c:190,229,239,774`)**: `/* FIXME: register watches again */` — reconnecting a handle via `send_command_to_daemon` or `qdb_watch_fd` silently drops all previously registered watches.
- **Hidden buffered watch events (`qdb-client.c:350-358,758-778,790-795`)**: `get_response()` pushes out-of-band `QDB_RESP_WATCH` frames onto `h->watch_list` (in LIFO order, reversing event order), while `qdb_watch_fd()` only exposes `h->fd`. Event-loop callers (`qubesd` `asyncio.add_reader`, `pacat-simple-vchan`) waiting on `qdb_watch_fd()` will not wake for events already buffered in `h->watch_list` until a new frame arrives on `h->fd`.
- **Unchecked `strdup(vmname)` domain fallback (`qdb-client.c:272`)**: On OOM, `qdb_open(vmname)` sets `h->vmname = NULL` and connects to local (`dom0`) QubesDB instead of `<vmname>`.
- **Non-thread-safe shared `qdb_handle_t` under `Py_BEGIN_ALLOW_THREADS`**: Checked `qubes-core-admin/qubes/` for concurrent access to `vm.untrusted_qdb`; `qubesd` runs single-threaded asyncio and does not share `untrusted_qdb` across `run_in_executor` worker threads.
- **RW-to-RO fallback (`qdb-client.c:104-146`)**: Intentional design allowing unprivileged read-only clients to connect to `.ro.sock`; write commands on RO sockets are rejected by daemon (`daemon/db-cmds.c:408,464`).
- **Missing `if (!h)` check in `qdb_watch_fd` (`qdb-client.c:768`)**: Inconsistent with every other public API function, though current callers check `h` first.

## g. Network & Firewall
- Not applicable to `qdb-client.c` directly (local Unix socket / named pipe IPC client only). Checked `qubesagent/firewall.py` (`qubes-core-agent-linux`), which uses `qdb-client.c` inside `sys-firewall` to read dom0-written `/qubes-firewall/` entries; its `SIGHUP`/`SIGTERM` masking comment (`firewall.py:348-349`) explicitly acknowledges that interrupting `qdb` operations corrupts protocol state, confirming the underlying client desynchronization defect.

## h. Error Paths & Resource Exhaustion
- **Unbounded `QDB_RESP_WATCH` drain loop & heap growth (`LEAD Q44-G-0053-02`)**: `get_response()` (`qdb-client.c:325-359`) loops `do { ... malloc(sizeof(*w)); strdup(hdr->path); } while (hdr->type == QDB_RESP_WATCH);` with no iteration or memory cap. Combined with `daemon/db-daemon.c:461,536-573` (vchan writes processed before client `POLLIN`, and non-empty `client->write_queue` suppresses `POLLIN` on the client socket), a guest flooding a watched path while `qubesd` calls `start_qdb_watch()` (`qubes/vm/__init__.py:693-694`) can block `qubesd`'s event loop indefinitely and exhaust dom0 memory.
- **Persistent `qubesd` DoS via `SIGABRT` (`LEAD Q44-G-0053-01`)**: `qubesd.service` has `Restart=on-failure`, `RestartSec=1s` with default systemd `StartLimitBurst=5` / `StartLimitIntervalSec=10s`. Five consecutive guest-triggered `assert(hdr.type == QDB_RESP_WATCH)` crashes permanently halt `qubesd` in dom0.
- **Unbounded list/multiread memory & quadratic `realloc` (`LEAD Q44-G-0053-03`, `04`)**: `qdb_list()` (`qdb-client.c:466-498`) and `qdb_multiread()` (`qdb-client.c:574-646`) impose no entry-count cap, and `qdb_multiread` calls `realloc` on every single entry (`qdb-client.c:617,627`, O(N^2) copy cost).
- **Incomplete error-path cleanup**:
  - `qdb_read` (`qdb-client.c:411-424`), `qdb_list` (`467-493`), `qdb_multiread` (`575-644`), `get_response` (`346-354`), `qdb_read_watch` (`800-805`), and `send_command_to_daemon` (`234-259`) fail to close `h->fd` and clear `h->connected` on protocol/partial-I/O/OOM errors (and `qdb_read`/`qdb_multiread` fail to set `errno = EPIPE` on `read() == 0` EOF).
  - `get_response` on `_WIN32` (`qdb-client.c:336-337`) closes `h->read_pipe` on EOF while leaking `h->write_pipe` (since `qdb_close` skips closing pipes when `!h->connected`).
  - `verify_path` failures in `qdb_read`/`qdb_list`/`qdb_multiread`/`qdb_write`/`qdb__simple_cmd` return without setting `errno = EINVAL`, leaving stale `errno` (e.g., `ENOENT` causes `python/qubesdb.c` to return `None` instead of raising `qubesdb.Error`).

## i. Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubesdb`, `qdb`, `qdb-client`, `11322`, `qdb_read_watch`, `get_response`, `qdb_multiread`, `qdb_list`, `write_client_buffered`:
  - **Advisory 18 / `#11322` / `QubesOS/qubes-core-qubesdb#86` (merged in `v4.3.4`, present in both `r43` and `r44`)**: Uninitialized `struct qdb_hdr` stack/padding leak from dom0 to guest. Verified complete in `qdb-client.c` (`struct qdb_hdr hdr = { 0 };` at lines 375, 441, 534, 668, 709; explicit `padding[3]` in `qubesdb.h:129`; `memset` in `daemon/db-cmds.c:129-131`).
  - **Advisory 06 / `QubesOS/qubes-core-qubesdb#88` (open PR)**: Daemon-side per-VM DB entry/memory quotas and non-blocking Xen vchan in `daemon/`. Does not touch `client/qdb-client.c`, and note that Lead 01 and Lead 02 overwrite a single key repeatedly (`/audio-input-request/x`), completely bypassing DB entry quotas.
  - **Advisory 17 / `QubesOS/qubes-core-qubesdb#89` (open PR)**: Daemon-side cleanup (zeroing freed structs/buffers, `init_vchan`). Does not touch `client/qdb-client.c`.
  - **Tracker `EXP-U7`**: `qubes.FeaturesRequest` (`qubes/api/misc.py:56-60`) stalling `qubesd` via many DB entries under `/features-request/`. Distinct from `qdb-client.c`'s framing desynchronization, `SIGABRT` crashes, unbounded watch-drain loop, and `uint32_t` `malloc(hdr.data_len+1)` overflow.
  - **Result**: All four leads (`Q44-G-0053-01` through `Q44-G-0053-04`) are **new** and present identically in both `r44` and `r43` (`diff` = 0 lines).
