# Bug-Class Audit Checklist: Q44-G-0041 (`r44`, `qubes-core-qrexec/libqrexec`)

Chunk scope (314 lines, 8 functions):
- `qubes-core-qrexec/libqrexec/txrx-vchan.c:1-78` (`ppoll_vchan`, `write_vchan_all`, `read_vchan_all`)
- `qubes-core-qrexec/libqrexec/unix-server.c:1-75` (`get_server_socket`, `do_accept`)
- `qubes-core-qrexec/libqrexec/vchan_timeout.c:1-69` (`qubes_wait_for_vchan_connection_with_timeout`)
- `qubes-core-qrexec/libqrexec/write-stdin.c:1-92` (`flush_client_data`, `write_stdin`)

All four files are built into `libqrexec-utils.so.4` (`libqrexec/Makefile:28`) and are byte-identical in `r43` and `r44`.

## a. C memory & integer safety

- `txrx-vchan.c:32-50` (`ppoll_vchan`): `assert(nfds >= 1)` guards `fds[0]` (`txrx-vchan.c:37`). `zero_timeout` is initialized `{ 0, 0 }`. No pointer arithmetic or integer overflow.
- `txrx-vchan.c:52-78` (`write_vchan_all`, `read_vchan_all`): `pos` and `size` are `size_t`, `ret` is `int`, pointer arithmetic `data+pos` uses GNU `void*` arithmetic (`-std=gnu11`). Verified all callers in `r44` bound `size <= 65536` (`remote.c:66,154`, `qrexec-daemon-common.c:326,334,352,356`, `qrexec-agent.c:923`), well below `INT_MAX`, so `ret` cannot overflow or wrap `pos`. Both functions check `ret < 0` rather than `ret <= 0` (unlike `qubes-gui-daemon/gui-common/txrx-vchan.c:62,97`); verified via `qubes-core-vchan-xen/vchan/{init.c,io.c}` and `/lib/x86_64-linux-gnu/libxenvchan.so.4.17` disassembly that all `r44` vchans run in blocking mode (`blocking = 1`, `libvchan_set_blocking` never called in `r44`), where `libvchan_read`/`libvchan_write` never return `0` for `size > 0`.
- `unix-server.c:32-61` (`get_server_socket`): `memset(&sockname, 0, sizeof(sockname))` zeroes struct padding (`unix-server.c:44`). `strncpy` + explicit `sockname.sun_path[sizeof sockname.sun_path - 1] = 0` (`unix-server.c:46-47`) prevents missing NUL termination, though paths >= 108 bytes would truncate after `unlink(socket_address)` unlinked the full path; verified no caller passes untrusted or >= 108-byte paths (`qrexec-daemon.c:194` uses `"qrexec.%d"` <= 18 bytes; `qrexec-agent.c:417` uses `"/var/run/qubes/qrexec-agent"`; `qrexec-fork-server.c:129` is intra-VM).
- `unix-server.c:63-75` (`do_accept`): `addrlen = sizeof(peer)` (`unsigned int` matches `socklen_t` on Linux x86_64); `peer` is unused after `accept()`.
- `vchan_timeout.c:8-69` (`qubes_wait_for_vchan_connection_with_timeout`): `end_tp.tv_sec += timeout` (`time_t` is 64-bit signed on x86_64 Linux; callers pass small constants 5, 60, 120 or dom0 CLI `-w`). Nanosecond borrow arithmetic at `vchan_timeout.c:29-37` handles `timeout_tp.tv_nsec < 0` and checks `timeout_tp.tv_sec < 0` cleanly; assertions guard `[0, BILLION_NANOSECONDS)`.
- `write-stdin.c:35-59` (`flush_client_data`): `len` and `ret` are signed `int`; `buffer_len(buffer)` is capped by `BUFFER_LIMIT` (50,000,000 in `buffer.c:28`) and in practice `<= 65536` (`remote.c:66`), so `write()` return fits in `int`. `ret == 0` is not checked (`write-stdin.c:46-55`), unlike `write_stdin:76`, though pipes/sockets do not return 0 for positive `len`.
- `write-stdin.c:65-92` (`write_stdin`): `len` and `written` are `int`; sole caller `remote.c:66,87,94` enforces `stdin_fd >= 0` and `1 <= hdr.len <= max_len <= 65536` and flushes `stdin_buf` empty before reading further vchan chunks (`remote.c:53-61`), capping `stdin_buf` to one chunk and preventing `buffer_append` integer overflow or `BUFFER_LIMIT` abort.

