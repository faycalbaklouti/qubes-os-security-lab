# Chunk X44-0247 Bug-Class Checklist

Chunk: `X44-0247` | Tree: `r44` | Class: `G` | File: `tools/vchan/vchan-socket-proxy.c:1-582` (10 functions)

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked global buffers `inbuf[BUFSIZE]` and `outbuf[BUFSIZE]` (`BUFSIZE = 8192`) and signed counters `int insiz` and `int outsiz` (lines 89-93) across all functions.
- Checked `vchan_wr()` (lines 103-119) and `socket_wr()` (lines 121-133): `insiz` and `outsiz` are passed as `size_t` to `libxenvchan_write()` / `write()`, decremented by `ret`, and passed to `memmove()`. Both require callers to preserve `0 <= insiz <= BUFSIZE` and `0 <= outsiz <= BUFSIZE`, and rely on `libxenvchan_write()` capping `ret <= insiz` (verified in `tools/libs/vchan/io.c:254-282` and `tools/libs/vchan/init.c:155-158`, where `order` is bounded to `[10, 20]`).
- Checked `connect_socket()` (lines 151-185) and `listen_socket()` (lines 187-224): `strlen(path_or_fd) >= sizeof(addr.sun_path)` (lines 162, 197) bounds-checks `strcpy(addr.sun_path, path_or_fd)` (lines 175, 211). Also inspected `strtoll(path_or_fd, &endptr, 0)` narrowing to `int fd` (lines 156, 192): empty string `""` parses as fd `0` and negative or `>= FD_SETSIZE` values are not rejected (dom0 CLI argument only); lines 163 and 198 pass `size_t` to `%zd`.
- Checked `discard_buffers()` (lines 280-292): `libxenvchan_read(ctrl, inbuf, BUFSIZE)` uses fixed size `BUFSIZE`, but `while (libxenvchan_data_ready(ctrl))` (line 286) has no upper bound on bytes drained or loop iterations while driven by stubdom-controlled shared ring indexes (`rd_prod`, `rd_cons`).
- Checked `data_loop()` (lines 294-407):
  - Lines 345-366: when `read(state->input_fd, inbuf + insiz, BUFSIZE - insiz)` returns `-1` with `errno == EAGAIN`, execution skips line 346 (`errno != EAGAIN`), passes `-1` as precision to `fprintf(..., "%.*s", ret, ...)` (line 349, unbounded string read if `verbose`), and executes `if (ret) insiz += ret;` (lines 364-365), driving `insiz` to `-1` and passing `(size_t)-1` to `libxenvchan_write()` and `memmove()` in `vchan_wr()`.
  - Lines 370-404: `BUFSIZE - outsiz` is positive under `outsiz < BUFSIZE`; `memrchr()` with `ret == 0` returns `NULL`; for `ret > 0`, `reconnect_found == outbuf + outsiz` ensures `ret - 1 >= 0`, and `newsiz = outbuf + outsiz + ret - reconnect_found - 1` stays in `[0, ret - 1]` so both `memmove()` calls (lines 383, 391) stay within `outbuf[BUFSIZE]`.
  - Lines 309-322, 344, 368: `FD_SET` does not check `fd < FD_SETSIZE` (in dom0 `libxl`, open fds stay `< 10` because `libxl__exec` closes extra fds and no fd leaks occur per connection); `FD_ISSET` at lines 344 and 368 omits `!= -1` checks (not reached with `-1` because every code path setting `-1` executes `break` or `return`, and `main()` exits if `accept()` or `connect_socket()` returns `-1`).
- Checked `main()` (lines 423-582): `getopt_long()` optstring `"m:vs:"` (line 437) omits `r:` despite `usage()` line 58 and `options[]` line 419; `reconnect_marker_value = atoi(optarg)` (line 457) accepts non-numeric strings as `0` and wraps overflowing values (both dom0 CLI only).
- Leads produced: `X44-0247-01`, `X44-0247-05`.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked all array accesses in `tools/vchan/vchan-socket-proxy.c:1-582`: `argv[0]` (line 85), `inbuf + insiz` / `inbuf + ret` (lines 117, 345, 349), `outbuf + outsiz` / `outbuf + ret` (lines 131, 371, 376, 379-383), `argv[optind..optind+2]` (lines 472-474), `socket_path[0]` (line 532), `marker_buf[]` (line 553).
- Userspace dom0 helper process, not hypervisor kernel code; no guest-controlled table or array index lookups exist in this file.
- Leads produced: none.

