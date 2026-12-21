# Chunk X44-0247 Findings (`tools/vchan/vchan-socket-proxy.c`)

Scope note check (`scope.tsv`): `scope.tsv` lists `tools/vchan/vchan-socket-proxy.c` as class `G` with note "libxenvchan and vchan-socket-proxy: libxl relays the stub domain's QMP socket through them; ring indexes and data live in memory the stub domain shares". This matches the code (`tools/libs/light/libxl_dm.c:2380-2452` spawns `/usr/bin/vchan-socket-proxy --state-path=... --reconnect-marker=1 <dm_domid> <dom_path>/device-model/<guest_domid>/qmp-vchan <qmp_path>` in dom0 for every HVM qube with a Linux stub domain, including `sys-net` and `sys-usb`). Two minor refinements: `usage()` and `connect_socket()` are not reached in dom0 under Qubes defaults (which always invoke client mode with fixed valid arguments), and `connect_vchan()` also consumes stubdom-writable XenStore entries and watches under `.../qmp-vchan` in addition to the shared vchan ring page.

---

## LEAD X44-0247-01 | tools/vchan/vchan-socket-proxy.c:286 | Unbounded busy-loop in discard_buffers() on stubdom-controlled shared vchan ring

### Path from attacker to line
1. `libxl` spawns `/usr/bin/vchan-socket-proxy` in dom0 in client mode for every HVM qube with a Linux stub domain (`tools/libs/light/libxl_dm.c:2380-2450`).
2. `main()` accepts a dom0 `libxl` QMP connection on `/run/xen/qmp-libxl-<guest_domid>` (`tools/vchan/vchan-socket-proxy.c:537`), calls `connect_vchan()` (`:546`), and enters `data_loop(&state)` (`:561`).
3. The stub domain clears `ctrl->ring->srv_live = 0` in the shared vchan page and signals the vchan event channel.
4. `select()` wakes on `libxenvchan_fd` (`:322`, `:327`); `data_loop()` calls `libxenvchan_wait(state->ctrl)` (`:328`), sees `!libxenvchan_is_open(state->ctrl)` (`:329`), closes `output_fd` and `input_fd` (`:334-337`), and calls `discard_buffers(state->ctrl)` (`:338`).
5. `discard_buffers()` loops at `tools/vchan/vchan-socket-proxy.c:286-291`.

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:280-292`):
```c
static void discard_buffers(struct libxenvchan *ctrl) {
    /* discard local buffers */
    insiz = 0;
    outsiz = 0;

    /* discard remaining incoming data */
    while (libxenvchan_data_ready(ctrl)) {
        if (libxenvchan_read(ctrl, inbuf, BUFSIZE) == -1) {
            perror("vchan read");
            exit(1);
        }
    }
}
```
`libxenvchan_data_ready(ctrl)` (`tools/libs/vchan/io.c:119-128, 148-155`) computes `uint32_t ready = rd_prod(ctrl) - rd_cons(ctrl)` from the shared vchan ring page mapped from the stub domain. `libxenvchan_read()` (`tools/libs/vchan/io.c:330-345`) checks `if (avail) return do_recv(ctrl, data, size);` *before* checking `if (!libxenvchan_is_open(ctrl)) return -1;`.

- (`shown`) Because `while (libxenvchan_data_ready(ctrl))` has no byte cap or iteration bound, a stub domain that sets `srv_live = 0` while continuing to advance `rd_prod` (so `0 < rd_prod - rd_cons <= rd_ring_size`) keeps `libxenvchan_data_ready(ctrl)` non-zero and `libxenvchan_read()` returning positive byte counts forever. Dom0's `vchan-socket-proxy` never returns from `discard_buffers()`, spinning at 100% of a dom0 CPU core indefinitely (and sending continuous `VCHAN_NOTIFY_READ` notifications) even after `libxl`'s UNIX socket has been closed at lines 334-337. In client mode, `main()` is about to call `libxenvchan_close(state.ctrl)` at line 567 immediately after `data_loop()` returns, so draining an unbounded stream from a disconnected peer serves no purpose.
- (`shown`) Because `libxenvchan_data_ready()` (line 286) and `libxenvchan_read()` (line 287) fetch `rd_prod`/`rd_cons` separately from shared memory, if the stub domain resets `rd_prod = rd_cons` between the two calls while `srv_live == 0`, `libxenvchan_read()` returns `-1` and line 289 calls `exit(1)`, terminating the persistent dom0 proxy daemon instead of returning cleanly.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a PV64 Linux stub domain (under Qubes defaults: `sys-net`, `sys-usb`, and every HVM qube), assuming a compromised stub domain.
- Config / XSM: Default Qubes configuration (`libxl__stubdomain_is_linux` true, XSM off). Triggered as soon as dom0 opens at least one QMP connection (which `libxl` does during domain startup).
- Not established: Whether dom0 cgroup/scheduler quotas throttle a spinning root `vchan-socket-proxy` process relative to other dom0 tasks (not checked in source review).

### Decisive observation for a lab test
With a stock dom0 `vchan-socket-proxy` connected to a test peer vchan in client mode, have the peer set `srv_live = 0`, notify the event channel, and continuously advance `rd_prod` by 1..4096 bytes whenever `rd_cons` catches up. Observe in dom0 that `libxl`'s UNIX socket receives EOF while the `vchan-socket-proxy` PID remains stuck inside `discard_buffers()` at ~100% CPU indefinitely without returning to `accept()` or exiting until externally killed.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, QubesOS/xen `dev-qubes`): identical to `r44`. `git log -L 280,292:tools/vchan/vchan-socket-proxy.c` shows only the original commit `14fe3ace50 ("tools: add simple vchan-socket-proxy")`; unfixed.
- `xsa-history.tsv`: no XSA on `tools/vchan/vchan-socket-proxy.c` (related ring-index XSAs `XSA-86` and `XSA-155` touched `tools/libs/vchan/io.c`).
- `/srv/qubes-lab/tracker`: grep for `discard_buffers` and `vchan-socket-proxy` returned no mention of this unbounded spin loop. Not a duplicate.

### r43 comparison
`diff -u /srv/lanes/xenwave/trees/r43/tools/vchan/vchan-socket-proxy.c /srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is empty; `r43` has identical code.

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:discard_buffers -k 8`: top non-self hits were `vchan_wr` (0.7429), `data_loop` (0.7412), `tools/libs/vchan/io.c:libxenvchan_read` (0.7244), `libxenvchan_recv` (0.7163), `libxenvchan_send` (0.7113), `libxenvchan_buffer_space` (0.6989), `libxenvchan_close` (0.6923). Checked `data_loop`: its read loop (line 370) is bounded by `outsiz < BUFSIZE` once the UNIX socket buffer fills, whereas `discard_buffers()` discards into `inbuf` with no backpressure bound. Checked `io.c` functions: single-call ring ops bounded by `size` (blocking loops depend on `ctrl->blocking`, see `X44-0247-04`).
- `xenidx.py query --tree r44 "unbounded loop draining peer-controlled shared ring buffer without iteration limit" -k 6`: top hits were `tools/libs/vchan/io.c:rd_ring` (0.7405), `tools/console/daemon/io.c:ring_free_bytes` (0.6965), `iommu_init.c:deallocate_ring_buffer` (0.6890), `raw_get_buffer_space` (0.6878), `wr_ring` (0.6835), `xhci_trb_ring_full` (0.6805); none contained a matching unbounded discard loop.

### Optional features / parameters
- Linux stubdomain (`device_model_stubdomain` + Linux stubdom): enabled by default for HVM qubes in Qubes (`libxl__stubdomain_is_linux` check at `tools/libs/light/libxl_dm.c:2380`, configured by `qubes-core-admin`/`qubes-core-libvirt` for HVM VMs). Guest cannot change it.
- Client mode (`is_server == 0`): default in `tools/vchan/vchan-socket-proxy.c:425`, used by `libxl_dm.c:2423-2429`. Guest cannot change it.

### Ratings
- `defect: high` — Unbounded loop directly controlled by untrusted shared-memory ring indices with no exit cap; also performs a TOCTOU read before `exit(1)`.
- `trigger under Qubes defaults: high` — Any compromised HVM stubdomain (including `sys-net`/`sys-usb`) reaches `discard_buffers()` trivially on any QMP session and can pin a dom0 CPU core at 100% until domain teardown (note: CPU DoS in dom0, not memory corruption or cross-domain data theft).

---

## LEAD X44-0247-02 | tools/vchan/vchan-socket-proxy.c:353 | Unconditional libxenvchan_wait() in data_loop() EOF drain hangs or spins dom0 proxy

### Path from attacker to line
1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2393-2450`) and connects to `/run/xen/qmp-libxl-<guest_domid>`.
2. `main()` accepts the connection (`tools/vchan/vchan-socket-proxy.c:537`), connects vchan (`:546`), and enters `data_loop(&state)` (`:561`).
3. Dom0 `libxl` sends QMP bytes on `state->input_fd`; the stub domain leaves the vchan write ring full so `vchan_wr()` (`:366`) leaves `insiz > 0` buffered in `inbuf`.
4. `libxl` closes its QMP socket (e.g., on QMP timeout or half-close); `select()` wakes on `state->input_fd` (`:344`), `read()` returns `0` (`:345`, `:350`), entering `tools/vchan/vchan-socket-proxy.c:353-356`.

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:350-363`):
```c
            if (ret == 0) {
                /* EOF on socket, write everything in the buffer and close the
                 * state->input_fd socket */
                while (insiz) {
                    vchan_wr(state->ctrl);
                    libxenvchan_wait(state->ctrl);
                }
                close(state->input_fd);
                if (state->input_fd == state->output_fd)
                    state->output_fd = -1;
                state->input_fd = -1;
                /* TODO: maybe signal the vchan client somehow? */
                break;
            }
