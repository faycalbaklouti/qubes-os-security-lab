# Bug-Class Audit Checklist: Q44-G-0057

Target: `qubes-core-qubesdb/daemon/db-daemon.c:1-869` (tree `r44`, class `G`, 21 functions; identical to `r43` via `diff -u`).

## a. C memory & integer safety
- **Checked**:
  - `wait_for_full_db_sync` (`db-daemon.c:49-81`): stack array `HANDLE wait_objects[2]` indexed only at 0 and 1; no heap allocation or integer arithmetic.
  - `add_client` (`db-daemon.c:94-126`): `size_t count` capped at `MAX_CLIENTS` (`256`, `qubesdb_internal.h:28`); `malloc(sizeof(*client))` and `buffer_create()` checked for `NULL` with `close(c)` and `free(client)` on failure (`db-daemon.c:107-120`); all `struct client` fields initialized before list insertion.
  - `disconnect_client` (`db-daemon.c:133-158`): calls `handle_client_disconnect`, closes `c->fd`, frees `c->write_queue`, unlinks `c` from `d->client_list`, and calls `free(client)`. Caller `mainloop` (`db-daemon.c:573-576`) advances `client = client->next` before `disconnect_client`, preventing list UAF.
  - `accept_new_client` (`db-daemon.c:164-180`): `unsigned int addrlen = sizeof(peer)` matches Linux `socklen_t`.
  - `pipe_thread_client` (`db-daemon.c:325-358`, WIN32 guest-only): stack `struct client c` stays live for thread lifetime and `handle_client_disconnect` removes all `&c` watches under `d->lock` before returning and calling `free(param)`. Minor format specifier mismatch: `LogWarning("... %lu ...", p->id, ...)` (`337,348`) prints 64-bit `LONGLONG` with `%lu` (32-bit on LLP64); guest-internal only.
  - `client_connected_callback` (`db-daemon.c:360-381`, WIN32 guest-only): checks `malloc` and `CreateThread` return values, frees `param` on failure.
  - `init_server_socket` (`db-daemon.c:383-422`, WIN32 guest-only): `StringCbPrintfW` writes into `WCHAR pipe_name[MAX_FILE_PATH]` bounded by `sizeof(pipe_name)`.
  - `fill_fdsets_for_select` (`db-daemon.c:433-469`): uses `struct pollfd fds[static MAX_CLIENTS + 3]` with `ppoll` (not `select`/`FD_SET`, avoiding `FD_SETSIZE` overflow); `assert(total_fds < MAX_CLIENTS + 3)` (`455`) matches `add_client`'s `count >= MAX_CLIENTS` cap; guards `d->vchan` before `libvchan_fd_for_select` (`448`).
  - `init_server_socket` (`db-daemon.c:599-703`, POSIX): `memset` zeroes both `sockaddr_un` structs (`606-607`); `(unsigned)snprintf(...) >= sizeof sun_path` (`614-625`) catches both truncation and negative errors; `_Static_assert` verifies `strcpy` of local path constants (`644-650`). Unchecked `socket()` returns (`664,683`) pass `-1` to `bind()`, which fails safely with `EBADF`. Non-security integer truncation: `d->rw_socket_ino = stat_buf.st_ino` and `d->ro_socket_ino = stat_buf.st_ino` (`698-701`) truncate 64-bit `ino_t` into 32-bit `int` (`qubesdb_internal.h:90-91`), producing `-Wsign-compare` in `close_server_socket:819,837` (same in `create_pidfile:776` / `remove_pidfile:793`).
  - `init_vchan` (`db-daemon.c:707-752`): frees old `d->vchan_buffer` and immediately allocates a new one (`708,713`), closes old `d->vchan` and nulls it (`709-712`), zeroes `d->vchan_pending_hdr` (`718-719`). If `libvchan_*_init()` fails (`735,747`), `d->vchan_buffer` remains allocated on the fatal exit path (minor leak noted in prior tracker advisory `17-INFO`).
  - `close_server_socket` (`db-daemon.c:800-841`, POSIX): `rw_sockname`/`ro_sockname` are uninitialized before `getsockname`, safe because `init_server_socket` binds NUL-terminated paths strictly shorter than `sizeof(sun_path)`.
  - `vchan_logger` (`db-daemon.c:863-869`, WIN32 guest-only): `StringCbVPrintfW(buf, sizeof(buf), format, args)` bounds formatting, then passes `buf` as the format argument to `_LogFormat(logLevel, FALSE, function, buf)`. Windows guest-only and fed only internal `libvchan` messages (no cross-boundary attacker input).
