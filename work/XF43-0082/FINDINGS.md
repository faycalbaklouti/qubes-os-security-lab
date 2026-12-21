# Findings — Chunk X43-0082 (`tools/vchan/vchan-socket-proxy.c:1-582`, tree `r43`)

All line numbers cite `/srv/lanes/xenwave/trees/r43/tools/vchan/vchan-socket-proxy.c` unless another file is named. Under Qubes OS 4.3 defaults, `libxl` spawns one dom0 `vchan-socket-proxy` per HVM qube with a PV64 Linux stub domain (`tools/libs/light/libxl_dm.c:2624,2636-2695`) in **client** mode with `--reconnect-marker=1` against the stub domain (`dm_domid`).

---

## LEAD X43-0082-01 | tools/vchan/vchan-socket-proxy.c:286 | Unbounded peer-driven drain loops in `discard_buffers()` and `data_loop()` allow a stubdom to livelock dom0 proxy at 100% CPU or kill it via TOCTOU

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy --state-path=... --reconnect-marker=1 <dm_domid> /local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan <qmp_socket_path>` (`tools/libs/light/libxl_dm.c:2666-2693`) -> `main()` (`tools/vchan/vchan-socket-proxy.c:423`).
  2. When a dom0 QMP client (`libxl`/`libvirt`) connects, `main()` accepts the UNIX socket (`537`), maps the stubdom's shared vchan ring via `connect_vchan()` (`546`) -> `libxenvchan_client_init()` (`tools/libs/vchan/init.c:413`), and enters `data_loop(&state)` (`561`).
  3. Inside `data_loop()` (`294`), when the stubdom notifies the event channel and clears `ctrl->ring->srv_live = 0`, `select()` wakes on `libxenvchan_fd` (`322,327`), `!libxenvchan_is_open(state->ctrl)` (`329`) is true, and line `338` calls `discard_buffers(state->ctrl)` (`280`), reaching the loop at `286-291`.
  4. Independently, while the vchan remains open, every `select()` wakeup reaches the sibling drain loop at `data_loop()` `370-404`.

- **Attacker control and what goes wrong:**
  The untrusted stub domain (`dm_domid`) owns the shared vchan grant page (`ctrl->ring`) and freely writes `ctrl->ring->srv_live`, `ctrl->read.shr->prod`, and `ctrl->read.shr->cons`.

  ```c
  // tools/vchan/vchan-socket-proxy.c:280-292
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

  ```c
  // tools/vchan/vchan-socket-proxy.c:370-374, 401-404
        while (libxenvchan_data_ready(state->ctrl) && outsiz < BUFSIZE) {
            ret = libxenvchan_read(state->ctrl, outbuf + outsiz,
                                   BUFSIZE - outsiz);
            if (ret < 0)
                exit(1);
            ...
            outsiz += ret;
            socket_wr(state->output_fd);
            just_connected = false;
        }
  ```

  `libxenvchan_data_ready()` (`tools/libs/vchan/io.c:119-128,148-155`) computes `uint32_t ready = rd_prod(ctrl) - rd_cons(ctrl)` directly from shared memory; `libxenvchan_read()` (`io.c:330-345`) re-reads `rd_prod - rd_cons`, copies up to `BUFSIZE` bytes, advances `rd_cons`, and calls `send_notify()` (`xenevtchn_notify`). Neither loop has an iteration or byte upper bound, and both perform a check-then-use double fetch on shared ring indexes.

  Consequences:
  - `shown`: **100%-CPU livelock in `discard_buffers()` (`286-291`)**: Even with `srv_live == 0` (already required to reach line `338`), if the stubdom continuously advances `rd_prod` (or resets `rd_cons` so `0 < rd_prod - rd_cons <= rd_ring_size`), `while (libxenvchan_data_ready(ctrl))` never terminates. Dom0 `vchan-socket-proxy` spins at 100% CPU forever, issuing continuous `xenevtchn_notify` hypercalls and never returning to `main()` to close `state.ctrl` or accept future QMP connections.
  - `shown`: **TOCTOU process termination in `discard_buffers()` (`286-290`)**: Because `data_loop:329` already observed `srv_live == 0`, if the stubdom presents `rd_prod != rd_cons` at `286` and changes `rd_prod == rd_cons` (or `rd_prod - rd_cons > rd_ring_size`) before `libxenvchan_read()` at `287` calls `fast_get_data_ready()`, `io.c:338` sees `!libxenvchan_is_open(ctrl)` and returns `-1`, causing `discard_buffers()` to call `exit(1)` and permanently kill the persistent dom0 proxy daemon.
  - `shown`: **Unbounded loop starvation and TOCTOU exit in `data_loop()` (`370-404`)**: While `outsiz < BUFSIZE` (either because the UNIX socket drains `outbuf` at `402` or because a ring-index race makes `libxenvchan_read()` return `0` when non-blocking), the `while` loop never returns to `select()`, starving `input_fd` and `!libxenvchan_is_open` handling; a `ret == -1` race between `370` and `371` calls `exit(1)` at `374`.
  - `inferred`: Sustained 100%-CPU spin in dom0 burns one dom0 vCPU core per compromised HVM stubdom and leaves QMP operations for that HVM guest hanging until timeout.

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube using the default PV64 Linux stub domain (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs); PVH AppVMs have no stub domain and do not spawn `vchan-socket-proxy`.
  - Config: default Qubes 4.3 (`linux-stubdom=True` in `qubes-core-admin/templates/libvirt/xen.xml:196`).
  - XSM: off by default; does not restrict shared ring writes by the stubdom.
  - Could not establish: exact impact on dom0 scheduling responsiveness under default dom0 vCPU pinning when one or more HVM stubdoms hold `vchan-socket-proxy` at 100% CPU.