```
The stub domain controls both write-ring consumption (`wr_cons`, determining whether `insiz > 0` remains in `inbuf` when `libxl` closes `input_fd`) and event-channel delivery (determining when or whether `libxenvchan_wait()` returns).

- (`shown`) Line 355 calls `libxenvchan_wait(state->ctrl)` unconditionally *after* `vchan_wr(state->ctrl)`, without checking `if (!insiz) break;`. Even when `vchan_wr()` drains all remaining bytes so `insiz` becomes `0`, `libxenvchan_wait()` blocks in `xenevtchn_pending()` (`tools/libs/vchan/io.c:199-206`) until the stub domain sends an event-channel notification. If the stub domain sends no notification, dom0's `vchan-socket-proxy` hangs permanently with `state->input_fd` still open and never returns to `accept()` future QMP connections.
- (`shown`) If the stub domain keeps the write ring full (`raw_get_buffer_space() == 0`, e.g., `wr_prod - wr_cons == wr_ring_size` or invalid index delta) while keeping `srv_live == 1`:
  - staying silent hangs `vchan-socket-proxy` indefinitely at `libxenvchan_wait()` (line 355);
  - repeatedly signaling the event channel makes `libxenvchan_wait()` return immediately while `vchan_wr()` writes `0` bytes, trapping dom0's `vchan-socket-proxy` in a 100%-CPU infinite busy loop without ever closing `state->input_fd`.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM qubes), compromised stub domain.
- Config / XSM: Default Qubes configuration. Requires `insiz > 0` at the moment dom0's `libxl` closes its QMP socket (achievable by the stubdom leaving its vchan read ring full during any QMP command until `libxl` times out and closes the socket).
- Not established: Whether `libxl` leaves any QMP operation stuck beyond its per-command timeout when `vchan-socket-proxy` hangs here (only affects that guest's own QMP proxy; domain destroy kills `qmp-proxy-pid` at `libxl_domain.c:1332`).

### Decisive observation for a lab test
With dom0 `vchan-socket-proxy` connected to a test vchan peer, have the peer stop draining its receive ring so `inbuf` retains `insiz > 0` bytes, then close the local UNIX socket from the client side. Observe two cases: (1) if the peer stays silent (or even drains the ring without sending a final event-channel notify), `vchan-socket-proxy` stays blocked in `xenevtchn_pending` / `libxenvchan_wait` indefinitely and never closes the accepted socket or accepts a new connection; (2) if the peer keeps the ring full and repeatedly notifies the event channel, `vchan-socket-proxy` burns ~100% CPU indefinitely.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`. `git log -L 344,367:tools/vchan/vchan-socket-proxy.c` shows `40b532fbdc`, `bfb310ee68`, `14fe3ace50`; unfixed.
- `xsa-history.tsv`: no XSA on `tools/vchan/vchan-socket-proxy.c`.
- `/srv/qubes-lab/tracker`: grep returned no mention of the `while (insiz)` unconditional `libxenvchan_wait()` hang/spin. Not a duplicate.

