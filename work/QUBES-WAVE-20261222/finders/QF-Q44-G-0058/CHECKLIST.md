# Bug-Class Sweep Checklist — Q44-G-0058 (`qubes-core-qubesdb/daemon/db-daemon.c:870-1080`)

Chunk scope: `qubes-core-qubesdb/daemon/db-daemon.c:870-1080` (`main` / `fuzz_main`, 211 lines, 1 function). Tree `r44` (`ec6e829`, identical to `r43`).

## a. C memory & integer safety
- **Checked:** `db-daemon.c:878-945` (stack struct `d`, `argc`/`argv` bounds, `--rw-socket-perms=` parsing via `strncmp`/`strsep`/`strtoul`, `memset`/`RtlSecureZeroMemory`, `atoi`), `db-daemon.c:955-994` (`buf[6]`, `log_path[MAX_FILE_PATH]`, `snprintf`, `read(ready_pipe[0], ...)`), `db-daemon.c:1063` (`write(ready_pipe[1], ...)`).
- **Found:**
  - No buffer overflow, out-of-bounds read/write, format string, UAF, double-free, or uninitialized memory leak in `main()`.
  - `db-daemon.c:885-895`: rejects `argc < 1`, `argc < 2`, `argc > 4` (Linux) / `argc > 3` (Windows). Minor quirk: `argc == 4` without `--rw-socket-perms=` silently ignores `argv[3]` (trusted callers only).
  - `db-daemon.c:899-931`: `--rw-socket-perms=` parses octal via `strtoul(..., 8)`, verifies non-empty value, `*endptr == '\0'`, and `parse_mode <= 0777` (rejecting negative numbers that wrap to `ULONG_MAX` as well as overflows), and verifies `argc - arg_pos >= 1` afterward.
  - `db-daemon.c:940`: `atoi(argv[arg_pos])` has no error/range checking, but callers only pass `str(self.xid)` from libvirt (`qubes-core-admin/qubes/vm/qubesvm.py:2658`) or literal `0` (`qubes-db.service:8`, `qubes-db-dom0.service:7`).
  - `db-daemon.c:989`: `read(ready_pipe[0], buf, sizeof(buf)) < strlen("ready")` compares signed `ssize_t` with unsigned `size_t` (and does not retry `EINTR` or check `buf` contents). If `read()` returns `-1`, it promotes to `SIZE_MAX >= 5`, causing the parent to exit `0` instead of `1`. Not cross-boundary reachable (`ready_pipe` is a local dom0 pipe between parent and forked child; previously triaged as non-cross-qube in `ref/tracker/work/LHF-SWEEP-C-20261217-ver/raw/spotcheck/lane-triage.tsv:210`).
  - `db-daemon.c:970`: `snprintf(log_path, sizeof(log_path), "/var/log/qubes/qubesdb.%s.log", ...)` return value is unchecked, but `d.remote_name` is capped at 31 chars by `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:51`), giving a max length of 58 bytes vs `MAX_FILE_PATH` (256).

## b. Shared memory & double-fetch
- **Checked:** `db-daemon.c:1036-1053` (`init_vchan`, `request_full_db_sync`, `wait_for_full_db_sync`), `db-daemon.c:1070` (`mainloop`), plus traced `qubes-core-vchan-xen/vchan/init.c:47-72` (`libvchan_server_init`).
- **Found:** Clean. No shared-memory ring reads or double-fetches occur inside `main()` in dom0 mode (`d.remote_name != NULL`). `init_vchan(&d)` in dom0 sets up dom0-owned XenStore entries (`data/vchan/<domid>/111`) and grant pages while the guest domain is still paused (`qubes-core-admin/qubes/vm/qubesvm.py:1699, 1709`). `request_full_db_sync` / `wait_for_full_db_sync` (`db-daemon.c:1041-1053`) execute only when `!d.remote_name` (VM mode syncing from trusted dom0). Untrusted guest vchan I/O runs inside `mainloop(&d)` (`db-daemon.c:471-591`) and `handle_vchan_data` (`db-cmds.c:707-786`), outside this chunk.