- **Found**: No cross-boundary memory corruption or integer overflow defects in `db-daemon.c:1-869`. Minor non-security issues noted above (`int` inode truncation, WIN32 `%lu` log mismatch, WIN32 `_LogFormat` indirection, `write_vchan_or_client(d, NULL, NULL, 0)` at `540` passing `NULL, 0` into `buffer_append`/`memcpy` on `EWOULDBLOCK`).

## b. Shared memory & double-fetch
- **Checked**:
  - `init_vchan` (`db-daemon.c:729`) + `qubes-core-vchan-xen/vchan/init.c:57` + `qubes-core-vchan-xen/vchan/io.c:223-255, 301-318` + `db-cmds.c:145-155, 713-738`: checked vchan blocking mode and double-fetch of guest-writable shared ring indices (`prod`/`cons`).
  - `mainloop` (`db-daemon.c:507-508`) + `qubes-core-vchan-xen/vchan/io.c:149-171, 320-360`: checked shared ring `cli_live` byte interaction with `libvchan_wait()` and `@releaseDomain` epoll wakeups.
- **Found**:
  - **LEAD Q44-G-0057-03 (`db-daemon.c:729`)**: `init_vchan()` leaves the dom0 vchan in blocking mode (`blocking = 1`), enabling guest shared-ring double-fetch TOCTOU hangs in `libvchan_write()` and `libvchan_recv()`, immune to `SIGTERM` and amplifying to a dom0 `qubesd` freeze via `qubes.FeaturesRequest`.
  - **LEAD Q44-G-0057-04 (`db-daemon.c:508`)**: `mainloop()` calls `libvchan_wait(d->vchan)` unconditionally on `fds[2].revents`; on Xen < 4.22, a guest writing `ring->cli_live = 2` causes any unrelated domain's `@releaseDomain` event to trap dom0's `qubesdb-daemon` in `libvchan_wait()`'s infinite 10-second `poll()` loop (also immune to `SIGTERM` and freezing `qubesd` via `qubes.FeaturesRequest`).

## c. Path, filename & filesystem safety
- **Checked**:
  - `init_server_socket` (`db-daemon.c:599-703`), `create_pidfile` (`755-779`), `remove_pidfile` (`781-796`), `close_server_socket` (`800-841`): all paths are under `/var/run/qubes` (`2770 root:qubes` in dom0 per `qubes-core-admin/linux/system-config/tmpfiles-qubes.conf:1`) using `d->remote_name` from trusted `argv[2]` (`qubesd` validated VM name or hardcoded `"dom0"`).
  - `rw_socket_mode` defaults to `0666` (`db-daemon.c:44`), with dom0 access controlled by `/var/run/qubes` `2770 root:qubes`.
  - Inode comparisons (`793, 819, 837`) avoid removing sockets or pidfiles belonging to a newly started daemon instance.
- **Found**: Clean (no guest-controlled path reaches filesystem operations in this chunk).

## d. Protocol framing & escaping
- **Checked**:
  - Message framing lives in `daemon/db-cmds.c` (chunk `Q44-G-0055`). Within `db-daemon.c`, `init_vchan` (`718-719`) clears `d->vchan_pending_hdr` and resets `type = QDB_INVALID_CMD` on every reconnect, preventing partial header state from leaking across vchan sessions.
  - `wait_for_full_db_sync` (`49-81`) and `mainloop` (`541-560`) break on `handle_ret == 2` (partial message), preventing busy-loops on incomplete frames (`qubes-issues#11144`).