### r43 comparison
Identical in `r43` (`diff -u` empty).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:data_loop -k 8`: top hits in `r44` were `main`, `discard_buffers`, `connect_vchan`, and `tools/libs/vchan/io.c` functions (`libxenvchan_read`, `libxenvchan_recv`, `libxenvchan_data_ready`, `do_recv`). Also checked sibling uninstalled example `tools/vchan/node-select.c:153-156`, which has the identical bug (`while (insiz) { vchan_wr(); libxenvchan_wait(ctrl); }`) because `vchan-socket-proxy.c` was derived from it (`node-select.c` is excluded from installation by `tools/vchan/Makefile:31`).
- `xenidx.py query --tree r44 "loop draining buffer and waiting on event channel unconditionally after write" -k 6`: top hits were `libxl_event.c:libxl__ev_evtchn_wait` (0.7333), `io.c:libxenvchan_wait` (0.6866), `libxl_event.c:libxl_event_wait` (0.6856), `evtchn_fifo_clear_pending` (0.6656), `libxl_aoutils.c:datacopier_writable` (0.6625), `discard_buffers` (0.6617). Checked `datacopier_writable` (`tools/libs/light/libxl_aoutils.c:317-360`): properly breaks on `EWOULDBLOCK` and returns to the event loop; not affected.

### Optional features / parameters
- Linux stubdomain (`libxl__stubdomain_is_linux`, `libxl_dm.c:2380`): Qubes default for HVM qubes. Guest cannot change it.

### Ratings
- `defect: high` — Unconditional blocking wait after `insiz` is already drained to 0, plus unbounded spin on peer-full ring and event-channel flood.
- `trigger under Qubes defaults: high` — Easily triggered by any compromised HVM stubdomain during any `libxl` QMP timeout/close; causes permanent hang of that guest's QMP proxy or 100% dom0 vCPU spin until domain destroy.

---

## LEAD X44-0247-03 | tools/vchan/vchan-socket-proxy.c:377 | Reconnect marker parsed in dom0 client mode and stale outbuf/inbuf carried across QMP sessions

### Path from attacker to line
1. Qubes patch `0608` (`tools/libs/light/libxl_dm.c:2425`) passes `--reconnect-marker=1` to dom0's `vchan-socket-proxy` (client mode, `is_server == 0`), setting global `reconnect_marker_value = 1` (`tools/vchan/vchan-socket-proxy.c:457`).
2. `main()` accepts a `libxl` QMP socket connection (`:537`), connects vchan (`:546`), sends byte `0x01` (`:555`), and calls `data_loop(&state)` (`:561`).
3. The untrusted stub domain writes bytes containing `0x01` (after the first chunk, or two `0x01` bytes) into its transmit vchan ring.
4. `data_loop()` reads those bytes at `:371` and enters `if (reconnect_marker_value != -1)` at `tools/vchan/vchan-socket-proxy.c:377-400`.
5. Independently, when `libxl` closes its QMP socket normally (`:350-363`), `data_loop()` returns `0` to `main()` (`:561`) without clearing `outsiz`.

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:377-400` and `:561-569`):
```c
            if (reconnect_marker_value != -1) {
                char *reconnect_found =
                    memrchr(outbuf + outsiz, reconnect_marker_value, ret);
                if (just_connected && reconnect_found == outbuf + outsiz) {
                    /* skip reconnect marker at the very first byte of the data
                     * stream */
                    memmove(outbuf + outsiz, outbuf + outsiz + 1, ret - 1);
                    ret -= 1;
                } else if (reconnect_found) {
                    size_t newsiz = outbuf + outsiz + ret - reconnect_found - 1;
                    if (verbose)
                        fprintf(stderr, "reconnect marker found\n");
                    /* discard everything before and including the reconnect
                     * marker */
                    memmove(outbuf, reconnect_found + 1, newsiz);
                    outsiz = newsiz;
                    /* then handle it as the client had just disconnected */
                    close(state->output_fd);
                    state->output_fd = -1;
                    close(state->input_fd);
                    state->input_fd = -1;
                    return 0;
                }
            }
```
```c
            if (data_loop(&state) != 0)
                break;
            /* don't reconnect if output was stdout */
            if (strcmp(socket_path, "-") == 0)
                break;

            libxenvchan_close(state.ctrl);
            state.ctrl = NULL;
```
Per `usage()` (`:58-60`) and patch `0607`'s commit message, the reconnect marker is sent by the client (dom0) and expected only by the server (stubdom). However, `data_loop()` has no `is_server` check at line 377, and `main()` never clears global `insiz` or `outsiz` between client-mode sessions.

