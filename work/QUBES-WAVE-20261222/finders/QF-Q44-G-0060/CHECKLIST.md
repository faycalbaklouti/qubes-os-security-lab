# Bug-Class Audit Checklist - Q44-G-0060

Chunk: `Q44-G-0060` (`r44`, class `G`, 299 lines, 2 `<header-defs>` blocks)
Files audited in full in source order:
- `qubes-core-qubesdb/include/qubesdb-client.h:1-165`
- `qubes-core-qubesdb/include/qubesdb.h:1-134`
- `r43` parity: `diff -u` against `/srv/lanes/qubeswave/trees/r43/` is empty for both headers (identical to `r44`, version `4.3.4`, commit `ec6e829`).

## a. C memory & integer safety
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb-client.h:1-165`: all 12 public prototypes (`qdb_open`, `qdb_close`, `qdb_read`, `qdb_list`, `qdb_multiread`, `qdb_write`, `qdb_rm`, `qdb_watch`, `qdb_unwatch`, `qdb_read_watch`, `qdb_watch_fd`, `#ifdef _WIN32 qdb_free`) cross-checked against `qubes-core-qubesdb/client/qdb-client.c:265-818`.
  - `qubes-core-qubesdb/include/qubesdb.h:11-96,123-134`: `enum qdb_msg` range (`0..13`), `QDB_INVALID_CMD` (`0xff`), `QDB_MAX_DATA` (`3072`), `QDB_MAX_PATH` (`64`), and `struct qdb_hdr` layout/alignment/padding verified with GCC (`sizeof(struct qdb_hdr) == 72`, `alignof == 4`, `type@0`, `path@1`, `padding@65`, `data_len@68`, `data@72`).
- **Found**:
  - No security defects. Both headers contain zero executable code, zero inline functions, and zero expression macros.
  - `struct qdb_hdr` has zero unnamed compiler alignment padding bytes (`1 + 64 + 3 + 4 = 72`), because explicit `uint8_t padding[3]` (`qubesdb.h:129`) is present and zeroed across client and daemon (`qdb-client.c:375,441,534,668,709`, `db-cmds.c:130-132,315-316,886`, `db-core.c:251`).
  - `char data[0]` (`qubesdb.h:133`) is never dereferenced anywhere in `r44` and contributes 0 bytes to `sizeof(struct qdb_hdr)`.
  - `unsigned int` length parameters in `qubesdb-client.h:69,78,91,101` match 32-bit `uint32_t data_len` on all supported targets and are bounded by `QDB_MAX_DATA` (3072), preventing integer wrap in `hdr.data_len + 1`.
  - Non-security observations: (1) `qubesdb-client.h:33` and `qubesdb.h:130` state maximum data length `QDB_MAX_DATA` (3072), matching `qdb-client.c:676` (`value_len > QDB_MAX_DATA`), while `daemon/db-cmds.c:127` rejects `data_len >= QDB_MAX_DATA` (max 3071 bytes, fail-closed, already noted in `ADV:17-INFO-qubesdb-daemon-cleanup` line 71); (2) `qubesdb-client.h:30` omits `@` from the documented path charset although `daemon/db-cmds.c:64` allows it; (3) `qubesdb.h:100,107,118` uses `#ifdef WIN32` whereas `qubesdb-client.h:4,146,152` and C sources use `#ifdef _WIN32` (compile-time portability quirk only, not a runtime security issue).

## b. Shared memory & double-fetch
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb.h:123-134` (`struct qdb_hdr`) and its receive paths in `qubes-core-qubesdb/daemon/db-cmds.c:707-738` (`handle_vchan_data`) and `799-825` (`handle_client_data`).
- **Found**:
  - Clean. Neither header defines shared-memory ring structs or guest-accessible memory mappings. `struct qdb_hdr` is copied out of Xen vchan / Unix socket into private local storage (`untrusted_hdr`) before validation in `verify_hdr()`.

## c. Path, filename & filesystem safety
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb.h:99-121`: `QDB_DAEMON_PATH_RW_PATTERN` (`"/var/run/qubes/qubesdb.%s.sock"`), `QDB_DAEMON_PATH_RO_PATTERN` (`"/var/run/qubes/qubesdb.%s.ro.sock"`), `QDB_DAEMON_LOCAL_RW_PATH`, `QDB_DAEMON_LOCAL_RO_PATH`, and Windows named-pipe patterns (`QDB_DAEMON_PATH_PATTERN`, `QDB_DAEMON_LOCAL_PATH`).
  - Traced all `qdb_open(...)` and `qubesdb.QubesDB(...)` callers across `r44` (`vm-log.c:89`, `pacat-simple-vchan.c:977,1005`, `qubesdb-cmd.c:388`, `python/qubesdb.c:505`, `qubes-core-admin/qubes/vm/{qubesvm,adminvm,__init__}.py`, `qubes-core-agent-linux/*`).