- **Found**: Clean in `db-daemon.c` itself.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `db-daemon.c:1-869` contains no `system()`, `popen()`, `exec*()`, or shell invocation.
- **Found**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - Read-only vs read-write local socket enforcement: `mainloop:584` passes `is_rw_socket = 1` for `rw_socket_fd`, `mainloop:587` passes `is_rw_socket = 0` for `ro_socket_fd`, stored in `client->can_write` (`add_client:113`).
  - `d->remote_connected` transitions (`init_vchan:737,749`, `mainloop:511-536, 543-552`): reset to `0` on disconnect and on bad-data `init_vchan()` in dom0 so updates wait for guest re-sync (`QDB_CMD_MULTIREAD`).
  - Signal mask state machine (`mainloop:489-504`): on `ppoll` returning `-1` with `errno == EINTR` (`499-500`), `continue;` skips `sigprocmask(SIG_SETMASK, &oldmask, NULL)` (`504`). If a non-`SIGTERM` signal interrupts `ppoll`, the next iteration's `sigprocmask(SIG_BLOCK, &sigterm_mask, &oldmask)` saves `SIGTERM` as blocked in `oldmask`, leaving `SIGTERM` permanently masked. Local reliability bug only (not guest-triggerable).
  - WIN32 `mainloop` reconnect (`256-267`): if `init_vchan(d)` fails (`263`), `break` leaves `d->vchan == NULL` for the next loop's `libvchan_fd_for_select(d->vchan)` (NULL dereference), and `cleanup:` (`310-314`) omits `CloseHandle(pipe_thread)` when `WaitForSingleObject` succeeds. Guest-internal Windows VM reliability issues only (peer is trusted dom0).
- **Found**: Clean for cross-boundary authorization; local/guest-internal state-machine bugs noted above.

## g. Network & firewall
- **Checked**: No network interfaces, routing, DNS, or nftables/iptables rules in `db-daemon.c`.
- **Found**: Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked**:
  - `mainloop` vchan read loop (`db-daemon.c:541-560`): checked fairness/yield behavior against local dom0 clients (`563-588`) and `SIGTERM` (`493-496`).
  - `mainloop` reconnect paths (`db-daemon.c:509-537, 543-552`) + `init_vchan` (`707-752`): checked grant allocation (`libvchan_server_init`, 3 dom0 `xen_gntalloc` pages per call) and stderr logging (`/var/log/qubes/qubesdb.<vm>.log`) rate limiting.
  - `accept_new_client` (`175-178`): `exit(1)` on any `accept()` failure; only reachable by local dom0 Unix socket clients.
  - `add_client` (`100-104`): caps local clients at `MAX_CLIENTS` (256), preventing unbounded client growth.
  - `write_vchan_or_client` (`540`): ignores error return value when flushing `d->vchan_buffer`.
- **Found**:
  - **LEAD Q44-G-0057-01 (`db-daemon.c:541`)**: Unbounded `while (libvchan_data_ready(d->vchan))` drain loop allows any untrusted guest to starve local dom0 clients and `SIGTERM` indefinitely, and freeze dom0's single-threaded `qubesd` across all qubes via `qubes.FeaturesRequest` / `qubes.NotifyTools`.
  - **LEAD Q44-G-0057-02 (`db-daemon.c:729`)**: Unthrottled `init_vchan()` reconnect loops (`515, 532, 547`) allow any untrusted guest to exhaust dom0's global `xen_gntalloc` grant pool (default 1024 pages, ~340 reconnects x 3 pinned grant pages) for all qubes on the host and flood `/var/log/qubes/qubesdb.<vm>.log`.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories `06-LOW-DOS`, `17-INFO`, `18-MEDIUM`, `28-LOW-LOCAL`, `61-MEDIUM`, submissions `qubes-core-qubesdb#80, #84, #86, #88, #89`, issues `#7269, #11144, #11322`, and `qubes-core-vchan-xen#48`).
- **Found**:
  - `Q44-G-0057-01` (unbounded `while (libvchan_data_ready)` starvation -> `qubesd` freeze): **NEW** (not in `history.tsv` or tracker; distinct from `#11144` partial-frame busy-loop and `EXP-U7` `/features-request/` key count).
  - `Q44-G-0057-02` (unthrottled `init_vchan()` `xen_gntalloc` exhaustion from any qube): **NEW** (distinct from `ADV:61-MEDIUM` `qubes.GetDate`, which requires a compromised `clockvm` / `sys-net`).
  - `Q44-G-0057-03` (`init_vchan()` blocking vchan TOCTOU): **Already reported upstream as `QubesOS/qubes-issues#7269`**, dropped from `QubesOS/qubes-core-qubesdb#88` rev2 as untested, and **still unfixed** in `r44` and `r43` (with newly traced `libvchan_recv` TOCTOU, `SIGTERM` `EINTR` immunity, and `qubesd` freeze amplification).
  - `Q44-G-0057-04` (`libvchan_wait()` hang via `cli_live = 2` + `@releaseDomain` on Xen < 4.22): **NEW** (not in `history.tsv` or tracker; distinct from `qubes-core-vchan-xen#48` blocking-wrapper TOCTOU).