- (`shown`) In dom0 client mode (`is_server == 0`), a stubdom sending byte `0x01` followed by trailing bytes `B` (after `just_connected` becomes `false`, or with a second `0x01` in the first read) triggers the `else if (reconnect_found)` branch (lines 385-399): it prematurely closes `libxl`'s active UNIX socket, performs a duplicate `close()` of the same fd (`state->output_fd == state->input_fd`, lines 394-397; `EBADF` on the second call), preserves `B` in global `outbuf` with `outsiz = newsiz`, leaves any unwritten `libxl` command bytes in `inbuf`/`insiz`, and returns `0`. On the next `libxl` QMP connection (`main()` line 537 -> `data_loop()` line 561), `outbuf[0..outsiz-1]` (`B`) is immediately written to the new `libxl` socket (ahead of the next vchan handshake) and stale `inbuf[0..insiz-1]` is sent to the new vchan connection.
- (`shown`) Even without sending `0x01`, if `libxl` closes its QMP socket (`ret == 0` at line 350) while `outsiz > 0` (stubdom data buffered in `outbuf`), `data_loop()` breaks at line 362 without resetting `outsiz = 0`, so `main()` carries those stale `outbuf` bytes into the next `libxl` QMP connection.
- (`shown`) Even in server mode (`is_server == 1`), lines 385-398 reset `outbuf`/`outsiz` after the reconnect marker but never clear `insiz` (unwritten data from the previous local UNIX socket), which is then written to the new vchan client on the next `data_loop()` call.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM qubes).
- Config / XSM: `--reconnect-marker=1` is hardcoded by Qubes patch `0608` (`tools/libs/light/libxl_dm.c:2425`) in default Qubes builds.
- Note on security boundary: The stubdom already controls all QMP replies for its own guest, so injecting stale `outbuf` bytes into its own next `libxl` QMP connection does not cross into another guest's QMP channel (each guest has its own `vchan-socket-proxy` process), though it violates session framing, causes `EBADF` double-close, and leaks/replays aborted `inbuf` command fragments across sessions.

### Decisive observation for a lab test
With dom0 `vchan-socket-proxy --reconnect-marker=1` in client mode, connect UNIX client #1, have the vchan peer send `"hello\x01STALE"`, and observe: (1) client #1's socket is immediately closed (`strace` shows two `close()` calls on the same accepted fd, second returning `EBADF`), and (2) when UNIX client #2 connects to the listening socket, client #2 immediately receives `"STALE"` before the peer sends anything on the new vchan connection.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`. `git log -L 370,404:tools/vchan/vchan-socket-proxy.c` shows `6d01d3ddd4 ("vchan-socket-proxy: add reconnect marker support")`; unfixed.
- `xsa-history.tsv`: none.
- `/srv/qubes-lab/tracker`: partially documented in `advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md:83` ("Patch `0609` runs `--reconnect-marker=1` in dom0 client mode, so a stubdomain sending `0x01` triggers an accepted-FD double close (`EBADF`) and carries the retained `outbuf` into the next QMP session"). Stale `insiz` carryover and normal-EOF `outsiz` carryover were not explicitly listed there. Still unfixed in `r44`, `r43`, and `dev-qubes`.

### r43 comparison
Identical in `r43` (same patch applied as `0609-vchan-socket-proxy-add-reconnect-marker-support.patch`; `diff -u` empty).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:data_loop -k 8`: no other file in `r44` implements `reconnect_marker_value`; `tools/vchan/vchan-socket-proxy.c` is the sole implementation (copied into `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c` as well).
- `xenidx.py query --tree r44 "in-band framing or reconnect marker splitting stream buffer and closing socket" -k 6`: top hits were `discard_buffers` (0.6262), `zstd/bitstream.h:BIT_closeCStream` (0.6110), `xenstored/core.c:destroy_conn` (0.6041), `xenstored/core.c:free_buffered_data` (0.5998), `libxenvchan_close` (0.5955), `data_loop` (0.5953); no matching reconnect-marker variant elsewhere in `r44`.

### Optional features / parameters
- `--reconnect-marker=1`: enabled unconditionally by Qubes patch `0608` at `tools/libs/light/libxl_dm.c:2425` (`args[nr++] = "--reconnect-marker=1";`). Guest cannot change it.
- Normal-EOF stale `outsiz` carryover requires no optional flag (happens with or without `--reconnect-marker`).

### Ratings
- `defect: high` — Wrong direction check (`is_server` missing), double `close()` of the accepted fd, and global `insiz`/`outsiz` not cleared between sessions.
- `trigger under Qubes defaults: high` — Triggered trivially by any HVM stubdomain sending `0x01` (or leaving bytes buffered on socket EOF); impact is confined to that guest's own QMP proxy sessions (framing corruption / stale replay / `EBADF`).

---

## LEAD X44-0247-04 | tools/vchan/vchan-socket-proxy.c:546 | Uninitialized ctrl->blocking bitfield never cleared, deterministically set to 1 via watch_ret reuse in connect_vchan()

### Path from attacker to line
1. `libxl` spawns dom0 `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2393-2450`).
2. `main()` accepts a `libxl` QMP connection (`tools/vchan/vchan-socket-proxy.c:537`) and calls `state.ctrl = connect_vchan(domid, vchan_path)` (`:546`).
3. `connect_vchan()` watches stubdom-writable XenStore path `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` (`:246`), reads a watch event (`:255`), calls `free(watch_ret)` (`:257`), and immediately calls `libxenvchan_client_init(NULL, domid, path)` (`:258`).
4. `libxenvchan_client_init()` (`tools/libs/vchan/init.c:416-430`) allocates `struct libxenvchan` with `malloc(sizeof(struct libxenvchan))` and never initializes `ctrl->blocking` (same in `libxenvchan_server_init()` at `init.c:338-346`, called from `main()` line 477).
5. `main()` and `connect_vchan()` never set `state.ctrl->blocking = 0`, then pass `state.ctrl` to `libxenvchan_write()` (`:555`, `:108`) and `libxenvchan_read()` (`:287`, `:371`).

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:255-261` and `:546-562`):
```c
    while ((watch_ret = xs_read_watch(xs, &watch_num))) {
        /* don't care about exact which fired the watch */
        free(watch_ret);
        ctrl = libxenvchan_client_init(NULL, domid, path);
        if (ctrl)
            break;
```
```c
            state.ctrl = connect_vchan(domid, vchan_path);
            if (!state.ctrl) {
                perror("vchan client init");
                ret = 1;
                break;
            }
            if (reconnect_marker_value != -1) {
                const char marker_buf[] = { reconnect_marker_value };

                if (libxenvchan_write(state.ctrl, marker_buf, sizeof(marker_buf))
                        != sizeof(marker_buf)) {
```
- (`shown`) `vchan-socket-proxy.c` never assigns `ctrl->blocking = 0` anywhere in the file, and `libxenvchan_client_init()` / `libxenvchan_server_init()` (`tools/libs/vchan/init.c:338-346, 416-430`) allocate `ctrl` with `malloc()` and leave `ctrl->blocking` uninitialized. Yet `vchan-socket-proxy.c` is structured as a single-threaded `select()` event loop (`data_loop()`) that assumes non-blocking `libxenvchan_write()` and `libxenvchan_read()`.
- (`inferred`) On x86_64 glibc, `sizeof(struct libxenvchan)` (`tools/include/libxenvchan.h:70-94`) is 88 bytes (glibc `0x60` tcache bin, covering 73..88-byte requests), with `blocking:1` at bit 2 (`0x04`) of byte offset 28. `xs_read_watch()` (`tools/libs/store/xs.c:1194-1202`) allocates `ret = malloc(sizeof(char *) * 2 + msg->hdr.len)` (`16 + strlen(watch_path) + 6` bytes for token `"path"`) and copies the watch path starting at byte offset 16. Whenever `51 <= strlen(watch_path) <= 66` — which holds for Qubes' normal `/local/domain/<dm>/device-model/<guest>/qmp-vchan/event-channel` (55 bytes for 2-digit domids -> 77-byte allocation) and for any 10..25-byte child node a compromised stubdom creates under `qmp-vchan` — `free(watch_ret)` (line 257) places the chunk onto the `0x60` tcache head with byte offset 28 holding byte 12 of `"/local/domain/..."`, namely `'n'` (`0x6e`, bit 2 = `1`). The immediate `malloc(88)` inside `libxenvchan_client_init()` (line 258 -> `init.c:416`) reuses that chunk, clearing only `is_server` (bit 0) and leaving `ctrl->blocking == 1`.
- (`shown`) Whenever `ctrl->blocking == 1`, a compromised stubdom holding the write ring full (`raw_get_buffer_space() == 0`) blocks dom0's `vchan-socket-proxy` indefinitely inside `libxenvchan_write()` at `main()` line 555 or `vchan_wr()` line 108 (`tools/libs/vchan/io.c:259-273`), and racing `rd_prod = rd_cons` (with `srv_live == 1`) between `libxenvchan_data_ready()` and `libxenvchan_read()` blocks indefinitely at `data_loop()` line 371 or `discard_buffers()` line 287 (`io.c:330-345`). In addition, `ctrl->blocking == 1` is the only mode that reaches `pos += do_send(...)` in `tools/libs/vchan/io.c:266`, where a `-1` return from `do_send()` underflows `size_t pos`.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM qubes).
- Config / XSM: Default Qubes configuration; stubdom has write access to its own `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` XenStore subtree.
- Not established: Exact runtime glibc tcache state in Fedora 41 dom0 (inferred from `sizeof(struct libxenvchan) == 88` and `xs.c:1194-1202`; needs runtime check in a lab test).

