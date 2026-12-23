# Whole-Chunk Bug-Class Checklist: Q44-G-0059

Target: `qubes-core-qubesdb/daemon/qubesdb_internal.h:1-136` (tree `r44`, identical to `r43` per `r43-delta.tsv`, 136 lines, 1 block `<header-defs>`).
Consumers inspected: `daemon/db-core.c`, `daemon/db-cmds.c`, `daemon/db-daemon.c`, `daemon/buffer.h`, `daemon/buffer.c`, `daemon/Makefile`, `include/qubesdb.h`, `include/qubesdb-client.h`, `fuzz/db-daemon_fuzzer.c`, `qubes-core-vchan-xen/vchan/libvchan.h`, `qubes-core-admin/qubes/vm/qubesvm.py`.

## a. C memory & integer safety
- **Executable code / macros:** Checked lines 1-136. The header defines no inline functions and no function-like macros; only `#define` integer/string constants (`INVALID_CLIENT_SOCKET`, `SERVER_SOCKET_BACKLOG`, `CLIENT_SOCKET_FORMAT`, `QUBESDB_VCHAN_PORT`, `MAX_FILE_PATH`, `MAX_CLIENTS`), typedefs (`client_socket_t`, `send_watch_notify_t`), 5 structs, and 17 function prototypes.
- **Inode field width / signedness (`qubesdb_internal.h:90-92`):** `int rw_socket_ino`, `int ro_socket_ino`, and `int pidfile_ino` store 64-bit unsigned `ino_t` (`stat_buf.st_ino`) into 32-bit signed `int` (`db-daemon.c:699,701,776`) and compare them back against `stat_buf.st_ino` (`db-daemon.c:793,819,837`). If `st_ino >= 2^31`, storing into `int` produces a negative value whose conversion back to `ino_t` sign-extends (`0xffffffff8xxxxxxxUL != 0x000000008xxxxxxxUL`), causing `close_server_socket()` and `remove_pidfile()` to skip unlinking their own files on shutdown. **Verdict:** Dom0-local reliability/hygiene bug only (not cross-boundary: `/var/run/qubes` is dom0-owned `tmpfs`, not guest-controllable; Linux `tmpfs` `get_next_ino()` is 32-bit unsigned so truncation only yields false negatives, never unlinking a wrong socket). Already recorded as a `-Wsign-compare` cleanup in `ref/tracker/patches/verified/userspace-c/11322-01-qubes-core-qubesdb-wextra-clean-main.patch`.
- **Length fields and prototypes (`qubesdb_internal.h:43,49,109,123,127`):** `qubesdb_entry.value_len` (`int`), `qubesdb_watch.cmp_len` (`int`), and `int data_len` parameters in `qubesdb_write`, `handle_client_data`, and `write_vchan_or_client` receive values bounded by `verify_hdr()` (`untrusted_hdr->data_len < QDB_MAX_DATA` = 3072 at `db-cmds.c:127`), `strlen(path) < QDB_MAX_PATH` (64 at `db-core.c:103,206`), `sizeof(struct qdb_hdr)` (72), or `0`. No integer overflow or negative length reaches these fields on valid paths.
- **Prototype / ABI consistency (`qubesdb_internal.h:33,35,101-134`):** Verified all 17 prototypes and both POSIX and `_WIN32` `send_watch_notify_t` typedefs against `daemon/db-core.c` and `daemon/db-cmds.c`; every signature matches identically. (Note: `qubesdb_fire_watches` at `db-core.c:262,266` checks `send_watch_notify(...) < 0` whereas `write_client_buffered` returns `1`/`0`/`-1` and `send_watch_notify` returns `1`/`0`, causing diagnostic-log-only inaccuracy in `db-core.c`/`db-cmds.c`, not a security issue.)
- **Format strings (`qubesdb_internal.h:20,22`):** `CLIENT_SOCKET_FORMAT` is `"%d"` on POSIX (matches `client_socket_t fd` = `int` in `db-core.c:263`, `db-cmds.c:819`) and `"%lld"` on `_WIN32` (matches `LONGLONG id` in `db-core.c:267`, `db-cmds.c:821`).
- **Uninitialized struct padding across domains:** Checked lines 38-99. None of `struct qubesdb_entry`, `struct qubesdb_watch`, `struct qubesdb`, `struct client`, or `struct db_daemon_data` are sent raw over vchan or sockets; wire messages use `struct qdb_hdr` from `include/qubesdb.h`.
- **Zero-length array member (`qubesdb_internal.h:98`):** `struct qdb_hdr vchan_pending_hdr` (which ends with `char data[0]` in `include/qubesdb.h:132`) is placed as the final member of `struct db_daemon_data`, zeroed and initialized to `QDB_INVALID_CMD` in `init_vchan()` (`db-daemon.c:718-719`) before `handle_vchan_data()` runs in production builds (only the non-built fuzzer `fuzz/db-daemon_fuzzer.c:127-134` omits `QDB_INVALID_CMD`).
- **Include hygiene (`qubesdb_internal.h:8-12`):** `<qubesdb.h>` is included only under `#ifdef _WIN32` despite lines 41, 48, and 98 using `QDB_MAX_PATH` and `struct qdb_hdr` unconditionally; POSIX translation units include `<qubesdb.h>` beforehand (compile-time dependency only).
- **`assert.h` (`qubesdb_internal.h:14`):** Audited all `assert()` calls in `daemon/*.c` (`db-cmds.c:340`, `db-daemon.c:456,485,486,565,581`, `buffer.c:92`); none can be tripped by an untrusted vchan peer.