- **Decisive observation for a lab test:**
  Observe a live dom0 `vchan-socket-proxy` attached to a test stubdom vchan server that clears `srv_live = 0`, signals the event channel, and keeps incrementing `right.prod` (within `<= rd_ring_size` ahead of `right.cons`): `vchan-socket-proxy` stays in `discard_buffers()` at ~100% CPU indefinitely, never returning to `accept()` and never closing `state.ctrl`. Separately, racing `right.prod == right.cons` with `srv_live == 0` causes `vchan-socket-proxy` to print `vchan read: ...` and exit with status 1.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 226,292:tools/vchan/vchan-socket-proxy.c` shows `discard_buffers()` is unchanged since `14fe3ace50` ("tools: add simple vchan-socket-proxy"), and the full file is byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`; sibling `tools/libs/vchan/io.c` has `XSA-86` and `XSA-155` (shared ring double-fetch class).
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-01`, r44 counterpart of this file) already records the `discard_buffers()` unbounded loop on `r44`; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43` (0 diff lines).

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:discard_buffers -k 8`: top hits are `vchan_wr`, `data_loop` (same unbounded loop pattern at `370-404`), and `tools/libs/vchan/io.c` (`libxenvchan_read`, `libxenvchan_recv`, `libxenvchan_send`, `libxenvchan_buffer_space`, `libxenvchan_close`).
  - `xenidx.py query --tree r43 "while loop draining libxenvchan data_ready or shared ring without iteration bound" -k 8`: returned `io.c:libxenvchan_recv/read/raw_get_data_ready/libxenvchan_data_ready/libxenvchan_wait/do_recv` and `vchan-socket-proxy.c:data_loop`.
  - Also inspected uninstalled example `tools/vchan/node-select.c:169-175`: has the same unbounded `while (libxenvchan_data_ready(ctrl) && outsiz < BUFSIZE)` loop (not installed in Qubes, `tools-selection.tsv`).

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `--mode`: Qubes dom0 default is client mode (no `-m` flag in `tools/libs/light/libxl_dm.c:2666-2672`); guest/stubdom cannot change it.
  - `--verbose`: off by default in `libxl_dm.c:2666-2672`; not required for this defect.

- **Ratings:**
  - `defect: high` — missing loop bound and double-fetch error handling over peer-writable shared ring memory directly produce a permanent 100%-CPU livelock or daemon exit.
  - `trigger under Qubes defaults: high` — any compromised HVM stub domain directly writes its own shared vchan ring page and triggers `discard_buffers()` on demand.

---

## LEAD X43-0082-02 | tools/vchan/vchan-socket-proxy.c:355 | Unconditional blocking `libxenvchan_wait()` after `vchan_wr()` on socket EOF hangs dom0 proxy indefinitely

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2666-2693`) -> `main()` (`423`) -> `accept()` (`537`) -> `connect_vchan()` (`546`) -> `data_loop()` (`561`).
  2. A dom0 QMP client writes data to the UNIX socket (buffered into `inbuf` with `insiz > 0` because the stubdom has not yet drained enough write-ring space) and closes the UNIX socket (EOF).
  3. `select()` reports `state->input_fd` readable (`322,344`), `read()` returns `0` (`345,350`), and execution enters `while (insiz)` at `353-356`.

- **Attacker control and what goes wrong:**
  The stubdom controls `ctrl->write.shr->cons` (how much write-ring space is available) and whether it ever sends an event channel notification to dom0.

  ```c
  // tools/vchan/vchan-socket-proxy.c:350-363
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

  Consequences:
  - `shown`: **Unconditional hang even after draining `insiz` to 0**: Line `355` calls `libxenvchan_wait(state->ctrl)` (`tools/libs/vchan/io.c:199-206`, blocking in `xenevtchn_pending(ctrl->event)`) unconditionally after `vchan_wr(state->ctrl)`, without re-checking `if (!insiz) break;`. Even if `vchan_wr()` successfully wrote all remaining bytes and set `insiz = 0`, dom0 blocks forever waiting for an event channel notification from the stubdom.
  - `shown`: **Indefinite hang when stubdom refuses to drain the write ring**: If the stubdom leaves the write ring full (or sets `wr_prod - wr_cons > wr_ring_size` so `raw_get_buffer_space()` returns `0`) and never clears `srv_live` or stops notifying, `insiz` stays `> 0` and `libxenvchan_wait()` blocks indefinitely (or if stubdom floods notifications while ring stays full, spins forever).
  - `shown`: While stuck at line `355`, `state->input_fd` is never closed, `data_loop()` never returns to `main()`, `libxenvchan_close()` is never called, and all subsequent dom0 QMP clients block behind `listen(fd, 5)` until their QMP timeouts expire.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with default PV64 Linux stub domain.
  - Config: default Qubes 4.3 (`libxl_dm.c:2666-2693`).
  - XSM: off by default; irrelevant to event channel silence.
  - Condition: `insiz > 0` at the moment the dom0 QMP client closes the UNIX socket (trivially arranged by the stubdom holding the write ring full while the client sends its last QMP command and disconnects, e.g. on timeout or close).
  - Could not establish: whether any dom0 caller (`libxl` / `libvirtd`) waits without a timeout on a subsequent QMP connect to a hung `vchan-socket-proxy` during domain lifecycle actions (such as PCI/device detach or shutdown).

- **Decisive observation for a lab test:**
  Connect a UNIX client to dom0 `vchan-socket-proxy`, have the stubdom hold the vchan write ring full while the client sends bytes and closes the socket (EOF), then either (a) free the ring without sending a further evtchn notification or (b) keep the ring full and silent: observe `vchan-socket-proxy` permanently blocked in `read()` on `/dev/xen/evtchn` (`libxenvchan_wait()` from line `355`) and rejecting/stalling all subsequent UNIX socket connections.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 294,407:tools/vchan/vchan-socket-proxy.c` shows lines `353-356` unchanged since `14fe3ace50`; file is byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-02`, r44 counterpart) already records this defect on `r44`; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43`.

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 8`: returned `main`, `discard_buffers`, `connect_vchan`, and `tools/libs/vchan/io.c` read/recv helpers.
  - `xenidx.py query --tree r43 "blocking libxenvchan_wait or event channel wait inside flush or disconnect loop" -k 8`: returned `libxl_event.c:libxl__ev_evtchn_wait`, `io.c:libxenvchan_wait`, `libxl_dom_suspend.c:domain_suspend_common_wait_guest_evtchn`, and `io.c:libxenvchan_send` (none share this unconditional post-flush wait bug).
  - Uninstalled example `tools/vchan/node-select.c:153-156` has the exact same `while (insiz) { vchan_wr(); libxenvchan_wait(ctrl); }` bug (not installed in Qubes).

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `--mode`: dom0 default client mode (`libxl_dm.c:2666-2672`); guest/stubdom cannot change it.

- **Ratings:**
  - `defect: high` — unconditional blocking wait after draining `insiz` (and unbounded wait on peer consumption) guarantees a permanent hang of the proxy daemon.
  - `trigger under Qubes defaults: high` — stubdom directly controls write-ring consumption and event channel notifications whenever a dom0 QMP client closes its socket.

---

## LEAD X43-0082-03 | tools/vchan/vchan-socket-proxy.c:377 | Reconnect marker parsed in dom0 client mode and stale `outbuf`/`inbuf` carried across QMP sessions

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` in **client** mode with `--reconnect-marker=1` (`tools/libs/light/libxl_dm.c:2668`, added by Qubes Patch 610 / upstream `0608-tools-libxl-enable-in-band-reconnect-marker-for-stub.patch`).
  2. `main()` (`456-463`) sets global `reconnect_marker_value = 1`, enters the client loop (`534-569`), accepts QMP client #1 (`537`), calls `connect_vchan()` (`546`), writes the 1-byte marker (`555`), and enters `data_loop(&state)` (`561`).
  3. Inside `data_loop()`, bytes sent by the stubdom over vchan are read at `371` and checked against `reconnect_marker_value` at `377-400` (added by Qubes Patch 609, `6d01d3ddd4`).

