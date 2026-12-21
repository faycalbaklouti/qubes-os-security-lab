# Bug-Class Checklist — Chunk X43-0082 (`tools/vchan/vchan-socket-proxy.c:1-582`, tree `r43`)

## Scope and Reachability Check (`scope.tsv`)

`scope.tsv` marks `tools/vchan/vchan-socket-proxy.c` as class `G` with reachability note:
> `libxenvchan and vchan-socket-proxy: libxl relays the stub domain's QMP socket through them; ring indexes and data live in memory the stub domain shares`

Code verification against `r43`:
- Confirmed for HVM qubes using a PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:187-200`, `linux-stubdom` defaults to `True`; `tools/libs/light/libxl_dm.c:2624,2636-2695`). Dom0 `libxl` spawns one `vchan-socket-proxy` per HVM guest with fixed arguments `--state-path=<xspath> --reconnect-marker=1 <dm_domid> /local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan <qmp_socket_path>` (`libxl_dm.c:2666-2672`).
- Refinement of the `scope.tsv` note: under Qubes defaults, dom0 runs `vchan-socket-proxy` exclusively in **client** mode (`is_server == 0`) with `--reconnect-marker=1`. Server mode (`--mode=server`, `connect_socket()`, `main:476-481,513-533`) runs inside the untrusted Linux stub domain (`qubes-vmm-xen-stubdom-linux/rootfs/init:212`), not in dom0. PVH AppVMs have no QEMU device model or stub domain and do not spawn `vchan-socket-proxy`.
- The untrusted stub domain (`dm_domid`) directly controls both the XenStore subtree `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` (its keys and watch events) and the shared vchan ring page (`srv_live`, `left_order`, `right_order`, `grants[]`, `left`/`right` `prod`/`cons`, notify bits, and payload bytes).

---

## Bug-Class Pass (a–l)

### a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked buffer declarations and length tracking across `vchan-socket-proxy.c:89-93` (`inbuf[8192]`, `outbuf[8192]`, `int insiz`, `int outsiz`), `vchan_wr:103-119`, `socket_wr:121-133`, `connect_socket:151-185`, `listen_socket:187-224`, `discard_buffers:280-292`, `data_loop:294-407`, and `main:423-582`.
- `data_loop:345-349,364-366`: `read()` returns `-1` on `EAGAIN`; line 346 (`if (ret < 0 && errno != EAGAIN)`) lets `ret == -1` fall through to line 364 (`if (ret) insiz += ret`), decrementing `insiz` to `-1` when `insiz == 0`. `vchan_wr:108` then converts negative `int insiz` to `size_t` (`SIZE_MAX`) in `libxenvchan_write(ctrl, inbuf, insiz)` and subsequently calls `memmove(inbuf, inbuf + ret, insiz)` with a negative length (or next `read()` writes at `inbuf - 1` with length `8193`). With `-v`, line 349 passes negative precision `-1` to `%.*s`.
- `data_loop:370-404`: `BUFSIZE - outsiz` stays in `[1, 8192]` because `outsiz < BUFSIZE` is checked at line 370; `memrchr` pointer arithmetic at lines 378-392 (`ret - 1` when `reconnect_found == outbuf + outsiz`, `newsiz = outbuf + outsiz + ret - reconnect_found - 1`) stays within `outbuf[0..8191]`. However, the `while (libxenvchan_data_ready(state->ctrl) && outsiz < BUFSIZE)` loop has no iteration or byte upper bound per `select()` cycle.
- `discard_buffers:286-291`: `while (libxenvchan_data_ready(ctrl))` has no upper bound on iterations or bytes drained, reading stubdom-controlled shared ring indexes `rd_prod`/`rd_cons`.
- `data_loop:332-333`: `while (outsiz) socket_wr(state->output_fd);` has no iteration bound or `select()` wait on an `O_NONBLOCK` fd.
- `connect_vchan:255-269`: `while ((watch_ret = xs_read_watch(xs, &watch_num)))` has no timeout, iteration cap, or rate limit against stubdom XenStore writes.
- `connect_socket:162-175` and `listen_socket:197-211`: `strlen(path_or_fd) >= sizeof(addr.sun_path)` properly guards `strcpy(addr.sun_path, path_or_fd)` against off-by-one overflow. Minor trusted-CLI issues noted: empty string `""` passes `*endptr == '\0'` at lines 157 and 193 and is treated as fd `0`; `strtoll()` truncates to `int`; `%zd` prints `size_t` at lines 163 and 198; `atoi()` at line 457 parses non-numeric strings as `0` and `getopt_long` optstring `"m:vs:"` at line 437 omits `r:`.
- `data_loop:309-321,344,368`: no `fd < FD_SETSIZE` range check before `FD_SET`, and `FD_ISSET(state->input_fd, &rfds)` / `FD_ISSET(state->output_fd, &wfds)` omit `!= -1` guards (checked all entry/exit paths: `main` ensures fds `>= 0` before calling `data_loop`, and all `-1` assignments inside `data_loop` immediately `break` or `return 0`; no fd leaks in the loop).
- Leads produced: `X43-0082-01`, `X43-0082-05`, `X43-0082-06`, `X43-0082-08`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all indexing and pointer offset sites (`inbuf + insiz`, `inbuf + ret`, `outbuf + outsiz`, `outbuf + ret`, `reconnect_found + 1`, `argv[optind]`) across lines 1-582.
- `vchan-socket-proxy` is a dom0 userspace tool; neither `tools/vchan/` nor `tools/libs/vchan/` uses `array_index_nospec()` or `evaluate_nospec()`, and no stubdom-supplied value directly indexes an array (the `insiz == -1` underflow in `data_loop:364-365` is an arithmetic/signedness bug tracked under class a).
- Leads produced: none.

### c. Guest memory read twice (double fetch), or used after a check without a private copy; `copy_from_guest` / `guest_handle_okay`
- Userspace tool without hypervisor `copy_from_guest`/`guest_handle_okay`, but it repeatedly checks and re-reads stubdom-writable shared vchan ring fields (`ctrl->ring->srv_live`, `ctrl->read.shr->prod`, `ctrl->read.shr->cons`, `ctrl->write.shr->prod`, `ctrl->write.shr->cons`) across consecutive `libxenvchan_*` calls:
  - `data_loop:329` (`libxenvchan_is_open`) -> `data_loop:341` (`vchan_wr` -> `libxenvchan_write` re-reading `srv_live`); also `vchan_wr` at lines 354 and 366 without prior `is_open` check.
  - `data_loop:370` (`libxenvchan_data_ready` reading `rd_prod - rd_cons`) -> `data_loop:371` (`libxenvchan_read` re-reading `rd_prod - rd_cons` and `srv_live`), where a stubdom race yields `ret == 0` (clearing `just_connected` at line 403 or blocking if `ctrl->blocking == 1`) or `ret == -1` (`exit(1)` at line 374).
  - `discard_buffers:286` (`libxenvchan_data_ready`) -> `discard_buffers:287` (`libxenvchan_read`), invoked from `data_loop:338` specifically after `!libxenvchan_is_open(state->ctrl)` is already true; if the stubdom drops `rd_prod - rd_cons` to `0` (or `> rd_ring_size`) between lines 286 and 287, `libxenvchan_read` sees `!libxenvchan_is_open` and returns `-1`, triggering `exit(1)` at line 289.
  - `main:546` (`connect_vchan` succeeds) -> `main:555` (`libxenvchan_write` of 1-byte reconnect marker reading `srv_live` and `wr_prod`/`wr_cons`), exiting `main()` on `!= 1` or blocking if `ctrl->blocking == 1`.
- Leads produced: `X43-0082-01`, `X43-0082-04`, `X43-0082-06`, `X43-0082-07`.

### d. Locking, races with vCPU or domain teardown, use-after-free
- Single-threaded userspace process; no mutexes, spinlocks, or RCU.
- Checked `state.ctrl` lifetime across `main:477,546,567-568,576-577`: `state.ctrl` is set to `NULL` immediately after `libxenvchan_close(state.ctrl)` at line 568 and checked non-NULL before closing at exit (line 576); no use-after-free.
- Checked domain-teardown race in `connect_vchan:246-269`: `xs_watch()` delivers an immediate initial watch event, so even if `domid` dies before `xs_watch("@releaseDomain")` completes, `xs_read_watch()` wakes, `libxenvchan_client_init()` returns `NULL`, and `xc_domain_getinfo_single()` catches `ESRCH` or `XEN_DOMINF_dying` and breaks. However, if `domid` stays alive and omits `ring-ref`, `connect_vchan()` waits forever without checking whether the accepted dom0 UNIX socket closed.
- Checked heap reuse / uninitialized state at `connect_vchan:257-258` and `main:477,546`: `libxenvchan_client_init()` (`tools/libs/vchan/init.c:416-429`) and `libxenvchan_server_init()` (`init.c:338-346`) allocate `struct libxenvchan` (88 bytes) with `malloc()` without initializing `ctrl->blocking`, and `vchan-socket-proxy.c` never sets `state.ctrl->blocking = 0`. In `connect_vchan:257`, `free(watch_ret)` frees a glibc `0x60` tcache chunk (`tools/libs/store/xs.c:1130-1138`) directly reused by `malloc(sizeof(struct libxenvchan))` at `init.c:416`, with byte offset 28 holding `'n'` (`0x6e`, bit 2 = `1`), setting `ctrl->blocking = 1`.
- Checked descriptor close paths: `data_loop:334-337`, `data_loop:394-397`, and `main:572-575` call `close(output_fd)` followed by `close(input_fd)` without checking `input_fd == output_fd` (unlike `data_loop:358`), causing a double `close()` (`EBADF` in this single-threaded process).
- Leads produced: `X43-0082-04`, `X43-0082-08`.

### e. Reference counts, handle/fd/grant leaks and underflows on every error path
- Checked every XenStore handle (`xs`), libxc handle (`xc`), `libxenvchan` handle (`state.ctrl`), and socket fd across `connect_socket:168-184`, `listen_socket:204-223`, `connect_vchan:235-276`, `data_loop:327-406`, and `main:476-581`.
- `connect_vchan`: frees `watch_ret` on every loop iteration (line 257) and closes `xc` and `xs` on `out:` (lines 272-275).
- `connect_socket` / `listen_socket`: closes `fd` on `connect()`/`bind()`/`listen()` errors (lines 178, 214, 219); note `listen()` failure at line 217 leaves the bound UNIX socket path on disk.
- `main`: closes `state.ctrl` via `libxenvchan_close()` after every client-mode `data_loop()` (line 567) and on exit (line 577); `data_loop()` closes the accepted/connected socket on all three return/break paths (`334-337`, `357-360`, `394-397`), with the double-close bug noted in class d.
- Error exits via `exit(1)` (`111`, `128`, `289`, `325`, `347`, `374`) bypass `main`'s cleanup and leave the UNIX socket path on disk while terminating the proxy daemon (OS reclaims fds/mappings on process exit).
- Leads produced: `X43-0082-06`, `X43-0082-07`.

### f. Error paths that leave state half-updated
- Checked all error and disconnect paths across `vchan_wr`, `socket_wr`, `discard_buffers`, `data_loop`, and `main`.
- `data_loop:377-400` and `main:534-569`: Qubes patch 609 parses `reconnect_marker_value` in `data_loop()` regardless of `is_server` (despite `usage:58` specifying `send(client)/expect(server)`). On hitting `reconnect_found`, lines 391-398 copy trailing bytes into `outbuf`, set `outsiz = newsiz`, leave `insiz` untouched, close the UNIX socket, and return `0`; `main()` closes `state.ctrl` and accepts the next QMP client without resetting `outsiz` or `insiz`, bleeding leftover `outbuf`/`inbuf` bytes into the next QMP session. Similarly, on normal socket EOF (`data_loop:350-363`), `outsiz` is not cleared before returning to `main()`.
- `data_loop:371-403`: when `libxenvchan_read()` returns `0` on a shared-ring race, line 403 still sets `just_connected = false`, preventing initial reconnect-marker stripping on the actual first byte.
- `data_loop:345-366`: `read()` returning `-1` with `errno == EAGAIN` leaves `insiz` decremented by `1` (`-1`).
- `vchan_wr:109-112`, `socket_wr:126-128`, `discard_buffers:287-290`, `data_loop:323-325,346-347,373-374`, `main:539-542,555-559`: transient or peer-induced errors (`EPIPE`, `ECONNRESET`, `EINTR`, `libxenvchan_write`/`read` failure, `SIGPIPE`) terminate the persistent multi-connection proxy daemon instead of recovering or closing only the active connection.
- Leads produced: `X43-0082-03`, `X43-0082-05`, `X43-0082-06`, `X43-0082-07`.

### g. Hypercall continuations and preemption; unbounded work without preemption
- Userspace dom0 proxy (no hypercall continuations); checked every loop and blocking wait reachable by the stub domain for unbounded CPU spins or indefinite hangs:
  - `discard_buffers:286-291`: unbounded `while (libxenvchan_data_ready(ctrl))` loop on shared ring indexes `rd_prod`/`rd_cons` -> 100%-CPU livelock plus continuous `xenevtchn_notify` hypercalls.
  - `data_loop:332-333`: `while (outsiz) socket_wr(state->output_fd);` on an `O_NONBLOCK` socket -> 100%-CPU `EAGAIN` busy-spin.
  - `data_loop:353-356`: `while (insiz) { vchan_wr(state->ctrl); libxenvchan_wait(state->ctrl); }` -> unconditionally blocks in `libxenvchan_wait()` even after `vchan_wr()` drains `insiz` to `0`, and blocks indefinitely if stubdom stops consuming the write ring.
  - `data_loop:370-404`: `while (libxenvchan_data_ready(state->ctrl) && outsiz < BUFSIZE)` -> unbounded loop starving `select()`, `input_fd`, and `!libxenvchan_is_open` handling.
  - `connect_vchan:255-269`: blocking `xs_read_watch()` loop with no timeout, no client-socket close check, and no backoff on stubdom XenStore writes under `path` (repeating `libxenvchan_client_init()` and `xc_domain_getinfo_single()`).
  - `main:515-516` (server mode, inside stubdom): `while (libxenvchan_is_open(state.ctrl) != 1) libxenvchan_wait(state.ctrl);` ignores `libxenvchan_wait()` return value `-1`.
  - `main:555`, `vchan_wr:108`, `data_loop:371`, `discard_buffers:287`: indefinite blocking wait inside `libxenvchan_write()`/`libxenvchan_read()` when uninitialized `ctrl->blocking == 1`.
- Leads produced: `X43-0082-01`, `X43-0082-02`, `X43-0082-04`, `X43-0082-06`, `X43-0082-08`.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- No `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, or `assert()` calls exist in `tools/vchan/vchan-socket-proxy.c`.
- Checked all userspace process-termination paths reachable by the untrusted stub domain: `vchan_wr:111` (`exit(1)`), `socket_wr:126` (unhandled `SIGPIPE` with `SIG_DFL` from `libxl_exec.c:89`), `socket_wr:128` (`exit(1)`), `discard_buffers:289` (`exit(1)`), `data_loop:374` (`exit(1)`), and `main:558` (`break;` exiting daemon loop with `ret = 0`).
- Leads produced: `X43-0082-01`, `X43-0082-06`, `X43-0082-07`.