## b. Shared memory & double-fetch
- Checked `qubesdb_internal.h:5,76,97-98`. No shared-memory ring layout is defined here (handled inside `qubes-core-vchan-xen`). `vchan_pending_hdr` (`line 98`) stores a daemon-private copy of the already-validated 72-byte `struct qdb_hdr` when payload bytes are not yet ready in the vchan ring (`db-cmds.c:722-737`), preventing header double-fetch across partial vchan reads. (Blocking/race issues in `vchan_write_nonblock()` and `libvchan_recv()` belong to `db-cmds.c` / `db-daemon.c`, outside this chunk.)

## c. Path, filename & filesystem safety
- Checked `MAX_FILE_PATH` (`line 27`, `256`) and `rw_socket_ino`/`ro_socket_ino`/`pidfile_ino` (`lines 90-92`).
- `MAX_FILE_PATH` sizes `log_path` (`db-daemon.c:956`, `snprintf`) and Windows `pipe_name` (`db-daemon.c:384`, `StringCbPrintfW`), formatting dom0-trusted `d->remote_name` from `qubesd` (`qubesvm.py:2659`).
- `struct qubesdb_entry.path` (`line 41`) and `struct qubesdb_watch.path` (`line 48`) are fixed `char[QDB_MAX_PATH]` (64 bytes), NUL-terminated and character-allowlisted by `verify_path()` (`db-cmds.c:38-72`) and `qubesdb_insert()` (`db-core.c:96-104`); they are in-memory DB keys, not filesystem paths.

## d. Protocol framing & escaping
- Checked `QUBESDB_VCHAN_PORT` (`line 25`, `111`) across `r44` via `rg`; no port collision with qrexec (`512+`), GUI, or PulseAudio (`4713`/`4714`) vchan ports.
- Wire framing definitions live in `include/qubesdb.h` (chunk `Q44-G-0060`), not in `qubesdb_internal.h`.

## e. Command & option injection (Shell/C/Python)
- Checked lines 1-136. No shell commands, `exec*`/`system`/`popen`, option parsing, or environment variable handling exist in `qubesdb_internal.h`.