- **Found**:
  - Clean. No untrusted guest input reaches the `%s` socket-path format patterns (dom0 callers pass validated VM names `[a-zA-Z][a-zA-Z0-9_-]{0,30}`; guest callers pass `NULL` for the local socket). RW and RO socket paths are distinct, preserving permission separation enforced by `db-daemon.c` and `db-cmds.c:411,469`.

## d. Protocol framing & escaping
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb.h:11-96,123-134`: fixed 72-byte binary header + length-prefixed payload framing, sentinel termination (`data_len = 0`, `path[0] = 0`) for `QDB_RESP_MULTIREAD` (`qubesdb.h:27-28`) and `QDB_RESP_LIST` (`qubesdb.h:35-36`), watch-event interleaving semantics (`qubesdb.h:47-50`), and vchan ring fit (`72 + 3072 = 3144 < 4096` ring size in `db-daemon.c:729,733`).
- **Found**:
  - Clean. Binary framing has no escaping/line-splitting ambiguity; end-of-list sentinel `path[0] == '\0'` cannot collide with valid keys (which must begin with `'/'`, `db-core.c:99`); `QDB_INVALID_CMD` (`0xff`) cannot collide with `enum qdb_msg` (`0..13`); maximum frame size fits cleanly in the 4096-byte vchan ring without deadlock.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb-client.h:1-165` and `qubes-core-qubesdb/include/qubesdb.h:1-134`.
- **Found**:
  - Clean. Pure C headers with no shell invocation, subprocess spawning, option parsing, or environment variable reads.

## f. Policy, authorization & state machine
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb.h:4-91`: documented trust contexts (`dom0 -> VM`, `VM -> dom0`, local client -> daemon) and local-only vs inter-VM message rules in `enum qdb_msg`, cross-checked against `daemon/db-cmds.c:98-122` (`verify_hdr`) and `740-784` (`handle_vchan_data`).
- **Found**:
  - Clean. Local-only commands (`QDB_CMD_READ`, `QDB_CMD_LIST`, `QDB_CMD_WATCH`, `QDB_CMD_UNWATCH`) and client-only responses (`QDB_RESP_ERROR_NOENT`, `QDB_RESP_READ`, `QDB_RESP_LIST`, `QDB_RESP_WATCH`) match the allowlist enforced on `vchan == 1` vs `vchan == 0` in `daemon/db-cmds.c:98-122`.

## g. Network & firewall
- **Checked**:
  - Both headers for any networking, routing, or firewall definitions.
- **Found**:
  - Clean (not applicable: no network/firewall rules or interface bindings exist in these headers).

## h. Error paths & resource exhaustion
- **Checked**:
  - `qubes-core-qubesdb/include/qubesdb-client.h:44-160` (error return conventions and memory ownership docs) and `qubes-core-qubesdb/include/qubesdb.h:93-96` (per-message bounds `QDB_MAX_DATA`, `QDB_MAX_PATH`).
- **Found**:
  - Clean. Neither header executes code, holds locks/FDs, or performs allocations. Single-message sizes are tightly bounded (`64` / `3072` bytes). Daemon-side aggregate entry/memory quotas are outside these headers and already tracked in `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` / `QubesOS/qubes-core-qubesdb#88`.

## i. Historical QSB & duplicate check
- **Checked**:
  - `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qubesdb`, `qubesdb.h`, `qubesdb-client.h`, `qdb_hdr`, `QDB_MAX_PATH`, `QDB_MAX_DATA`.
- **Found**:
  - `QubesOS/qubes-issues#11322` / `QubesOS/qubes-core-qubesdb#86` / `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak`: uninitialized `struct qdb_hdr` tail and unnamed 3-byte padding leaked over vchan — **already fixed** in `v4.3.4` (`ec6e829`, present in both `r43` and `r44`) with explicit `uint8_t padding[3]` at `include/qubesdb.h:129` and zeroing across `qdb-client.c`, `db-cmds.c`, and `db-core.c`.
  - `ADV:17-INFO-qubesdb-daemon-cleanup` / `QubesOS/qubes-core-qubesdb#88` / `#89`: daemon-side cleanups and quotas; already documents the 1-byte `QDB_MAX_DATA` off-by-one between client/docs and `db-cmds.c:127`.
  - `mirage/mirage-qubes#83` / `#84`: separate OCaml Mirage client implementation parsing issues.
  - No unfixed historical QSB or sibling variant affects `include/qubesdb-client.h` or `include/qubesdb.h`.