- **Attacker control and what goes wrong:**
  `usage()` (`58-60`) and commit `6d01d3ddd4` explicitly define `--reconnect-marker=value` as **`send(client)/expect(server)`**: the client sends the marker byte, and only the server expects it to detect quick client reconnects. However, `data_loop()` has no `is_server` flag and applies the server-side marker-detection and buffer-carryover logic in **dom0 client mode** as well. Furthermore, neither `data_loop()` (`362`, `398`) nor `main()` (`561-569`) resets `outsiz` or `insiz` between client connections.

  ```c
  // tools/vchan/vchan-socket-proxy.c:377-403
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
            outsiz += ret;
            socket_wr(state->output_fd);
            just_connected = false;
  ```

  ```c
  // tools/vchan/vchan-socket-proxy.c:561-569
            if (data_loop(&state) != 0)
                break;
            /* don't reconnect if output was stdout */
            if (strcmp(socket_path, "-") == 0)
                break;

            libxenvchan_close(state.ctrl);
            state.ctrl = NULL;
  ```

  Consequences:
  - `shown`: **Client-mode misinterpretation & cross-session `outbuf` injection**: In dom0 client mode, if the stubdom sends byte `0x01` followed by up to 8191 bytes (not as the sole first byte when `just_connected == true`), `data_loop()` discards earlier buffered bytes, moves the trailing bytes to `outbuf[0..newsiz-1]`, sets `outsiz = newsiz`, closes QMP client #1's UNIX socket (also double-closing `input_fd == output_fd` at `394-397`), and returns `0`. `main()` closes `state.ctrl`, accepts QMP client #2, opens a new vchan, and calls `data_loop()` with `outsiz == newsiz` still populated. On the first `select()`, `socket_wr()` immediately writes session #1's leftover stubdom bytes to QMP client #2 before any data from session #2's vchan.
  - `shown`: **Stale `inbuf` (`insiz`) carried across sessions**: Lines `391-398` do not clear `insiz`. If QMP client #1 had unsent command bytes buffered in `inbuf` when the stubdom triggered the reconnect-marker exit, those bytes remain in `inbuf` and are transmitted on session #2's vchan (potentially interleaved with or ahead of QMP client #2's commands).
  - `shown`: **Stale `outbuf` (`outsiz`) carried across normal socket EOF (`350-363`)**: Even without a reconnect marker, when QMP client #1 closes its UNIX socket (`ret == 0`), `data_loop()` breaks at `362` without clearing `outsiz`, so any buffered stubdom bytes in `outbuf` are delivered to QMP client #2.
  - `shown`: **Spurious `just_connected = false` on `ret == 0` (`371,403`)**: If a shared-ring race causes `libxenvchan_read()` to return `0`, line `403` still clears `just_connected`, preventing initial marker stripping on the actual first byte.
  - `inferred`: Because `vchan-socket-proxy` serves one `(dm_domid, guest_domid)` pair, cross-session buffer carryover corrupts QMP stream framing and lets a compromised stubdom pre-stage responses for the next `libxl` QMP client (note: a compromised stubdom already controls the QMP endpoint itself, so the security boundary impact is QMP desynchronization/spoofing across `libxl` reconnects rather than cross-domain leakage).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with default PV64 Linux stub domain.
  - Config: `--reconnect-marker=1` is unconditionally passed by Qubes `libxl` (`tools/libs/light/libxl_dm.c:2668`, Patch 610) to dom0's client-mode `vchan-socket-proxy` (Patch 609).
  - XSM: off by default; not involved.
  - Could not establish: whether any legitimate QEMU QMP payload contains `0x01`, though a compromised stubdom sends arbitrary bytes on `qmp-vchan`.

- **Decisive observation for a lab test:**
  With dom0 `vchan-socket-proxy --reconnect-marker=1` (client mode), connect QMP client #1, send `\x01INJECTED\r\n` from the stubdom vchan server, observe client #1 disconnected immediately, then connect QMP client #2 with the stubdom sending nothing on session #2: observe QMP client #2 immediately receives `INJECTED\r\n` from dom0's `outbuf`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 294,407:tools/vchan/vchan-socket-proxy.c` shows `6d01d3ddd4` ("vchan-socket-proxy: add reconnect marker support") is the most recent commit touching these lines; file is byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-03`, r44 counterpart) already records this defect on `r44`; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43` (Patch 607 on `r44` = Patch 609 on `r43`).

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 8` and `similar ...:main -k 8`: no other file in `r43` implements reconnect-marker parsing (`grep -rn reconnect-marker` matched only `libxl_dm.c:2668` and `vchan-socket-proxy.c`).
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c` carries the same reconnect-marker code (running in server mode inside the stubdom, where it still leaves `insiz` uncleared at lines `391-398` and double-closes at `394-397`).

- **Optional features, modes, and parameters:**
  - `--reconnect-marker=1`: Qubes default enabled unconditionally for all Linux stubdoms in `tools/libs/light/libxl_dm.c:2668` (`qubes-vmm-xen` Patch 610 / `0608`); guest/stubdom cannot change it.
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Qubes Patch 609 executes server-only marker parsing in dom0 client mode and fails to reset global `outbuf`/`inbuf` state across connections.
  - `trigger under Qubes defaults: high` — `--reconnect-marker=1` is enabled by default in dom0 client mode and the stubdom controls all bytes read from vchan.

---