### i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked every write into the vchan shared ring: `vchan_wr:108` (`libxenvchan_write(ctrl, inbuf, insiz)`) and `main:553-555` (`const char marker_buf[] = { reconnect_marker_value }; libxenvchan_write(state.ctrl, marker_buf, 1)`).
- On normal paths (`0 <= insiz <= BUFSIZE`), only bytes read from `state->input_fd` or the 1-byte `marker_buf` are written.
- When `data_loop:345-365` hits `read()` `EAGAIN` with `insiz == 0`, `insiz` becomes `-1` and `vchan_wr:108` calls `libxenvchan_write(ctrl, inbuf, SIZE_MAX)`, copying up to `wr_ring_size` (up to 1 MiB, chosen by stubdom `left_order`) of out-of-bounds dom0 BSS/data memory following `inbuf[8192]` into the stubdom's shared vchan ring.
- On cross-session reconnect-marker exit (`data_loop:391-398` + `main:561-569`), leftover `inbuf` bytes from session 1 (`insiz > 0`) are not cleared before session 2 (same peer stubdom).
- Leads produced: `X43-0082-03`, `X43-0082-05`.

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- 64-bit x86_64 userspace binary in dom0; no 32-bit hypercall compat paths or multi-vCPU state.
- Checked Qubes domain-type matrix:
  - PVH AppVMs: no QEMU/stubdom, `vchan-socket-proxy` is not spawned.
  - HVM qubes (including `sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs): `libxl` spawns dom0 `vchan-socket-proxy` in client mode with `--reconnect-marker=1` against the PV64 Linux stub domain (`qubes-core-admin/templates/libvirt/xen.xml:187-200`, `libxl_dm.c:2624,2666-2672`).
- Leads produced: none (reachability context applies to `X43-0082-01` through `X43-0082-08`).

### k. XSM checks
- Userspace dom0 tool running as root; no Xen hypervisor `xsm_*` hooks reside in this file. Dom0 executes `xs_open`, `xs_watch`, `xs_write`, and `xc_domain_getinfo_single` (`XEN_DOMCTL_getdomaininfo` in `xen/common/domctl.c:379-384`, which checks `xsm_getdomaininfo(XSM_XS_PRIV, d)` for dom0 and does not acquire `domctl_lock`).
- Leads produced: none.

### l. Chunk's own XSA history
- `xsa-history.tsv` records no XSAs directly against `tools/vchan/vchan-socket-proxy.c`.
- Closely related `tools/libs/vchan/io.c` has `XSA-86` (`2efcb0193bf3`) and `XSA-155` (`7d66a4ba695a`), both involving unsafe assumptions and double fetches over untrusted shared vchan ring indexes (`prod`/`cons`).
- Re-checked `vchan-socket-proxy.c` specifically for that bug class (unbounded loops and check-then-use TOCTOU over shared ring state `prod`/`cons`/`srv_live`): found the exact pattern in `discard_buffers:286-291`, `data_loop:329->341`, `data_loop:370-374`, and `main:555`, as well as uninitialized `ctrl->blocking` (`connect_vchan:257-258`, `main:546`) interacting directly with `io.c`'s blocking loops.
- Leads produced: `X43-0082-01`, `X43-0082-04`, `X43-0082-06`, `X43-0082-07`.