## c. Path, filename & filesystem safety
- **Checked:** `db-daemon.c:970-982` (`log_path` construction, `umask(0)`, `open(log_path, O_WRONLY | O_CREAT | O_APPEND, 0664)`), `db-daemon.c:1015` (`init_server_socket`), `db-daemon.c:1068, 1073, 1076` (`create_pidfile`, `close_server_socket`, `remove_pidfile`), and `qubes-core-admin/qubes/vm/__init__.py:44-86` (`validate_name`).
- **Found:** Clean.
  - `d.remote_name` is validated by `qubes.vm.validate_name` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, length `<= 31`, cannot start with `.`, no `/`), preventing directory traversal in `/var/log/qubes/qubesdb.%s.log` (`db-daemon.c:970`), socket paths (`db-daemon.c:614-627`), and pidfile paths (`db-daemon.c:764, 788`).
  - `/var/log/qubes` and `/var/run/qubes` live in dom0 (no untrusted local users; no guest access to create symlinks or race files).
  - `open(log_path, ..., 0664)` with temporary `umask(0)` (`db-daemon.c:973-975`) restores `old_umask` immediately; no cross-qube secret is logged to stderr.
  - `remove_pidfile` and `close_server_socket` compare inode numbers (`d->*_ino == stat_buf.st_ino`) before unlinking.

## d. Protocol framing & escaping
- **Checked:** `db-daemon.c:955-994` (`ready_pipe` 5-byte `"ready"` signal), `db-daemon.c:1058-1065` (`sd_notify(1, "READY=1")` / `write(ready_pipe[1], "ready", 5)`), `db-daemon.c:1041-1053` (`request_full_db_sync` / `wait_for_full_db_sync`).
- **Found:** Clean. `ready_pipe` and `sd_notify` carry constant literals (`"ready"`, `"READY=1"`). No wire protocol parsing or escaping occurs in `main()` for untrusted peers (`!d.remote_name` syncs only from trusted dom0).

## e. Command & option injection (Shell/C/Python)
- **Checked:** `db-daemon.c:885-954`, `db-daemon.c:1057-1061`, and callers in `qubes-core-admin/qubes/vm/qubesvm.py:2561-2585, 2645-2662`, `qubes-core-admin/qubes/tools/qubesd.py:97-99`, `daemon/qubes-db.service`, `daemon/qubes-db-dom0.service`.
- **Found:** Clean. `main()` executes no shell or child binaries (`fork()` only daemonizes itself). `qubesd` invokes `qubesdb-daemon` via `asyncio.create_subprocess_exec` (with `runuser -u <qubes_user> --` when uid 0), passing `str(self.xid)` and `self.name` (validated, cannot begin with `-`), and explicitly removes `NOTIFY_SOCKET` from its environment at `qubesd.py:99` so child `qubesdb-daemon` instances do not inherit systemd notification sockets.

## f. Policy, authorization & state machine
- **Checked:** `db-daemon.c:898-945` (`rw_socket_mode`, `remote_domid`, `remote_name` mode selection), `db-daemon.c:949-995` (systemd vs fork daemonization), `db-daemon.c:1020-1071` (Windows service vs Linux startup sequence, `multiread_requested` state transition).
- **Found:** Clean.
  - Dom0 server mode (`d.remote_name != NULL`) vs VM client mode (`d.remote_name == NULL`) is determined strictly by trusted CLI arguments; in dom0, `qubesvm.py:2656` always passes non-empty `self.name`, and `qubes-db-dom0.service` passes `0 dom0`.
  - `--rw-socket-perms=` (`db-daemon.c:899-931`) is an opt-in Linux flag (not used in default unit files or `qubesvm.py`); its mode affects only intra-VM/local Unix socket access, not cross-boundary isolation.
  - `NOTIFY_SOCKET` check is consistent between lines 951 and 1058 (`sd_notify(1, "READY=1")` unsets it only after line 1058).
  - `db-daemon.c:1075`: `#ifndef WIN32` differs from `#ifndef _WIN32` used elsewhere (lines 754, 880, 934, 949, 1003, 1020, 1071); pure build-macro consistency issue, no security impact.