## LEAD X43-0082-04 | tools/vchan/vchan-socket-proxy.c:546 | Uninitialized `state.ctrl->blocking` bitfield never cleared, deterministically set to 1 via `watch_ret` heap reuse in `connect_vchan()`

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2666-2693`) -> `main()` (`423`).
  2. On each UNIX socket connection (`537`), `main()` calls `state.ctrl = connect_vchan(domid, vchan_path)` (`546`).
  3. Inside `connect_vchan()` (`226-277`), `xs_read_watch(xs, &watch_num)` (`255`) allocates `watch_ret` via `malloc(sizeof(char*) * 2 + msg->hdr.len)` (`tools/libs/store/xs.c:1130`), copies the XenStore watch path starting at byte offset `16` (`xs.c:1137-1138`), line `257` calls `free(watch_ret)`, and line `258` immediately calls `libxenvchan_client_init(NULL, domid, path)` (`tools/libs/vchan/init.c:413`).
  4. `libxenvchan_client_init()` (`init.c:416-430`) allocates `struct libxenvchan` via `malloc(sizeof(struct libxenvchan))` (88 bytes on x86_64) and sets `ctrl->is_server = 0` without initializing `ctrl->blocking`. Neither `connect_vchan()` nor `main()` initializes `state.ctrl->blocking`. (The same omission affects `libxenvchan_server_init()` at `main:477` / `init.c:338-346`.)

- **Attacker control and what goes wrong:**
  The stubdom controls child XenStore keys under `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan`, which fire watch events in `connect_vchan()`.

  ```c
  // tools/vchan/vchan-socket-proxy.c:255-260
    while ((watch_ret = xs_read_watch(xs, &watch_num))) {
        /* don't care about exact which fired the watch */
        free(watch_ret);
        ctrl = libxenvchan_client_init(NULL, domid, path);
        if (ctrl)
            break;
  ```

  ```c
  // tools/vchan/vchan-socket-proxy.c:546-556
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

  ```c
  // tools/libs/vchan/init.c:416,425-429 (callee in r43)
	struct libxenvchan *ctrl = malloc(sizeof(struct libxenvchan));
	...
	ctrl->ring = NULL;
	ctrl->event = NULL;
	ctrl->gnttab = NULL;
	ctrl->write.order = ctrl->read.order = 0;
	ctrl->is_server = 0;
  ```

  Layout verification on x86_64 (`tools/include/libxenvchan.h:70-94`, `tools/libs/store/xs.c:1130-1138`):
  - `struct libxenvchan` is 88 bytes (`0x60` glibc tcache bin, serving 73..88-byte requests). The bitfield word `{ is_server:1; server_persist:1; blocking:1; }` starts at byte offset 28 (`blocking` is bit 2 = mask `0x04`).
  - `watch_ret` holds `ret[0]` (8 B) + `ret[1]` (8 B) + `path` string + NUL + `"path"` + NUL. Byte offset 28 of `watch_ret` is `path[12]`. For every Qubes domain path `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan/...`, index 12 is `'n'` (`0x6e`, bit 2 = `1`).
  - For Qubes' normal child key `.../qmp-vchan/event-channel` (54+ bytes -> `16 + 54 + 1 + 4 + 1 = 76..86` bytes) or any stubdom-written child key of 10..25 bytes under `qmp-vchan/`, `watch_ret` is allocated from and freed into the `0x60` tcache bin at `257`, and immediately popped by `malloc(88)` at `init.c:416`. `ctrl->is_server = 0` clears only bit 0, leaving byte 28 = `0x6e` -> **`ctrl->blocking == 1`**.

  Consequences:
  - `shown`: **Indefinite blocking hangs in `main:555`, `vchan_wr:108`, `data_loop:371`, and `discard_buffers:287`**: Because `vchan-socket-proxy` assumes non-blocking vchan operations inside its single-threaded `select()` loop, `ctrl->blocking == 1` routes `libxenvchan_write()` (`io.c:259-273`) and `libxenvchan_read()` (`io.c:330-344`) into blocking `libxenvchan_wait()` loops. A stubdom that holds the write ring full (or corrupts `wr_cons` so `avail == 0`) or races `rd_prod == rd_cons` hangs dom0 `vchan-socket-proxy` indefinitely until `srv_live` drops or the stubdom dies.
  - `shown`: **Exposes `tools/libs/vchan/io.c:266` blocking-mode underflow path**: With `ctrl->blocking == 1`, `libxenvchan_write()` enters the `while (1)` loop where `pos += do_send(...)` adds signed `-1` directly to `size_t pos` if `send_notify()` fails.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with default PV64 Linux stub domain.
  - Config: default Qubes 4.3 (`libxl_dm.c:2666-2693`) running on glibc x86_64.
  - XSM: off by default; stubdom already owns `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan`.
  - Could not establish: exact glibc tcache state on every single reconnect iteration without a live run, though `free(watch_ret)` immediately precedes `malloc(sizeof(*ctrl))` with zero intervening allocations.

- **Decisive observation for a lab test:**
  Run dom0 `vchan-socket-proxy` against a stubdom that triggers a watch event on `.../qmp-vchan/event-channel` (or a 12-byte child key) before `libxenvchan_client_init()` succeeds, inspect `state.ctrl->blocking` (or fill the write ring before line `555`/`108`): observe `state.ctrl->blocking == 1` and `vchan-socket-proxy` blocking inside `libxenvchan_write()` -> `libxenvchan_wait()` instead of returning `0`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): unchanged in both `tools/vchan/vchan-socket-proxy.c` and `tools/libs/vchan/init.c`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c` or `tools/libs/vchan/init.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `audit/phase2/stubdom-virt.md:108` noted `ctrl->blocking` unset, `earlier-reviews.tsv` cites `RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md`, and `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-04`, r44 counterpart) records the exact `watch_ret` tcache reuse path on `r44`; no submitted PR in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  Both `tools/vchan/vchan-socket-proxy.c` and `tools/libs/vchan/init.c` are byte-identical between `r43` and `r44` (`r43-delta.tsv`: 0 changed lines on both).

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:connect_vchan -k 8` and `xenidx.py query --tree r43 "libxenvchan_client_init or libxenvchan_server_init malloc struct without initializing blocking bitfield" -k 8`: returned `tools/libs/vchan/init.c:libxenvchan_client_init` (`413-479`) and `libxenvchan_server_init` (`329-380`), both of which omit initializing `ctrl->blocking`.
  - `grep -rn 'blocking' r43/tools/vchan/ r43/tools/libs/vchan/`: only `tools/vchan/node.c:158` sets `ctrl->blocking = 1`; uninstalled `tools/vchan/node-select.c:117-119` also leaves `ctrl->blocking` uninitialized.

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `--mode`: dom0 default client mode (`libxl_dm.c:2666-2672`); server mode (`main:477`) also leaves `blocking` uninitialized.

- **Ratings:**
  - `defect: high` — uninitialized bitfield read on every `libxenvchan_read`/`libxenvchan_write` call, deterministically flipped to `1` by `free(watch_ret)` right before `malloc(88)` in `connect_vchan()`.
  - `trigger under Qubes defaults: high` — occurs with Qubes' own `.../qmp-vchan/event-channel` XenStore watch path or any stubdom-created 10..25-byte child key.

---

## LEAD X43-0082-05 | tools/vchan/vchan-socket-proxy.c:364 | `read()` returning `-1` on `EAGAIN` decrements `insiz` to `-1`, causing `SIZE_MAX` `libxenvchan_write()` OOB dom0 memory leak and crash

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` (`tools/libs/light/libxl_dm.c:2666-2693`) -> `main()` (`423`) -> `set_nonblocking(state.input_fd, 1)` (`544`) -> `data_loop(&state)` (`561`).
  2. `select()` reports `state->input_fd` readable (`322,344`), and line `345` calls `ret = read(state->input_fd, inbuf + insiz, BUFSIZE - insiz)`.
  3. If `read()` returns `-1` with `errno == EAGAIN`, execution falls through `346` and `350` to `364-366` and into `vchan_wr(state->ctrl)` (`103-119`).