### Decisive observation for a lab test
Run dom0 `vchan-socket-proxy` (or inspect `state.ctrl->blocking` with gdb/instrumentation right after `connect_vchan()` returns) when the watch fires on `.../qmp-vchan/event-channel` (or a stubdom-written child node making `strlen(watch_path)` in 51..66). Observe `state.ctrl->blocking == 1` immediately after `connect_vchan()` returns, and verify that filling the vchan write ring causes `libxenvchan_write()` at line 555 or line 108 to block indefinitely in `xenevtchn_pending()` instead of returning `0`.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44` (`vchan-socket-proxy.c` and `tools/libs/vchan/init.c`); unfixed.
- `xsa-history.tsv`: none.
- `/srv/qubes-lab/tracker`: uninitialized `ctrl->blocking` was previously noted in `audit/phase2/stubdom-virt.md` (F7), `advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-...md` (Bug 2, in `init.c`), and `RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md` (which noted "a reused heap chunk could flip it" without identifying the deterministic `free(watch_ret)` -> `malloc(88)` reuse path in `connect_vchan()`). Still unfixed in `r44`, `r43`, and `dev-qubes`.

### r43 comparison
Identical in `r43` (`diff -u` empty for both `vchan-socket-proxy.c` and `tools/libs/vchan/init.c`).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:main -k 8`: returned `connect_vchan`, `data_loop`, `usage`, `connect_socket`, `libxenvchan_client_init`, `libxenvchan_server_init`, `init_xs_srv`. Checked `tools/vchan/node-select.c:117-119`: also never sets `ctrl->blocking = 0` (uninstalled example). `tools/vchan/node.c` sets `ctrl->blocking = 1` explicitly.
- `xenidx.py query --tree r44 "vchan or ring control structure allocated with malloc leaving blocking flag uninitialized" -k 6`: returned `io.c:wr_ring`, `wr_ring_size`, `init.c:init_gnt_srv`, `init_gnt_cli`, `rd_ring`, `libxenvchan_send`. Both `init.c:libxenvchan_server_init` (line 338) and `libxenvchan_client_init` (line 416) allocate via `malloc()` without initializing `blocking`.

### Optional features / parameters
- Linux stubdomain (`libxl__stubdomain_is_linux`, `libxl_dm.c:2380`): Qubes default for HVM qubes. Guest cannot change it.

### Ratings
- `defect: high` — Use of uninitialized memory (`ctrl->blocking`) directly on a cross-domain control path, compounded by deterministic heap reuse from a stubdom-controlled XenStore watch string in `connect_vchan()`.
- `trigger under Qubes defaults: high` — Normal Qubes watch path `.../qmp-vchan/event-channel` already falls in the `0x60` tcache bin (and a compromised stubdom can choose any child path length in 51..66); blocks that guest's own QMP proxy (and enables the `io.c:266` blocking-mode error path).

---

## LEAD X44-0247-05 | tools/vchan/vchan-socket-proxy.c:364 | read() returning -1 on EAGAIN falls through into insiz += ret, underflowing insiz and causing OOB read/write