## c. Guest memory read twice (double fetch) or unchecked guest copy handles
- Userspace process (`copy_from_guest` / `guest_handle_okay` do not apply); cross-domain shared memory is accessed through `libxenvchan` (`ctrl->ring` and ring data buffers mapped from the stub domain).
- Checked every pair of consecutive `libxenvchan` calls that inspect stubdom-shared ring state (`srv_live`, `rd_prod`, `rd_cons`, `wr_prod`, `wr_cons`):
  - `discard_buffers()` lines 286-287: `libxenvchan_data_ready(ctrl)` reads `rd_prod`/`rd_cons`, then `libxenvchan_read(ctrl, inbuf, BUFSIZE)` re-reads `rd_prod`/`rd_cons` and `srv_live`.
  - `data_loop()` lines 370-374: `libxenvchan_data_ready(state->ctrl)` reads `rd_prod`/`rd_cons`, then `libxenvchan_read()` re-reads them and `srv_live`.
  - `data_loop()` lines 329 and 341: `libxenvchan_is_open(state->ctrl)` reads `srv_live`, then `vchan_wr()` -> `libxenvchan_write()` re-reads `srv_live`.
- Checked consequences of the stubdom mutating shared fields between those checks: if `ctrl->blocking == 1` (uninitialized), `libxenvchan_read()` blocks in `libxenvchan_wait()`; if `ctrl->blocking == 0` and stubdom clears `rd_prod = rd_cons` and `srv_live = 0`, `libxenvchan_read()` / `libxenvchan_write()` returns `-1` and triggers `exit(1)` (lines 111, 289, 374).
- Leads produced: `X44-0247-01`, `X44-0247-04`, `X44-0247-06`.

## d. Locking, RCU, races with vCPU or domain teardown, use after free
- Single-threaded userspace process; no locks or RCU.
- Checked domain teardown handling in `connect_vchan()` (lines 246-269): watches both `path` and `@releaseDomain`, frees `watch_ret` on every iteration (line 257), and breaks on `xc_domain_getinfo_single()` returning `ESRCH` or `XEN_DOMINF_dying` (lines 262-268). Note: while the stubdom stays alive and keeps `libxenvchan_client_init()` failing, `connect_vchan()` does not monitor `state.input_fd` for `libxl` disconnect and has no timeout.
- Checked connection teardown paths in `data_loop()` (lines 329-340, 350-363, 394-398) and `main()` (lines 567-580):
  - `data_loop()` lines 353-356 call `libxenvchan_wait(state->ctrl)` unconditionally after `vchan_wr(state->ctrl)` on UNIX socket EOF, even after `insiz` has already become `0`, stalling teardown of `state->input_fd` indefinitely unless the stubdom sends an event-channel notification.
  - `data_loop()` lines 334-337 and 394-397 and `main()` lines 572-575 call `close(state->output_fd)` followed by `close(state->input_fd)` without checking `state->input_fd == state->output_fd`, performing a redundant `close()` (`EBADF` in this single-threaded process; no cross-thread fd-reuse race).
  - Checked `libxenvchan_close(state.ctrl)` (lines 567, 577): `state.ctrl` is set to `NULL` immediately at line 568, preventing double-free in `main()` cleanup.
- Leads produced: `X44-0247-02`, `X44-0247-03`.