- **Attacker control and what goes wrong:**
  `state->input_fd` is explicitly non-blocking (`544`). Line `346` intentionally tolerates `errno == EAGAIN` without exiting, yet line `364` tests `if (ret)` instead of `if (ret > 0)`.

  ```c
  // tools/vchan/vchan-socket-proxy.c:344-350, 364-366
        if (FD_ISSET(state->input_fd, &rfds)) {
            ret = read(state->input_fd, inbuf + insiz, BUFSIZE - insiz);
            if (ret < 0 && errno != EAGAIN)
                exit(1);
            if (verbose)
                fprintf(stderr, "from-unix: %.*s\n", ret, inbuf + insiz);
            if (ret == 0) {
                ...
            }
            if (ret)
                insiz += ret;
            vchan_wr(state->ctrl);
        }
  ```

  ```c
  // tools/vchan/vchan-socket-proxy.c:106-118
    if (!insiz)
        return;
    ret = libxenvchan_write(ctrl, inbuf, insiz);
    if (ret < 0) {
        fprintf(stderr, "vchan write failed\n");
        exit(1);
    }
    if (verbose)
        fprintf(stderr, "wrote %d bytes to vchan\n", ret);
    if (ret > 0) {
        insiz -= ret;
        memmove(inbuf, inbuf + ret, insiz);
    }
  ```

  Consequences:
  - `shown`: **Out-of-bounds read and up to 1 MiB dom0 memory disclosure to stubdom**: When `insiz == 0` and `read()` returns `-1` (`EAGAIN`), `insiz` becomes `-1`. Line `366` calls `vchan_wr()`, where `if (!insiz)` is false and `libxenvchan_write(ctrl, inbuf, insiz)` converts `int -1` to `size_t SIZE_MAX`. Inside `libxenvchan_write()` (`tools/libs/vchan/io.c:275-280`, non-blocking), `avail` is up to `wr_ring_size(ctrl)` (up to `MAX_RING_SIZE = 1 MiB`, controlled by stubdom's `left_order` in `init.c:151,155`), `size` is clamped to `avail`, and `do_send()` copies `avail` bytes starting at `inbuf` (reading past the 8192-byte `inbuf` into adjacent dom0 BSS/data/heap) directly into the stubdom's shared vchan ring.
  - `shown`: **Out-of-bounds `memmove()` crash or `inbuf[-1]` write**: When `libxenvchan_write()` returns `ret = avail > 0`, `vchan_wr:116-117` computes `insiz -= ret` (`-1 - avail`) and passes a negative `int` converted to `size_t` to `memmove(inbuf, inbuf + ret, insiz)`, corrupting memory / crashing dom0 `vchan-socket-proxy`. If `avail == 0` (ring full), the next `select()` iteration sees `insiz != BUFSIZE` (`-1 != 8192`) and calls `read(state->input_fd, inbuf - 1, 8193)`, writing before `inbuf`.
  - `shown`: **Unbounded `%.*s` read if `-v` is enabled**: Line `349` passes `ret == -1` as precision to `%.*s`, which glibc treats as omitted precision and reads `inbuf + insiz` until a NUL byte.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with PV64 Linux stub domain (dom0 runs `vchan-socket-proxy` client mode).
  - Config: default Qubes 4.3 (`-v` is off in dom0 `libxl_dm.c:2666-2672`, on in stubdom `rootfs/init:212`).
  - Critical precondition: `read()` on `state->input_fd` must return `-1` with `errno == EAGAIN` immediately after `select()` marked it readable. On an exclusive local dom0 `AF_UNIX` `SOCK_STREAM` fd accepted by a single-threaded process, Linux `unix_stream_read_generic()` normally returns data or EOF once `select()` reports readiness; the stubdom has no direct way to drain `state->input_fd` or force `EAGAIN` on it.
  - Could not establish: any Linux kernel path where a stubdom can reliably induce a spurious `select()` wakeup + `EAGAIN` on dom0's local `AF_UNIX` QMP socket.

- **Decisive observation for a lab test:**
  Inject or induce a single `read()` returning `-1` (`EAGAIN`) on `state->input_fd` when `insiz == 0` (for example via a second reader on a shared fd or fault injection): observe `insiz` become `-1`, `libxenvchan_write()` transmit `wr_ring_size` bytes past `inbuf` to the peer vchan, and `vchan_wr()` crash/abort in `memmove()`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): unchanged since `14fe3ace50`; byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **Already tracked** in `audit/phase2/stubdom-virt.md:41-54` (`F3 LOW`), `work/XK-e2e2/kits/xen-vchan-socket-proxy-eagain/` (reproduced with a second reader on a shared fd, `*** buffer overflow detected ***`), and `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-05`, r44 counterpart); not merged upstream.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43`.

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:data_loop -k 8` and `xenidx.py query --tree r43 "nonblocking read returning -1 with EAGAIN added to buffer size or length" -k 8`: checked `tools/xenstored/posix.c:readfd` (`205-225`, sets `rc = 0; break;` on `EAGAIN` — clean), `tools/libs/light/libxl_event.c:libxl__self_pipe_eatall` (`1774-1787`, returns `0` on `EWOULDBLOCK` — clean), `tools/libs/vchan/io.c:libxenvchan_read` (checked — different mechanism).
  - Uninstalled example `tools/vchan/node-select.c:150-161` has the exact same `if (ret < 0 && errno != EAGAIN) exit(1); ... if (ret) insiz += ret;` bug (not installed in Qubes).

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `--verbose`: off in dom0 (`libxl_dm.c:2666-2672`); only affects line `349`, not the `insiz += -1` bug at `365`.