## f. Policy, authorization & state machine
- Checked `struct client` (`lines 62-71`) and `struct db_daemon_data` (`lines 73-99`).
- On POSIX, `client->can_write` (`line 69`) separates `rw_socket_fd` (`1`) from `ro_socket_fd` (`0`), enforced in `handle_write()` (`db-cmds.c:411`) and `handle_rm()` (`db-cmds.c:469`). On `_WIN32`, `struct client` has no `can_write` field because Windows QubesDB only runs inside a Windows guest VM (intra-VM only).
- `remote_connected` (`line 77`) and `multiread_requested` (`line 95`) track initial vchan synchronization state (`db-cmds.c:740-776`), preventing duplicate `QDB_CMD_MULTIREAD` and unsolicited `QDB_RESP_MULTIREAD`.

## g. Network & firewall
- Not applicable to `qubesdb_internal.h`: QubesDB operates over Xen vchan and local Unix sockets / Windows named pipes with no IP routing, conntrack, or firewall rules.

## h. Error paths & resource exhaustion
- `MAX_CLIENTS` (`line 28`, `256`) and `SERVER_SOCKET_BACKLOG` (`line 19`, `5`) bound local clients (`db-daemon.c:100` closes excess connections, matching `fds[MAX_CLIENTS + 3]` in `db-daemon.c:434,474`). Local dom0 sockets are only accessible to dom0 processes.
- **Cross-file runtime DoS note (outside this header, already reported):** `struct qubesdb` (`lines 53-60`) carries no entry-count or byte-quota members and `struct db_daemon_data.vchan_buffer` (`line 97`) has no cap field because `db-cmds.c` (`Q44-G-0055`), `db-core.c` (`Q44-G-0056`), and `buffer.c` (`Q44-G-0054`) enforce no per-VM memory cap on dom0 `qubesdb-daemon`. That runtime defect is already documented in `history.tsv` (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`) and open PR `QubesOS/qubes-core-qubesdb#88` (which adds `QDB_VM_MAX_SIZE` and `size_t size` to `qubesdb_internal.h:53-60`).
- Unused macro: `INVALID_CLIENT_SOCKET` (`line 18`) is never referenced (harmless dead code).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QubesOS/qubes-issues#11322` / merged PR `QubesOS/qubes-core-qubesdb#86` (`ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak`): `struct qdb_hdr` stack/padding leak is already fixed in both `r43` and `r44`; no sibling struct-padding leak exists in `qubesdb_internal.h`.
  - `QubesOS/qubes-core-qubesdb#88` (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`): open PR adding per-VM dom0 DB size quota (`QDB_VM_MAX_SIZE` / `size_t size` in `qubesdb_internal.h`, enforced in `db-cmds.c`/`db-core.c`); unmerged in `r44`/`r43`.
  - `QubesOS/qubes-core-qubesdb#89` (`ADV:17-INFO-qubesdb-daemon-cleanup`): open PR fixing OOM NULL-pointer copy in `db-core.c:143-152`.
  - `ref/tracker/patches/verified/userspace-c/11322-01-qubes-core-qubesdb-wextra-clean-main.patch`: already noted `int` -> `ino_t` for `rw_socket_ino`, `ro_socket_ino`, `pidfile_ino` (`qubesdb_internal.h:90-92`) as a `-Wextra` sign-compare cleanup.
  - `QSB-010`, `QSB-023`, `QSB-089` affect vchan/GUI/qrexec and do not introduce defects or sibling variants in `qubesdb_internal.h`.
- Checked `r43` vs `r44`: `qubes-core-qubesdb/daemon/qubesdb_internal.h` is byte-for-byte identical in both trees.
- Ran `qubesidx.py similar` and `qubesidx.py query` on `r44:qubes-core-qubesdb/daemon/qubesdb_internal.h:<header-defs>`; inspected top hits (`include/qubesdb.h`, `include/qubesdb-client.h`, `daemon/db-core.c`, `daemon/db-daemon.c`, `daemon/db-cmds.c`, `vchan/libvchan.h`) and found no additional cross-boundary security defects originating in `qubesdb_internal.h`.