## e. Reference counts and resource leaks on every error path
- Checked every allocated handle and file descriptor across all 10 functions:
  - `connect_socket()` (lines 168-180): closes `fd` on `connect()` failure.
  - `listen_socket()` (lines 204-221): closes `fd` on `bind()` and `listen()` failures (does not `unlink(path_or_fd)` on `listen()` failure or exit; `libxl__qmp_cleanup()` unlinks on domain destroy).
  - `connect_vchan()` (lines 235-276): frees `watch_ret` every loop iteration (line 257), closes `xc` and `xs` on all paths (lines 272-275).
  - `main()` (lines 476-581): `xs_write()` failure at lines 503-506 omits `xs_close(xs)` immediately before `return 1` (process exits). Across `for (;;)` client iterations, `data_loop()` closes accepted `input_fd`/`output_fd` on all return paths and `main()` calls `libxenvchan_close(state.ctrl)` (line 567).
  - `exit(1)` paths (lines 111, 128, 289, 325, 347, 374) and `SIGPIPE` terminate the process directly (OS reclaims fds/mappings, though `socket_path` remains on disk until domain destroy).
- Leads produced: none (no persistent handle or memory leak across live iterations).

## f. Error paths that leave state half-updated
- Checked global state (`insiz`, `outsiz`, `inbuf`, `outbuf`), `struct vchan_proxy_state`, and `state.ctrl->blocking` across all error and reconnect transitions:
  - `main()` lines 477 and 546 and `connect_vchan()` line 258 never initialize `state.ctrl->blocking = 0`, leaving an uninitialized bitfield from `malloc()` in `tools/libs/vchan/init.c:338,416` (reusable from the preceding `free(watch_ret)` in `connect_vchan()` line 257).
  - `data_loop()` lines 377-399 interpret `reconnect_marker_value` even when `is_server == 0` (dom0 client mode with `--reconnect-marker=1` from `libxl_dm.c:2425`), closing `output_fd`/`input_fd` while keeping trailing stubdom bytes in global `outbuf`/`outsiz` and leaving `insiz` untouched; `main()` (lines 561-569) never resets `insiz` or `outsiz` before accepting the next `libxl` connection.
  - `data_loop()` lines 350-363 (normal UNIX socket EOF) also return without resetting `outsiz`, leaving unread stubdom bytes in `outbuf` for the next `libxl` connection.
  - `main()` lines 552-560: when `libxenvchan_write(state.ctrl, marker_buf, 1) != 1` (ring full or `srv_live == 0`), `main()` executes `break` out of the outer daemon loop with `ret` still `0`, exiting the persistent proxy cleanly-looking (`exit 0`) instead of recovering.
  - `main()` never ignores `SIGPIPE`, and `socket_wr()` (lines 126-128), `vchan_wr()` (lines 109-112), `discard_buffers()` (lines 287-290), and `data_loop()` (lines 323-326, 373-374) terminate the entire persistent daemon via `SIGPIPE` or `exit(1)` on peer disconnect / `EPIPE` / `EINTR`.
- Leads produced: `X44-0247-03`, `X44-0247-04`, `X44-0247-06`, `X44-0247-07`.

## g. Hypercall continuations, preemption, and unbounded work without preemption
- Userspace process (no hypercall continuations).
- Checked every loop for unbounded CPU consumption or indefinite blocking controlled by the untrusted stub domain:
  - `discard_buffers()` lines 286-291: `while (libxenvchan_data_ready(ctrl))` loops unboundedly while stubdom feeds data or advances `rd_prod`, burning 100% of a dom0 CPU core indefinitely even after `libxl`'s UNIX socket has been closed.
  - `data_loop()` lines 332-333: `while (outsiz) socket_wr(state->output_fd);` busy-spins on `O_NONBLOCK` `output_fd` returning `EAGAIN` after stubdom clears `srv_live = 0` with a full UNIX socket send buffer.
  - `data_loop()` lines 353-356: `while (insiz) { vchan_wr(state->ctrl); libxenvchan_wait(state->ctrl); }` hangs permanently if stubdom sends no event-channel notification (even after `insiz` becomes `0`) or spins at 100% CPU if stubdom keeps the write ring full and signals the event channel continuously.
  - `data_loop()` lines 370-404: bounded by `outsiz < BUFSIZE` once the UNIX socket send buffer fills (`EAGAIN`), so a slow reader stops draining vchan.
  - `connect_vchan()` lines 255-269: loops calling `libxenvchan_client_init()` and `xc_domain_getinfo_single()` on every stubdom XenStore write under `path` without timeout or backoff (bounded only by xenstored guest watch/write rate and domain death).
  - `main()` lines 515-516 (server mode, not reached in dom0): `while (libxenvchan_is_open(state.ctrl) != 1) libxenvchan_wait(state.ctrl);` ignores negative `libxenvchan_wait()` return.