- **Ratings:**
  - `defect: high` — clear signedness/error-handling bug causing up to 1 MiB OOB read into the peer's vchan ring plus OOB `memmove()` / `inbuf[-1]` write.
  - `trigger under Qubes defaults: low` — requires `read()` to return `EAGAIN` immediately after `select()` on an exclusive single-reader local dom0 `AF_UNIX` `SOCK_STREAM` fd, which an untrusted stubdom cannot directly provoke under normal Linux semantics.

---

## LEAD X43-0082-06 | tools/vchan/vchan-socket-proxy.c:127 | Unhandled `SIGPIPE`, peer-triggerable `exit(1)` in `socket_wr()` / `vchan_wr()` / `data_loop()`, and non-blocking `EAGAIN` busy-spin

- **Path from attacker to the line:**
  1. Dom0 `libxl__exec()` explicitly resets `signal(SIGPIPE, SIG_DFL)` (`tools/libs/light/libxl_exec.c:89`) before executing `vchan-socket-proxy` (`libxl_dm.c:2693`).
  2. `main()` (`423`) never installs `SIG_IGN` for `SIGPIPE`, enters its persistent client loop (`512-570`), accepts a dom0 QMP client (`537`), and enters `data_loop()` (`561`).
  3. Inside `data_loop()`, `socket_wr(state->output_fd)` is called at `333`, `369`, and `402`; `vchan_wr(state->ctrl)` is called at `341`, `354`, and `366`; `libxenvchan_read()` is called at `371`.

- **Attacker control and what goes wrong:**
  `vchan-socket-proxy` is designed to stay running across multiple sequential dom0 QMP connections for the lifetime of the HVM guest (`usage:64-66`, `main:512-570`). Yet peer-induced disconnects or backpressure cause immediate process termination or a 100%-CPU spin:

  ```c
  // tools/vchan/vchan-socket-proxy.c:108-112 (vchan_wr)
    ret = libxenvchan_write(ctrl, inbuf, insiz);
    if (ret < 0) {
        fprintf(stderr, "vchan write failed\n");
        exit(1);
    }
  ```

  ```c
  // tools/vchan/vchan-socket-proxy.c:121-133 (socket_wr)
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
  // tools/vchan/vchan-socket-proxy.c:329-339 (data_loop)
            if (!libxenvchan_is_open(state->ctrl)) {
                if (verbose)
                    fprintf(stderr, "vchan client disconnected\n");
                while (outsiz)
                    socket_wr(state->output_fd);
                close(state->output_fd);
                state->output_fd = -1;
                close(state->input_fd);
                state->input_fd = -1;
                discard_buffers(state->ctrl);
                break;
            }
  ```

  Consequences:
  - `shown`: **Unhandled `SIGPIPE` / `EPIPE` daemon kill (`socket_wr:126-128`)**: If the stubdom streams unsolicited bytes over vchan (`outsiz > 0`) right as a dom0 QMP client closes its UNIX socket, `write()` on line `126` (lacking `MSG_NOSIGNAL` and with `SIGPIPE == SIG_DFL` from `libxl_exec.c:89`) immediately kills `vchan-socket-proxy` with `SIGPIPE`. Even if `SIGPIPE` were ignored, `errno == EPIPE` or `ECONNRESET` (or `EINTR`) hits `if (ret < 0 && errno != EAGAIN) exit(1)` at `127-128`, permanently killing the persistent dom0 proxy daemon and leaving a stale UNIX socket file on disk.
  - `shown`: **Peer-triggerable `exit(1)` on `srv_live == 0` (`vchan_wr:109-112`, `data_loop:373-374`)**: If the stubdom sets `srv_live = 0` in shared memory while dom0 has `insiz > 0` (at `341`, `354`, or `366`), `libxenvchan_write()` returns `-1` (`io.c:257-258`) and `vchan_wr()` calls `exit(1)`, killing the proxy daemon instead of returning an error so `data_loop()` can close the session and continue listening. Likewise, racing `srv_live = 0` + `rd_prod == rd_cons` between `370` and `371` causes `libxenvchan_read()` to return `-1` and hit `exit(1)` at `374`.
  - `shown`: **100%-CPU `EAGAIN` busy-spin (`data_loop:332-333`)**: Unlike its ancestor `tools/vchan/node-select.c:177` (which called `set_nonblocking(1, 0)` before draining `outsiz`), `data_loop:332-333` loops `while (outsiz) socket_wr(state->output_fd)` while `output_fd` remains `O_NONBLOCK`. If the stubdom fills the UNIX socket's kernel send buffer (`outsiz > 0`, `write()` returns `EAGAIN`) and sets `srv_live = 0`, dom0 `vchan-socket-proxy` spins at 100% CPU calling non-blocking `write()` until the dom0 QMP client drains or closes the socket (and on close, kills the proxy via `SIGPIPE`/`EPIPE`).
  - `inferred`: Once `vchan-socket-proxy` exits, all future dom0 `libxl` QMP connects to `/var/run/xen/qmp-libxl-<guest_domid>` fail with `ECONNREFUSED` (note: a compromised stubdom already controls QEMU, so breaking its own QMP channel mainly degrades dom0 management/hotplug/cleanup for that guest, plus burns dom0 CPU during the `EAGAIN` spin).

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with default PV64 Linux stub domain.
  - Config: default Qubes 4.3 (`libxl_dm.c:2666-2693`, `libxl_exec.c:89` resets `SIGPIPE` to `SIG_DFL`).
  - XSM: off by default; not involved.
  - Could not establish: whether `libxl` ever restarts a dead `vchan-socket-proxy` (inspection of `libxl_dm.c:2636-2745` shows `spawn_qmp_proxy` runs only once at stubdom creation).