## g. Network & firewall
- **Checked:** `db-daemon.c:870-1080`.
- **Found:** Clean / not applicable. `main()` performs no network, routing, DNS, or nftables/iptables operations; it only sets up local `AF_UNIX` sockets (via `init_server_socket`) and Xen vchan (via `init_vchan`).

## h. Error paths & resource exhaustion
- **Checked:** `db-daemon.c:960-995` (FD handling around `close(0)` / `open` / `dup2` / `ready_pipe`), `db-daemon.c:1010-1053` (early `exit(1)` paths), `db-daemon.c:1068-1079` (`create_pidfile`, `close_server_socket`, `remove_pidfile`, exit cleanup).
- **Found:** Clean for cross-boundary security; minor local hygiene issues only:
  - `db-daemon.c:972-982`: `close(0)` without reopening `/dev/null` causes `log_fd` to take fd `0`, then `close(log_fd)` leaves fd `0` closed so `d.rw_socket_fd` receives fd `0`. Checked every reference to `rw_socket_fd`, `ro_socket_fd`, and `client->fd` across `db-daemon.c`, `db-cmds.c`, and `db-core.c`: all checks compare `< 0` or `== -1`, never falsy `0`, and stdin is never read. (If a caller ever closed fds 0 and 1 before exec, `dup2(log_fd, 1)` could overwrite `ready_pipe[1]`, but `qubesd` never does so.)
  - `db-daemon.c:1036-1053`: `exit(1)` on `init_vchan` or DB sync failure skips `close_server_socket(&d)`, leaving stale socket files until next VM start (unlinked in `init_server_socket`).
  - `db-daemon.c:1068`: `create_pidfile(&d)` return value is ignored (on failure `d.pidfile_ino` stays `0`, so `remove_pidfile` does not unlink anything).
  - `db-daemon.c:1070-1079`: `main()` returns on Linux without calling `libvchan_close(d.vchan)` or `qubesdb_destroy(d.db)`. Verified in `qubes-core-vchan-xen/vchan/io.c:369-424`: `libvchan_wait()` already removes `data/vchan/<domid>/111` on first client connect, `init_vchan()` calls `libvchan_close()` before reconnecting/exiting on dead domain, and the kernel closes `/dev/xen/gntalloc` and `/dev/xen/evtchn` and reclaims memory on process exit. Even if `SIGTERM` arrives while waiting for a never-connected client, at most one dom0-owned XenStore entry for that domid could remain until reboot; an untrusted guest cannot trigger `SIGTERM` or allocate new domids.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qubesdb`, `db-daemon.c`, `qubesdb-daemon`, `rw-socket-perms`, `ready_pipe`, `libvchan_close`, and `qubesdb_destroy`.
- **Found:**
  - Prior `qubes-core-qubesdb` items in `history.tsv` / tracker cover `db-cmds.c` / `db-core.c` / `include/qubesdb.h` / `init_vchan` (not `db-daemon.c:main`): `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak` (`QubesOS/qubes-core-qubesdb#86`, merged in 4.3.4), `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (`QubesOS/qubes-core-qubesdb#88`, open), `ADV:17-INFO-qubesdb-daemon-cleanup` (`QubesOS/qubes-core-qubesdb#89`, open), `ADV:61-MEDIUM` item 11 (freed entry zeroing hygiene), and `XF44-0246` / `QubesOS/qubes-vmm-xen#224` (`libxenvchan_server_init` error path in Xen).
  - `LHF-SWEEP-C-20261217-ver/raw/spotcheck/lane-triage.tsv:210` already flagged and triaged `db-daemon.c:989` (`-Wsign-compare` on `ready_pipe` read) as not reachable from another qube, and lines `328-329` flagged `getenv("NOTIFY_SOCKET")` at `db-daemon.c:951, 1058` as false positives.
  - No incomplete QSB fixes or sibling variants affect `db-daemon.c:870-1080`.
  - `r43` comparison: `qubes-core-qubesdb/daemon/db-daemon.c` is byte-for-byte identical between `r43` and `r44` (commit `ec6e829`, version 4.3.4).