### Path from attacker to line
1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2393-2450`); `main()` sets `state.input_fd` non-blocking (`:544`) and enters `data_loop(&state)` (`:561`).
2. `select()` reports `state->input_fd` readable (`:322`, `:344`).
3. `read(state->input_fd, inbuf + insiz, BUFSIZE - insiz)` (`:345`) returns `-1` with `errno == EAGAIN`.
4. Execution falls through `:346`, `:349`, and `:364-366` into `vchan_wr(state->ctrl)` (`:108`, `:117`).

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:344-367` and `:106-118`):
```c
        if (FD_ISSET(state->input_fd, &rfds)) {
            ret = read(state->input_fd, inbuf + insiz, BUFSIZE - insiz);
            if (ret < 0 && errno != EAGAIN)
                exit(1);
            if (verbose)
                fprintf(stderr, "from-unix: %.*s\n", ret, inbuf + insiz);
            if (ret == 0) {
                ...
                break;
            }
            if (ret)
                insiz += ret;
            vchan_wr(state->ctrl);
        }
```
```c
    if (!insiz)
        return;
    ret = libxenvchan_write(ctrl, inbuf, insiz);
    ...
    if (ret > 0) {
        insiz -= ret;
        memmove(inbuf, inbuf + ret, insiz);
    }
```
- (`shown`) When `read()` returns `-1` with `errno == EAGAIN`, line 346 does not exit or `continue`; `ret` remains `-1`.
- (`shown`) If `verbose` is enabled (false in dom0 `libxl_dm.c`; true in stubdom `qubes-vmm-xen-stubdom-linux/rootfs/init:212`), line 349 calls `fprintf(stderr, "from-unix: %.*s\n", -1, inbuf + insiz)`, where negative precision `-1` disables the length bound and reads `inbuf + insiz` until a NUL byte (potential OOB read past `inbuf[BUFSIZE]`).
- (`shown`) Line 364 tests `if (ret)` (true for `-1`) instead of `if (ret > 0)`, executing `insiz += -1`. When `insiz == 0`, `insiz` becomes `-1`.
- (`shown`) `vchan_wr(state->ctrl)` (line 366 -> line 106 `if (!insiz)`) sees `-1 != 0` and passes `(size_t)-1` (`SIZE_MAX`) to `libxenvchan_write(ctrl, inbuf, insiz)` (line 108), which clamps to `avail` (`wr_ring_size`, up to 1 MiB) and copies adjacent dom0 BSS memory past `inbuf[8192]` into the stubdom vchan ring, then `insiz -= ret` makes `insiz` more negative and `memmove(inbuf, inbuf + ret, (size_t)insiz)` (line 117) performs an out-of-bounds copy / crash. If `vchan_wr()` writes `0` bytes, the next `read()` writes to `inbuf - 1` (1-byte OOB write before `inbuf`).

### Preconditions under Qubes defaults
- Domain type: Reached only if `read(state->input_fd, ...)` returns `-1` with `errno == EAGAIN` after `select()` reports `state->input_fd` readable.
- Config / XSM: In dom0 under Qubes defaults (`libxl_dm.c:2428`), `state->input_fd` is a private accepted `AF_UNIX` `SOCK_STREAM` fd connected to trusted dom0 `libxl` with a single reader. No known mechanism lets an untrusted stub domain force `EAGAIN` on `libxl`'s dom0 UNIX socket after `select()` readiness.
- Not established: Whether any non-Qubes deployment passing a shared listening/data fd (`file-no` or `-` mode) can encounter concurrent readers triggering `EAGAIN`.

### Decisive observation for a lab test
Inject a single `read()` returning `-1` with `errno = EAGAIN` on `state->input_fd` when `insiz == 0` (e.g., via a second reader on a shared pipe/fd in `-` mode or `LD_PRELOAD`/wrapper). Observe `insiz` becoming `-1`, `libxenvchan_write()` copying bytes past `inbuf[8192]` (up to `wr_ring_size`) to the peer vchan, and `memmove()` crashing/aborting (e.g., SIGSEGV or `_FORTIFY_SOURCE` `*** buffer overflow detected ***`).

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`. `git log -L 344,367:tools/vchan/vchan-socket-proxy.c` shows `40b532fbdc`, `bfb310ee68`, `14fe3ace50`; unfixed.
- `xsa-history.tsv`: none.
- `/srv/qubes-lab/tracker`: **DUPLICATE (still unfixed upstream and in r44/r43)** — tracked in `audit/phase2/stubdom-virt.md` (F3), `advisories/02-outside-threat-model-worth-fixing/31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md:83` (Bug 3), and `work/XK-e2e2/kits/xen-vchan-socket-proxy-eagain/` (tested live with a two-reader driver; RFC kit held).

### r43 comparison
Identical in `r43` (`diff -u` empty).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:data_loop -k 8` and `xenidx.py query --tree r44 "read returning negative EAGAIN added to buffer length causing underflow" -k 6`: top hits were `tools/xenstored/posix.c:readfd` (0.7340), `libxenvchan_read` (0.7306), `libxl_event.c:libxl__self_pipe_eatall` (0.7161), `fast_get_buffer_space` (0.6993), `libxenvchan_recv` (0.6907), `libxl_qmp.c:qmp_ev_callback_readable` (0.6739). Checked `xenstored/posix.c:readfd` (lines 219-239, sets `rc = 0` on `EAGAIN`, clean) and `libxl_qmp.c:qmp_ev_callback_readable` (lines 1622-1631, breaks on `EWOULDBLOCK` before `rx_buf_used += r`, clean). Sibling uninstalled example `tools/vchan/node-select.c:149-161` has the identical `if (ret) insiz += ret;` bug.

### Optional features / parameters
- Default `AF_UNIX` socket mode (`libxl_dm.c:2428`): single-reader socket in dom0, making `EAGAIN` unreachable by the stub domain.
- `--verbose`: not passed by `libxl_dm.c` (only passed in stubdom `qubes-vmm-xen-stubdom-linux/rootfs/init:212`).

### Ratings
- `defect: high` — Clear signedness/error-handling bug turning `-1` into `(size_t)-1` for vchan copy and `memmove()`.
- `trigger under Qubes defaults: low` — Stubdom does not control `state->input_fd` (`AF_UNIX` `SOCK_STREAM` from dom0 `libxl`), and a single-reader UNIX stream socket does not return `EAGAIN` after `select()` readiness.

---