- **Decisive observation for a lab test:**
  (a) Have a stubdom continuously stream bytes over vchan while a dom0 client connects to the UNIX socket and immediately closes it: observe `vchan-socket-proxy` terminate via `SIGPIPE` (status 141) or `exit(1)`, leaving the socket path dead with `ECONNREFUSED`. (b) Have a stubdom fill the UNIX socket buffer while the dom0 client stops reading, then clear `srv_live = 0`: observe `vchan-socket-proxy` spinning at 100% CPU in `write()` returning `EAGAIN` at `data_loop:332-333`. (c) Clear `srv_live = 0` while dom0 writes to `input_fd`: observe `"vchan write failed"` and `exit(1)`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 103,133:tools/vchan/vchan-socket-proxy.c` shows `vchan_wr()` and `socket_wr()` unchanged since `14fe3ace50`; file is byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-06`, r44 counterpart) already records the `SIGPIPE`/`socket_wr`/`EAGAIN` spin on `r44`; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43`.

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:socket_wr -k 8` and `similar ...:vchan_wr -k 8`, plus `xenidx.py query --tree r43 "write to unix socket exits process on EPIPE or peer disconnect in select loop" -k 8`: checked `tools/xenstored/posix.c:writefd` (`189-203`, handles `EAGAIN` -> `0`, retries `EINTR`, returns error to caller without exiting — clean), `tools/libs/light/libxl_event.c:libxl__self_pipe_wakeup` (`1758-1772`, retries `EINTR`, handles `EWOULDBLOCK` — clean), `tools/console/client/main.c:write_sync` (`56-70`, returns `false` on error — single-session interactive CLI).
  - Uninstalled `tools/vchan/node-select.c:56-84` is single-session and calls `set_nonblocking(1, 0)` before draining `outsiz` (`177`).

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `SIGPIPE`: reset to `SIG_DFL` by `libxl__exec()` (`tools/libs/light/libxl_exec.c:89`); guest/stubdom cannot change it.

- **Ratings:**
  - `defect: high` — persistent multi-connection proxy leaves `SIGPIPE` unhandled, exits on routine peer/socket disconnects, and busy-spins on non-blocking `EAGAIN`.
  - `trigger under Qubes defaults: high` — stubdom directly triggers all three paths via normal vchan writes and `srv_live`.

---

## LEAD X43-0082-07 | tools/vchan/vchan-socket-proxy.c:555 | Failed 1-byte reconnect-marker write breaks out of `main()` daemon loop and permanently exits dom0 proxy with status 0

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode with `--reconnect-marker=1` (`tools/libs/light/libxl_dm.c:2666-2693`).
  2. In `main()` (`534-560`), whenever a dom0 QMP client connects via `accept()` (`537`) and `connect_vchan()` returns `state.ctrl` (`546`), line `552` checks `reconnect_marker_value != -1` (true under Qubes defaults) and line `555` executes `libxenvchan_write(state.ctrl, marker_buf, 1)`.

- **Attacker control and what goes wrong:**
  The stubdom owns the shared vchan ring mapped by `connect_vchan()` and controls `ctrl->ring->srv_live`, `ctrl->write.shr->prod`, and `ctrl->write.shr->cons` at the moment line `555` executes.

  ```c
  // tools/vchan/vchan-socket-proxy.c:552-560 (added by Qubes Patch 609 / 6d01d3ddd4)
            if (reconnect_marker_value != -1) {
                const char marker_buf[] = { reconnect_marker_value };

                if (libxenvchan_write(state.ctrl, marker_buf, sizeof(marker_buf))
                        != sizeof(marker_buf)) {
                    fprintf(stderr, "failed to send reconnect marker\n");
                    break;
                }
            }
  ```

  Consequences:
  - `shown`: **Permanent daemon exit with status 0 (`555-559,581`)**: When `state.ctrl->blocking == 0`, if the stubdom has `srv_live == 0`, or leaves the write ring full (`wr_prod - wr_cons == wr_ring_size`), or sets corrupted indexes (`wr_prod - wr_cons > wr_ring_size` so `raw_get_buffer_space()` returns `0`), `libxenvchan_write()` returns `-1` or `0` (`!= 1`). Instead of closing only the active connection (`state.ctrl` and `state.input_fd`) and continuing the `for (;;)` loop, line `558` executes `break;` with `ret == 0` (line `510`), double-closes `state.output_fd`/`state.input_fd` (`572-575`), closes `socket_fd`, and exits the dom0 `vchan-socket-proxy` daemon permanently with exit code `0`.
  - `shown`: **Indefinite hang if `state.ctrl->blocking == 1` (combined with `LEAD X43-0082-04`)**: If `state.ctrl->blocking` is `1`, a full or corrupted write ring with `srv_live == 1` causes line `555` to block forever inside `libxenvchan_write()` -> `libxenvchan_wait()`.

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with default PV64 Linux stub domain.
  - Config: `--reconnect-marker=1` is unconditionally passed by Qubes `libxl` (`libxl_dm.c:2668`).
  - XSM: off by default; not involved.
  - Could not establish: whether `libxl` notices exit status `0` of a detached `vchan-socket-proxy` (`qmp-proxy-pid` is only killed at domain destroy).

- **Decisive observation for a lab test:**
  With dom0 `vchan-socket-proxy --reconnect-marker=1` (client mode, `ctrl->blocking == 0`), have the stubdom publish a vchan ring whose write ring is initialized full (`left.prod = 1024, left.cons = 0` for order 10) or `srv_live = 0`, then connect a dom0 client to the UNIX socket: observe `"failed to send reconnect marker"` in the logfile and `vchan-socket-proxy` exit immediately with status `0`, leaving `/var/run/xen/qmp-libxl-<guest_domid>` dead (`ECONNREFUSED`).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 423,582:tools/vchan/vchan-socket-proxy.c` shows `6d01d3ddd4` ("vchan-socket-proxy: add reconnect marker support") introduced lines `552-560` and they remain unchanged; file is byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/FINDINGS.md` (`LEAD X44-0247-07`, r44 counterpart) already records this defect on `r44`; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43`.

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:main -k 8`: no other file in `r43` sends a reconnect marker (`grep -rn reconnect-marker` matches only `libxl_dm.c:2668` and `vchan-socket-proxy.c`).

- **Optional features, modes, and parameters:**
  - `--reconnect-marker=1`: Qubes default enabled unconditionally in `tools/libs/light/libxl_dm.c:2668`; guest/stubdom cannot change it.
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.

- **Ratings:**
  - `defect: high` — error path in Qubes Patch 609 breaks out of the persistent daemon loop (with exit code `0`) on a trivially peer-controlled 1-byte non-blocking write failure.
  - `trigger under Qubes defaults: high` — `--reconnect-marker=1` is always enabled in dom0 and the stubdom controls the write ring state on every QMP connection.