Result: Clean for memory corruption and integer overflow across all 8 functions.

## b. Shared memory & double-fetch

- `txrx-vchan.c:38,46` (`ppoll_vchan`): reads `libvchan_data_ready(ctrl)` from shared Xen vchan ring indices (`libxenvchan_data_ready` clamps out-of-range `in_prod - in_cons > (1 << order)` to `0`). A guest mutating ring indices concurrently can trigger an immediate zero-timeout `ppoll` or stall its own per-VM `qrexec-daemon` in `libvchan_recv()`, with no cross-qube effect. (The separate `libvchan` double-fetch TOCTOU in `qubes-core-vchan-xen/vchan/io.c` is outside this chunk.)
- `txrx-vchan.c:57,71` (`write_vchan_all`, `read_vchan_all`): delegate shared-ring access to `libvchan_write` / `libvchan_read`.
- `vchan_timeout.c:53-66` (`qubes_wait_for_vchan_connection_with_timeout`): for `is_server == true`, any event-channel wakeup (`fds.revents & POLLIN`) calls `libvchan_wait(conn)` without verifying `libvchan_is_open(conn) == VCHAN_CONNECTED` or checking `libvchan_wait`'s return value; a peer notifying evtchn without setting `cli_live = 1` proceeds to `handle_agent_handshake`/`handle_handshake`, gaining no extra capability over connecting normally and stalling the handshake. For `is_server == false`, XenStore watch triggers are processed by `libvchan_client_init_async_finish(conn, true)` without resetting `end_tp`.
- `unix-server.c`, `write-stdin.c`: no shared memory access.

Result: Clean within chunk scope.

## c. Path, filename & filesystem safety

- `unix-server.c:37,46-54` (`get_server_socket`): calls `unlink(socket_address)` then `bind()` on a `SOCK_STREAM | SOCK_CLOEXEC` Unix socket. Callers manage `umask` (`qrexec-daemon.c:191,206`, `qrexec-agent.c:416,418`). In `qrexec-daemon` (dom0), `chdir("/var/run/qubes")` occurs first (`qrexec-daemon.c:362`) and `socket_address` is `"qrexec.%d"` using the trusted dom0 `domid`. In `qrexec-agent` and `qrexec-fork-server`, paths are local VM paths (`"/var/run/qubes/qrexec-agent"`, `"/var/run/qubes/qrexec-server.%s.sock"`, or local CLI args). No cross-boundary attacker controls `socket_address` or can race `unlink`/`bind`.
- `txrx-vchan.c`, `vchan_timeout.c`, `write-stdin.c`: no filesystem operations.

Result: Clean.

## d. Protocol framing & escaping

- `txrx-vchan.c:52-78` (`write_vchan_all`, `read_vchan_all`): raw byte-loop helpers over vchan; framing and length checks belong to callers (`remote.c:64-72`, `qrexec-daemon-common.c:326-341`, `qrexec-agent.c:901-925`).
- `write-stdin.c:35-92`: writes opaque payload bytes already passed through `do_replace_chars()` when enabled (`remote.c:93`).
- `unix-server.c`, `vchan_timeout.c`: no protocol framing or escaping.

Result: Clean.

## e. Command & option injection (Shell/C/Python)

- Inspected all 314 lines of `txrx-vchan.c`, `unix-server.c`, `vchan_timeout.c`, and `write-stdin.c`. None invoke `exec*`, `system`, `popen`, shell interpreters, or parse command strings or environment variables.

Result: Clean (not applicable).

## f. Policy, authorization & state machine

- **LEAD `Q44-G-0041-01`** (`write-stdin.c:35-38`, `flush_client_data`): when `fd == -1`, `flush_client_data()` returns `0` (`WRITE_STDIN_OK`) without calling `buffer_free(buffer)`. Because `close_stdin()` in `process_io.c:180-198` sets `stdin_fd = -1` without freeing `stdin_buf`, any buffered bytes remain in `stdin_buf` permanently (`buffer_len(stdin_buf) > 0`). That permanently falsifies the disconnect-exit guard at `process_io.c:248` (`!libvchan_is_open(vchan) && !libvchan_data_ready(vchan) && !buffer_len(stdin_buf)`) and the zero-timeout condition at `process_io.c:297` (`!buffer_len(stdin_buf) && libvchan_data_ready(vchan) > 0`), trapping `qrexec_process_io()` in an indefinite 10-second `ppoll()` loop after a peer closes `data_vchan` without `MSG_DATA_EXIT_CODE`. See `FINDINGS.md` (already documented in tracker proof `QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies` as a `bug:low` reliability issue; still unfixed in `r43` and `r44`).
- `unix-server.c:69` (`do_accept`): calls `accept()` without `SOCK_CLOEXEC`. Verified `qrexec-daemon.c:1187` closes all FDs `>= 3` via `close_range(3, ~0U, 0)` before `exec` in forked children; `qrexec-agent.c` (`handle_new_process` and `wait_for_session_maybe`) inherits intra-VM trigger client FDs until `fix_fds()` (`exec.c:236`) or exit, which is intra-VM hygiene only and crosses no Qubes trust boundary.