## LEAD X44-0247-06 | tools/vchan/vchan-socket-proxy.c:127 | Unhandled SIGPIPE, peer-triggerable exit(1) on disconnect, and EAGAIN busy-spin in socket_wr() / data_loop()

### Path from attacker to line
1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2393-2450`) to handle multiple sequential QMP connections for the lifetime of the HVM guest.
2. `main()` never ignores `SIGPIPE` (`<signal.h>` is not included) and enters `data_loop(&state)` (`tools/vchan/vchan-socket-proxy.c:561`).
3. Path A (socket peer close while stubdom streams): `libxl` closes its QMP socket after a command while the stubdom sends bytes over vchan -> `data_loop()` reads into `outbuf` (`:371`) and calls `socket_wr(state->output_fd)` (`:402` -> `:126-128`).
4. Path B (vchan close while `output_fd` send buffer is full): stubdom fills `libxl`'s UNIX socket send buffer plus `outbuf` and clears `srv_live = 0` -> `data_loop()` enters `!libxenvchan_is_open()` (`:329`) and loops `while (outsiz) socket_wr(state->output_fd);` (`:332-333`).
5. Path C (vchan close mid-read/write): stubdom clears `srv_live = 0` during `vchan_wr()` (`:108-112`) or between `libxenvchan_data_ready()` (`:370`) and `libxenvchan_read()` (`:371-374`).

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:108-112`, `:121-133`, `:329-334`, `:370-374`):
```c
static void socket_wr(int output_fd) {
    int ret;

    if (!outsiz)
        return;
    ret = write(output_fd, outbuf, outsiz);
    if (ret < 0 && errno != EAGAIN)
        exit(1);
    if (ret > 0) {
        outsiz -= ret;
        memmove(outbuf, outbuf + ret, outsiz);
    }
}
```
```c
            if (!libxenvchan_is_open(state->ctrl)) {
                if (verbose)
                    fprintf(stderr, "vchan client disconnected\n");
                while (outsiz)
                    socket_wr(state->output_fd);
```
- (`shown`) Because `vchan-socket-proxy.c` never sets `SIG_IGN` for `SIGPIPE` and `socket_wr()` calls `write()` rather than `send(..., MSG_NOSIGNAL)`, writing buffered stubdom bytes to a UNIX socket that `libxl` has just closed immediately kills the dom0 `vchan-socket-proxy` process with `SIGPIPE`. Even if `SIGPIPE` were ignored, `write()` returns `-1` with `errno == EPIPE` (or `ECONNRESET` / `EINTR`), and lines 127-128 call `exit(1)`, killing the entire persistent daemon instead of closing only the current client connection.
- (`shown`) Unlike `tools/vchan/node-select.c:177` (which calls `set_nonblocking(1, 0)` before draining `outbuf`), `data_loop()` lines 332-333 leave `state->output_fd` in `O_NONBLOCK` mode while executing `while (outsiz) socket_wr(state->output_fd);`. When the UNIX socket send buffer is full (`write()` returns `-1` with `errno == EAGAIN`), `socket_wr()` returns without reducing `outsiz`, so `data_loop()` busy-spins at 100% CPU until `libxl` drains or closes the socket (and if `libxl` closes it, kills the proxy via `SIGPIPE`/`exit(1)`).
- (`shown`) Similarly, `vchan_wr()` lines 109-112 and `data_loop()` lines 373-374 call `exit(1)` when `libxenvchan_write()` or `libxenvchan_read()` returns `-1`, which the stubdom can trigger directly by clearing `srv_live = 0` in shared memory while dom0 writes or between `libxenvchan_data_ready()` and `libxenvchan_read()`.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM qubes).
- Config / XSM: Default Qubes configuration. `libxl` opens and closes `/run/xen/qmp-libxl-<guest_domid>` repeatedly for QMP operations during the VM's lifetime.
- Note on impact: Killing `vchan-socket-proxy` breaks all future QMP connections to that guest (`ECONNREFUSED` on `/run/xen/qmp-libxl-<guest_domid>`, because `vchan-socket-proxy` does not unlink the socket on exit), though the compromised stubdom already owns that guest's QEMU QMP server. Path B spins a dom0 CPU core only while `libxl` keeps the socket open without reading.

### Decisive observation for a lab test
With dom0 `vchan-socket-proxy` in client mode: (1) connect a local UNIX client and close it while the vchan peer streams bytes continuously; observe `vchan-socket-proxy` terminating immediately via `SIGPIPE` (status 141) or `exit(1)` instead of continuing to `accept()`. (2) Have a local UNIX client connect without reading while the vchan peer fills the UNIX socket send buffer plus `outbuf` and clears `srv_live = 0`; observe `vchan-socket-proxy` spinning at ~100% CPU in tight `write() = -1 EAGAIN` syscalls.

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`. `git log -L 121,133:tools/vchan/vchan-socket-proxy.c` shows only `14fe3ace50`; `git log -L 329,341` shows `620225c485`, `bfb310ee68`, `14fe3ace50`; unfixed.
- `xsa-history.tsv`: none.
- `/srv/qubes-lab/tracker`: grep returned no mention of unhandled `SIGPIPE`, `socket_wr()` `EPIPE` daemon exit, or the `while (outsiz)` `EAGAIN` busy-spin. Not a duplicate.

### r43 comparison
Identical in `r43` (`diff -u` empty).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:socket_wr -k 8` and `xenidx.py query --tree r44 "nonblocking write loop on socket exiting on error or spinning on EAGAIN" -k 6`: top non-self hits were `vchan_wr` (0.8000, same `exit(1)` pattern), `tools/xenstored/posix.c:writefd` (0.7229), `io.c:libxenvchan_write` (0.7030), `tools/console/client/main.c:write_sync` (0.6996), `xenstored/posix.c:socket_can_write` (0.6932), `libxl_event.c:libxl__self_pipe_wakeup` (0.6565). Checked `xenstored/posix.c:writefd` (lines 203-217: returns `0` on `EAGAIN`, retries `EINTR`, does not exit; clean) and `tools/console/client/main.c:write_sync` (lines 56-70: returns `false` on error, does not spin; clean). Sibling `tools/vchan/node-select.c:177-182` explicitly clears `O_NONBLOCK` before `while (outsiz) stdout_wr()`, confirming `vchan-socket-proxy.c:332-333` dropped that safeguard.