---

## LEAD X43-0082-08 | tools/vchan/vchan-socket-proxy.c:255 | `connect_vchan()` blocks indefinitely without timeout or client-close check and retries `libxenvchan_client_init()`/`xc_domain_getinfo_single()` without backoff on stubdom XenStore watch floods

- **Path from attacker to the line:**
  1. Dom0 `libxl` spawns `vchan-socket-proxy` in client mode (`tools/libs/light/libxl_dm.c:2666-2693`) -> `main()` (`423`).
  2. When a dom0 QMP client connects (`accept()` at `537`), `main()` calls `connect_vchan(domid, vchan_path)` (`546`), where `vchan_path` is `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan`.
  3. `connect_vchan()` watches `path` (`246`) and `@releaseDomain` (`250`), then enters `while ((watch_ret = xs_read_watch(xs, &watch_num)))` (`255-269`).

- **Attacker control and what goes wrong:**
  The untrusted stubdom (`dm_domid`) owns `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` in XenStore and can delete `ring-ref`, store invalid `ring-ref`/`event-channel` values, or continuously write child keys under `qmp-vchan/` to fire watch events at will.

  ```c
  // tools/vchan/vchan-socket-proxy.c:245-269
    /* wait for vchan server to create *path* */
    if (!xs_watch(xs, path, "path")) {
        fprintf(stderr, "xs_watch(%s) failed.\n", path);
        goto out;
    }
    if (!xs_watch(xs, "@releaseDomain", "release")) {
        fprintf(stderr, "xs_watch(@releaseDomain failed.\n");
        goto out;
    }

    while ((watch_ret = xs_read_watch(xs, &watch_num))) {
        /* don't care about exact which fired the watch */
        free(watch_ret);
        ctrl = libxenvchan_client_init(NULL, domid, path);
        if (ctrl)
            break;

        ret = xc_domain_getinfo_single(xc, domid, &dominfo);
        /* break the loop if domain is definitely not there anymore, but
         * continue if it is or the call failed (like EPERM) */
        if (ret == -1 && errno == ESRCH)
            break;
        if (ret == 0 && (dominfo.flags & XEN_DOMINF_dying))
            break;
    }
  ```

  Consequences:
  - `shown`: **Indefinite stall ignoring UNIX client disconnect**: `connect_vchan()` blocks in `xs_read_watch()` with no timeout and never monitors `state.input_fd` for client EOF. If the stubdom deletes or omits `ring-ref` while remaining alive, `connect_vchan()` stays blocked forever even after the dom0 QMP client times out and closes its socket; subsequent QMP clients pile up in `listen(fd, 5)` and never get accepted until the stubdom is destroyed.
  - `shown`: **Unthrottled XenStore/gntdev/evtchn/domctl retry amplification**: Because `xs_watch(xs, path, "path")` triggers on every write to `path` or any child under `path`, and line `256` does not filter the watch path or rate-limit retries, every stubdom write to a dummy child key while `ring-ref` is invalid/missing causes dom0 `vchan-socket-proxy` to immediately run `libxenvchan_client_init()` (opening a fresh XenStore connection via `xs_open(0)`, reading `ring-ref` and `event-channel`, optionally opening `/dev/xen/gntdev` and `/dev/xen/evtchn` and attempting interdomain bind + grant map, then tearing them down) followed by `xc_domain_getinfo_single()` (`XEN_DOMCTL_getdomaininfo` hypercall, lockless in `xen/common/domctl.c:379-384`), with zero backoff.
  - `inferred`: Sustained XenStore watch firing by a stubdom turns lightweight guest XenStore writes (bounded only by xenstored's per-domain quota/throttling) into repeated dom0 file-descriptor/socket/device open-close cycles and CPU/xenstored load.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube with default PV64 Linux stub domain.
  - Config: default Qubes 4.3 (`libxl_dm.c:2666-2693`).
  - XSM: off by default; stubdom already has write permissions on `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan`.
  - Could not establish: exact xenstored watch delivery rate limit per domain under Qubes 4.3 `xenstored` configuration, which caps the maximum amplification rate.

- **Decisive observation for a lab test:**
  Have a stubdom delete `.../qmp-vchan/ring-ref` (or set it to an invalid grant ref), connect and then close a dom0 UNIX socket client on `/var/run/xen/qmp-libxl-<guest_domid>`, and write repeatedly to `.../qmp-vchan/ping`: observe dom0 `vchan-socket-proxy` remain stuck inside `connect_vchan()` after the UNIX client has closed, executing `libxenvchan_client_init()` and `XEN_DOMCTL_getdomaininfo` on every watch event without returning to `accept()`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 226,292:tools/vchan/vchan-socket-proxy.c` shows `3b5201e8cf` (switching to `xc_domain_getinfo_single`), `20b65c15a3` (`xs_watch` check), and `14fe3ace50`; retry loop unchanged and byte-identical to `r43`.
  - `xsa-history.tsv`: no XSAs on `tools/vchan/vchan-socket-proxy.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `work/XF44-0247/LEDGER.tsv` mentioned the unthrottled retry in a note on `connect_vchan`, but did not file a separate lead; no submitted PR or issue in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` is byte-identical to `r43`.

- **Variants:**
  - `xenidx.py similar r43:tools/vchan/vchan-socket-proxy.c:connect_vchan -k 8`: returned `libxenvchan_client_init`, `main`, `init_xs_srv`, `libxenvchan_server_init`, `data_loop`.
  - `xenidx.py query --tree r43 "xs_read_watch loop retrying connection to guest domain without timeout or rate limit" -k 8`: checked `tools/console/daemon/io.c:handle_xs` (`1137-1159`, handles one watch event per `poll()` cycle rather than blocking in a synchronous `while (xs_read_watch)` loop) and `tools/libs/light/libxl_dom_suspend.c:suspend_common_wait_guest_watch` (`407-415`, event-driven callback with timeout).

- **Optional features, modes, and parameters:**
  - `linux-stubdom`: Qubes default `True` (`qubes-core-admin/templates/libvirt/xen.xml:196`); guest cannot change it.
  - `--mode`: dom0 default client mode (`libxl_dm.c:2666-2672`); `connect_vchan()` is only called in client mode.

- **Ratings:**
  - `defect: medium` — missing timeout, client-disconnect monitoring, and watch-retry backoff in a dom0 daemon watching a guest-writable XenStore subtree.
  - `trigger under Qubes defaults: high` — stubdom owns `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` and triggers `connect_vchan()` on any QMP connection.