- Leads produced: `X44-0247-01`, `X44-0247-02`, `X44-0247-06`.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- Checked entire file (`tools/vchan/vchan-socket-proxy.c:1-582`): no `assert()`, `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` macros are used.
- Fatal termination calls in the file are `exit(1)` at lines 86, 111, 128, 289, 325, 347, 374, 480 (peer-reachable ones covered under `X44-0247-01` and `X44-0247-06`).
- Leads produced: `X44-0247-01`, `X44-0247-06`.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Checked every path writing to the stubdom vchan (`vchan_wr()` line 108, `main()` line 555):
  - `main()` line 553 initializes `const char marker_buf[] = { reconnect_marker_value };` completely (1 byte).
  - `vchan_wr()` line 108 writes `inbuf[0..insiz-1]` populated by `read(state->input_fd, ...)`: under `X44-0247-05` (`EAGAIN` -> `insiz == -1`), `libxenvchan_write(ctrl, inbuf, (size_t)-1)` copies up to `wr_ring_size` bytes past `inbuf[8192]` from dom0 process BSS/memory to the vchan ring. Under `X44-0247-03` (reconnect marker in client mode), stale `inbuf[0..insiz-1]` from an aborted `libxl` session is retained into the next session.
  - `connect_socket()` (line 154) and `listen_socket()` (line 190) leave trailing bytes of `struct sockaddr_un addr.sun_path` after the NUL byte uninitialized when calling `connect()`/`bind()`, which goes only to the local dom0 kernel and not to any guest.
- Leads produced: `X44-0247-03`, `X44-0247-05`.

## j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs
- Userspace 64-bit dom0 binary (`tools/vchan/vchan-socket-proxy`).
- Checked Qubes domain-type reachability in `tools/libs/light/libxl_dm.c:2380-2452`: `spawn_qmp_proxy()` runs only when `libxl__stubdomain_is_linux(&guest_config->b_info)` is true, i.e., for HVM qubes with a PV64 Linux stub domain (under Qubes defaults: `sys-net`, `sys-usb`, and any HVM qube). PVH AppVMs have no stub domain and do not run `vchan-socket-proxy`.
- Leads produced: none specific to compat translation (all leads apply to HVM Linux stubdomains).

## k. XSM checks for stub domains or driver domains
- Userspace dom0 toolstack helper running as root in dom0; no hypervisor `xsm_*` checks live in this file. `connect_vchan()` calls `xc_domain_getinfo_single()` (line 262) from dom0, which is trusted.
- Leads produced: none.

## l. Chunk's own XSA history
- Checked `xsa-history.tsv`: no XSA directly touched `tools/vchan/vchan-socket-proxy.c`; companion library `tools/libs/vchan/io.c` has `XSA-86` (`2efcb0193bf3`, missing bounds checks on shared ring indexes) and `XSA-155` (`7d66a4ba695a`, double-fetch of shared ring indexes).
- Audited `vchan-socket-proxy.c` specifically for the same bug class (trusting peer-controlled shared ring state across repeated checks and looping without bounds on peer-controlled ring counters): found unbounded peer-controlled drain loop in `discard_buffers()` (`X44-0247-01`), double-checked `libxenvchan_data_ready()` -> `libxenvchan_read()` and `libxenvchan_is_open()` -> `vchan_wr()` races (`X44-0247-01`, `X44-0247-04`, `X44-0247-06`), and unguarded in-band control byte parsing on untrusted stubdom data (`X44-0247-03`).
- Leads produced: `X44-0247-01`, `X44-0247-03`, `X44-0247-04`, `X44-0247-06`.