Result: 1 lead (`Q44-G-0041-01`, duplicate of tracker `bug:low` reliability finding).

## g. Network & firewall

- Inspected all 4 files; no IP networking, netfilter/nftables rules, routing, DNS, or proxy logic exists in this chunk (local `AF_UNIX` sockets and Xen vchan only).

Result: Clean (not applicable).

## h. Error paths & resource exhaustion

- `write-stdin.c:35-38` (`flush_client_data`): Lead `Q44-G-0041-01` leaks up to 64 KiB in `stdin_buf` and keeps `qrexec-client` (dom0, until VM shutdown; also skipping `-k` DispVM kill at `qrexec-client.c:427`) or `qrexec-client-vm` (peer VM, indefinitely even after peer VM death) alive holding vchan grants and FDs.
- `write-stdin.c:47-51,80-87`: `write()` errors only check `errno != EAGAIN` and do not retry `EINTR`. Mitigated because `stdin_fd` is set `O_NONBLOCK` (`process_io.c:164`) and `SIGCHLD` is blocked outside `ppoll()` (`process_io.c:152-155`); `SIGUSR1` is only sent locally by the child service itself.
- `vchan_timeout.c:19,53-67`: `pollfd.events` includes `POLLHUP`, but only `fds.revents & POLLIN` is handled; if `POLLHUP`/`POLLERR`/`POLLNVAL` occurs without `POLLIN`, the loop spins until `timeout` expires (or indefinitely when `timeout <= 0`). Not triggerable across a trust boundary because `wait_fd` is `/dev/xen/evtchn`, `epoll_fd`, or local `xenstored` socket.
- `unix-server.c:55,70-73`: `listen(s, 5)` uses a small backlog, and `do_accept()` calls `exit(1)` on `fd == -1` (contradicting `qrexec-agent.c:939`'s `if (client_fd < 0) return;`). Not triggerable across a trust boundary because neither listening Unix socket accepts cross-qube connections, and `qrexec-daemon.c:521` already exits at `fd >= MAX_CLIENTS` (256) well below `RLIMIT_NOFILE`.
- `txrx-vchan.c:32-78`: monotonic/bounded loops on blocking vchans; dom0 vchan has `@releaseDomain` death watch in `qubes-core-vchan-xen/vchan/io.c:98`.

Result: 1 lead (`Q44-G-0041-01`) plus minor non-security robustness notes above.

## i. Historical QSB & duplicate check

- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,patches,proofs,docs}` for `qubes-core-qrexec`, `libqrexec`, `txrx-vchan`, `unix-server`, `vchan_timeout`, `write-stdin`, `flush_client_data`, `write_stdin`, `ppoll_vchan`, `read_vchan_all`, `write_vchan_all`, `get_server_socket`, `do_accept`, and `stdin_buf`.
- Historical QSBs touching `qubes-core-qrexec` (`QSB-014`, `QSB-038`, `QSB-066`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-104`, `QSB-118`, `QSB-119`, `QSB-120`) do not involve these four files or leave sibling variants here.
- Prior tracker proof `ref/tracker/proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies` documents the exact hang in Lead `Q44-G-0041-01` (fixing it by adding `buffer_free(stdin_buf)` in `close_stdin()` in `libqrexec/process_io.c`; unfixed in `r43` and `r44` and held as `bug:low`).
- Prior tracker proof `ref/tracker/proofs/QubesOS__qubes-core-qrexec__261-v3` references `read_vchan_all`/`write_vchan_all` as existing chunked-transfer helpers (the >4 KiB failure was in `qrexec-daemon.c`'s `libvchan_recv` call, not in `txrx-vchan.c`).
- Prior tracker proof `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou` is in `qubes-core-vchan-xen/vchan/io.c`, outside this chunk.