### Optional features / parameters
- Linux stubdomain (`libxl__stubdomain_is_linux`, `libxl_dm.c:2380`): Qubes default for HVM qubes. Guest cannot change it.

### Ratings
- `defect: medium` — Missing `SIGPIPE` suppression, daemon-killing `exit(1)` on normal per-connection disconnect errors, and `O_NONBLOCK` `EAGAIN` busy-spin loop.
- `trigger under Qubes defaults: high` — Any HVM stubdomain can trigger daemon termination on normal `libxl` QMP disconnects (even a benign asynchronous QEMU QMP event racing `libxl`'s socket close can trigger `SIGPIPE`/`EPIPE`); impact is self-DoS of that guest's QMP proxy or bounded dom0 CPU spin while `libxl` stalls reading.

---

## LEAD X44-0247-07 | tools/vchan/vchan-socket-proxy.c:555 | Failed reconnect-marker write breaks out of main() daemon loop and exits dom0 proxy with status 0

### Path from attacker to line
1. Qubes patch `0608` (`tools/libs/light/libxl_dm.c:2425`) launches dom0 `vchan-socket-proxy` with `--reconnect-marker=1` in client mode (`is_server == 0`, `reconnect_marker_value == 1`).
2. `main()` accepts a `libxl` QMP connection (`tools/vchan/vchan-socket-proxy.c:537`), calls `connect_vchan(domid, vchan_path)` (`:546`), and immediately writes the 1-byte reconnect marker at `tools/vchan/vchan-socket-proxy.c:552-560`.

### Attacker control and defect
Quoted code (`tools/vchan/vchan-socket-proxy.c:510` and `:552-581`):
```c
    ret = 0;
    ...
            if (reconnect_marker_value != -1) {
                const char marker_buf[] = { reconnect_marker_value };

                if (libxenvchan_write(state.ctrl, marker_buf, sizeof(marker_buf))
                        != sizeof(marker_buf)) {
                    fprintf(stderr, "failed to send reconnect marker\n");
                    break;
                }
            }
    ...
    if (state.output_fd >= 0)
        close(state.output_fd);
    if (state.input_fd >= 0)
        close(state.input_fd);
    if (state.ctrl)
        libxenvchan_close(state.ctrl);
    if (socket_fd >= 0)
        close(socket_fd);

    return ret;
```
`libxenvchan_client_init()` (`tools/libs/vchan/init.c:413-479`) does not verify `ctrl->ring->srv_live != 0` or that write-ring space is non-zero before returning `ctrl`.

- (`shown`) When `state.ctrl->blocking == 0`, if the stubdom has either filled/corrupted the write ring (`raw_get_buffer_space() == 0`, returning `0`) or set `srv_live = 0` (returning `-1`), `libxenvchan_write(state.ctrl, marker_buf, 1)` returns `!= 1`. Line 558 executes `break;` out of the outer `for (;;)` loop rather than closing only that client connection and continuing to `accept()`.
- (`shown`) Because `ret` was initialized to `0` at line 510 and is not set to `1` before `break;`, `main()` terminates the persistent dom0 proxy daemon with exit status `0` (success), also double-closing `state.output_fd == state.input_fd` at lines 572-575 (`EBADF` on the second `close()`).
- (`shown`) Even without a malicious stubdom, if a previous QMP session left the small (1 KiB / 2 KiB) write ring momentarily full when `libxl` reconnects, the non-blocking `libxenvchan_write()` returns `0` and permanently exits dom0's QMP proxy with exit code `0`.

### Preconditions under Qubes defaults
- Domain type: Any HVM qube with a Linux stub domain (`sys-net`, `sys-usb`, HVM qubes).
- Config / XSM: `--reconnect-marker=1` is hardcoded by Qubes patch `0608` (`libxl_dm.c:2425`); requires `state.ctrl->blocking == 0` (if `blocking == 1` via `X44-0247-04`, a full write ring hangs at line 555 instead, while `srv_live == 0` still returns `-1` and triggers `break;` with exit code `0`).

### Decisive observation for a lab test
With dom0 `vchan-socket-proxy --reconnect-marker=1` in client mode, have the vchan peer publish a valid `ring-ref`/`event-channel` with `srv_live = 0` (or with `wr_prod - wr_cons == wr_ring_size` while `blocking == 0`), then connect a local UNIX client to the listening socket. Observe `"failed to send reconnect marker"` on stderr and the `vchan-socket-proxy` process exiting immediately with exit code `0` (and `strace` showing a duplicate `close()` on the accepted fd).

### Duplicate search
- Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical to `r44`. `git log -L 535,570:tools/vchan/vchan-socket-proxy.c` shows `6d01d3ddd4 ("vchan-socket-proxy: add reconnect marker support")`; unfixed.
- `xsa-history.tsv`: none.
- `/srv/qubes-lab/tracker`: grep returned no mention of `failed to send reconnect marker` breaking out of the daemon loop with `ret = 0`. Not a duplicate.

### r43 comparison
Identical in `r43` (Qubes patch `0609`; `diff -u` empty).

### Variants
- `xenidx.py similar r44:tools/vchan/vchan-socket-proxy.c:main -k 8`: no other file in `r44` sends a reconnect marker (`tools/vchan/vchan-socket-proxy.c` is the sole user).
- `xenidx.py query --tree r44 "in-band framing or reconnect marker splitting stream buffer and closing socket" -k 6`: no other reconnect-marker caller exists in `r44`.

### Optional features / parameters
- `--reconnect-marker=1`: enabled unconditionally by Qubes patch `0608` (`tools/libs/light/libxl_dm.c:2425`). Guest cannot change it.

### Ratings
- `defect: medium` — Transient write-ring full or peer `srv_live == 0` kills the persistent proxy loop and returns exit status `0`, with a double `close()` on cleanup.
- `trigger under Qubes defaults: high` — Any HVM stubdomain can trigger it on the next `libxl` QMP connection by setting `srv_live = 0` or keeping the write ring full; impact is terminating that guest's own QMP proxy.
