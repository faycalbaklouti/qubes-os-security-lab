# Security Audit Findings: Q44-G-0080

---

## LEAD Q44-G-0080-01 | qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:345 | EAGAIN from read() decrements insiz to -1, causing OOB fprintf read, SIZE_MAX libxenvchan_write, inbuf[-1] underflow, and OOB memmove

- **Trust boundary:** `compromised QEMU (seccomp-sandboxed in stubdom) -> vchan-socket-proxy (unsandboxed root in stubdom)` (`guest -> stubdom` sandbox-escape boundary; also exists in upstream Xen's identical `tools/vchan/vchan-socket-proxy.c` running in dom0 client mode against `libxl`).
- **Call chain:** `rootfs/init:212` (`vchan-socket-proxy --mode=server --reconnect-marker=1 --verbose 0 $device_model/qmp-vchan /tmp/qemu.qmp &`) -> `vchan-socket-proxy.c:main:523` (`connect_socket("/tmp/qemu.qmp")`, sets `O_NONBLOCK` at `:182`) -> `main:530` (`data_loop(&state)`) -> `data_loop:344-366` -> `vchan_wr:103-119`.
- **Attacker control and vulnerable code:**
  A guest that compromises QEMU inside the stubdomain is confined by QEMU's seccomp sandbox (`rootfs/init:189`: `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` plus `qemu/patches/0011-Additional-seccomp-filters.patch` denying `execveat`, `ptrace`, `process_vm_readv/writev`, `umount2`, `kcmp`, `perf_event_open`), but controls the server side of `/tmp/qemu.qmp` (`state->input_fd` in unsandboxed `vchan-socket-proxy`).

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:344-367`:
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

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:103-119`:
  ```c
  static void vchan_wr(struct libxenvchan *ctrl) {
      int ret;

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
  }
  ```

- **What goes wrong:** If `read()` returns `ret == -1` with `errno == EAGAIN`:
  1. Line `346` does not exit or skip processing.
  2. Because `rootfs/init:212` enables `--verbose`, line `349` passes `-1` as `%.*s` precision. In C/glibc `printf`, a negative precision is treated as omitted, so `%s` reads `inbuf + insiz` until a NUL byte, over-reading past `inbuf[8192]` into adjacent `.bss` globals (`outbuf`, etc.) if `inbuf` was previously filled without NULs.
  3. Line `364` (`if (ret)`) is true for `ret == -1`, so line `365` executes `insiz += -1`. When `insiz == 0`, `insiz` becomes `-1`.
  4. Line `366` calls `vchan_wr(state->ctrl)`. Because `!insiz` is false for `-1`, line `108` invokes `libxenvchan_write(ctrl, inbuf, (size_t)-1)`. If the vchan ring has available space, `libxenvchan_write()` sends stale `inbuf` data and returns `ret > 0`; line `116` computes `insiz = -1 - ret` (negative), and line `117` calls `memmove(inbuf, inbuf + ret, (size_t)insiz)` with a `~SIZE_MAX` length, causing an immediate out-of-bounds memory corruption/crash (`SIGSEGV`). If the vchan ring is full (`ret == 0`), `insiz` stays `-1`, so the next `select()` iteration executes `read(state->input_fd, inbuf - 1, 8193)`, writing 1 byte before `inbuf` in `.bss`.
- **Preconditions and unverified assumptions:**
  - Requires prior guest -> QEMU code execution inside the stubdomain (making this a stubdomain seccomp-sandbox escape / unsandboxed helper corruption bug).
  - Requires `select()` to report `state->input_fd` readable and the immediately following non-blocking `read()` on `AF_UNIX` `SOCK_STREAM` to return `-1` with `errno == EAGAIN`.
  - **Unverified assumption:** Stubdom kernel config (`linux/config/20-qemu:15`) enables `CONFIG_UNIX=y` and does not disable `CONFIG_AF_UNIX_OOB` (default `y` in Linux 6.18.62). It has not been tested in this source-only review whether Linux 6.18.62 `unix_stream_poll()` reports `EPOLLIN` for an `AF_UNIX` `SOCK_STREAM` `MSG_OOB` skb (or double-`MSG_OOB` / ancillary sequence) while `unix_stream_read_generic()` without `SO_OOBINLINE` skips it and returns `-EAGAIN`.
- **Decisive verification observation:**
  1. Against the stubdom Linux 6.18.62 kernel, test whether a peer on an `AF_UNIX` `SOCK_STREAM` socket sending `MSG_OOB` (or concurrent OOB bytes) wakes a non-blocking receiver's `select()` read set and causes `read()` to return `-1` with `errno == EAGAIN`.
  2. Under ASan/UBSan with an `EAGAIN` return from `read(state->input_fd, ...)` when `insiz == 0`, verify pre-fix `insiz` transitions to `-1`, `fprintf` over-reads `inbuf`, and `vchan_wr` passes `(size_t)-1` to `libxenvchan_write` / huge count to `memmove`, whereas post-fix (`if (ret < 0) { if (errno == EAGAIN || errno == EINTR) continue; exit(1); }`) `insiz` remains `0` and no out-of-bounds access occurs.
- **Duplicate check:**
  - The underlying `insiz += -1` and `%.*s` defect is **already reported internally** in `history.tsv:172` (`ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp`, Bug 3) and `ref/tracker/audit/phase2/stubdom-virt.md` (F3), with local patch `ref/tracker/patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch`.
  - **Still unfixed** in both `r44` and `r43`, and **never sent upstream** because `ADV:31-MEDIUM` only considered dom0 client mode (trusted `libxl` socket peer) and did not evaluate the stubdom server-mode QEMU seccomp-escape boundary or `AF_UNIX` `MSG_OOB` `EAGAIN` triggering.
- **r43 tree status:** Identical vulnerable code (`diff -u` between `r43` and `r44` is empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop`: checked `qubes-core-qubesdb/daemon/db-cmds.c:read_vchan_or_client` (returns `0` immediately on `ret < 0`), `qubes-gui-daemon/gui-common/txrx-vchan.c:read_data` (calls `handle_vchan_error` on `ret <= 0`), and `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` (delegates to `qrexec_process_io`).
  - `qubesidx.py query --tree r44 "read EAGAIN negative return value added to buffer length select loop"`: checked `qubes-core-qrexec/libqrexec/ioall.c:read_all` (returns `0` on `ret < 0`), `qubes-core-qrexec/agent/qrexec-agent.c:read_trigger_client` (only adds `ret` when `ret > 0`, returns `0` on `EAGAIN`/`EWOULDBLOCK`). No variant found in other `r44` repos (the identical copy lives in upstream Xen `tools/vchan/vchan-socket-proxy.c`).
- **Confidence:** `medium` — the out-of-bounds memory corruption upon `EAGAIN` is certain in source and ASan-reproducible, and the sandboxed-QEMU -> unsandboxed-`vchan-socket-proxy` boundary in stubdom is real, while peer-triggered `EAGAIN` after `select()` on stubdom Linux 6.18.62 via `AF_UNIX` `MSG_OOB` remains unverified.

---

## LEAD Q44-G-0080-02 | qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:377 | Bidirectional reconnect-marker parsing, unreset insiz/outsiz across reconnects, and double-reconnect session merge

- **Trust boundary:**
  1. Stubdom server mode (`rootfs/init:212`): `compromised QEMU -> vchan-socket-proxy -> dom0 libxl` (QMP session boundary integrity).
  2. Identical upstream Xen dom0 client mode (`tools/vchan/vchan-socket-proxy.c` with Qubes Xen patch `0609`/`0607`, `--mode=client --reconnect-marker=1`): `compromised stubdom -> dom0 vchan-socket-proxy -> dom0 libxl` (`stubdom -> dom0`).
- **Call chain:** `rootfs/init:212` -> `main:530` -> `data_loop:370-404` (server mode), and `main:538-569` -> `data_loop:370-404` (client mode).
- **Attacker control and vulnerable code:**
  In server mode, compromised QEMU controls `inbuf` (`insiz`) via `/tmp/qemu.qmp`. In client mode (identical upstream Xen dom0 binary), a compromised stubdomain controls the incoming vchan stream read into `outbuf` at line `371`.

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:377-403`:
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
            outsiz += ret;
            socket_wr(state->output_fd);
            just_connected = false;
  ```

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:562-569`:
  ```c
            if (data_loop(&state) != 0)
                break;
            /* don't reconnect if output was stdout */
            if (strcmp(socket_path, "-") == 0)
                break;

            libxenvchan_close(state.ctrl);
            state.ctrl = NULL;
  ```

- **What goes wrong:**
  1. **Stale `inbuf` bleed across server-mode reconnects:** When dom0 sends the reconnect marker `0x01`, lines `391-398` discard pre-marker `outbuf` and reconnect `/tmp/qemu.qmp`, but never reset `insiz = 0`. Buffered bytes from the previous QEMU session remain in `inbuf` and are flushed into the new dom0 QMP connection.
  2. **Double-reconnect session merge when `outsiz > 0` (new):** After a reconnect leaves `outsiz > 0` (post-marker bytes not yet drained to `/tmp/qemu.qmp`), `data_loop()` re-enters with `just_connected = true` and `outsiz > 0`. If dom0 reconnects again immediately and its new `0x01` marker arrives at byte 0 of the next `libxenvchan_read` (`outbuf + outsiz`), line `380` (`just_connected && reconnect_found == outbuf + outsiz`) falsely matches and strips the marker instead of discarding the stale `outbuf[0..outsiz-1]` and reconnecting `/tmp/qemu.qmp`, concatenating two QMP sessions.
  3. **Client-mode bidirectional marker parsing and cross-session injection:** Line `377` does not gate marker parsing on server mode (`usage():58-60` specifies `send(client)/expect(server)`). In dom0 client mode, a stubdomain sending `0x01` + payload tears down `libxl`'s socket (double-closing the shared FD at lines `394, 396`) and leaves its post-marker payload in global `outbuf`/`outsiz` across `main():568-569` so it is immediately written into the next accepted `libxl` session before the new QMP handshake.
- **Preconditions and unverified assumptions:**
  - Default Qubes HVM stubdom setup passes `--reconnect-marker=1` on both ends (`rootfs/init:212` and Xen patch `0609`).
  - Assumes one `vchan-socket-proxy` serves a single `(dom0, stubdom)` pair (so a compromised stubdom/QEMU already controls QMP responses for its own HVM and cannot reach another qube's QMP socket).
- **Decisive verification observation:**
  1. In server mode with `--reconnect-marker=1`, pre-fill `inbuf` (`insiz > 0`) while vchan write space is full, send `\x01` from the vchan client, reconnect the UNIX socket, and observe whether stale pre-reconnect `inbuf` bytes are written to the new vchan session (and whether a second `\x01` arriving while `outsiz > 0` fails to trigger a reconnect).
  2. In client mode with `--reconnect-marker=1`, send `\x01PAYLOAD` from the vchan server and observe whether the proxy double-closes the accepted UNIX FD (`EBADF` on the second `close`) and forwards `PAYLOAD` to the next accepted UNIX client.
- **Duplicate check:**
  - Client-mode marker parsing, FD double-close, and missing `insiz`/`outsiz` clearing were **already reported internally** in `ADV:31-MEDIUM` (Bug 3) and patched locally in `m2-04-xen-419-vchan-socket-proxy.patch` (**not fixed** in `r44`/`r43`, **not sent upstream**).
  - The server-mode `just_connected && outsiz > 0` double-reconnect merge at line `380` is **new** (not addressed by `m2-04`).
- **r43 tree status:** Identical vulnerable code (`diff -u` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` and `qubesidx.py query --tree r44 "libxenvchan_wait libxenvchan_write libxenvchan_read select vchan proxy"`: checked `qubes-core-qubesdb/daemon/db-daemon.c:mainloop`, `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client`, and `qubes-gui-daemon/gui-common/txrx-vchan.c:wait_for_vchan_or_argfd_once`; none implement an in-band reconnect marker. Only upstream Xen's `tools/vchan/vchan-socket-proxy.c` shares this code.
- **Confidence:** `low` — the framing/state-machine bugs are certain in source, but security impact is low under Qubes OS defaults because each proxy instance is scoped to one HVM's own stubdomain.

---

## LEAD Q44-G-0080-03 | qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:332 | 100%-CPU spin on non-blocking disconnect flush, unconditional libxenvchan_wait() hang on socket EOF, and fatal SIGPIPE/EPIPE handling

- **Trust boundary:**
  1. Stubdom server mode (`rootfs/init:212`): `compromised QEMU -> vchan-socket-proxy` (permanent DoS / CPU spin of own stubdom QMP proxy; `rootfs/init:212` has no respawn loop).
  2. Identical upstream Xen dom0 client mode (`tools/vchan/vchan-socket-proxy.c`): `compromised stubdom -> dom0 vchan-socket-proxy` (`stubdom -> dom0` CPU exhaustion in a root-owned dom0 daemon and permanent wedge/death of that HVM's dom0 QMP proxy).
- **Call chain:** `rootfs/init:212` -> `main:523,530` (or client mode `main:538-562`) -> `data_loop:332-333`, `data_loop:350-356`, `socket_wr:121-133`.
- **Attacker control and vulnerable code:**

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:121-133`:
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

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:329-339` and `350-363`:
  ```c
            if (!libxenvchan_is_open(state->ctrl)) {
                if (verbose)
                    fprintf(stderr, "vchan client disconnected\n");
                while (outsiz)
                    socket_wr(state->output_fd);
                ...
            }
  ...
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

- **What goes wrong:**
  1. **100%-CPU busy-spin on disconnect (`data_loop:332-333` + `socket_wr:126-128`):** `state->output_fd` is set `O_NONBLOCK` (`connect_socket:182`, `main:546`). When the vchan peer disconnects while `outsiz > 0` and the UNIX socket send buffer is full, `write()` returns `-1` with `errno == EAGAIN`, `socket_wr()` leaves `outsiz` unchanged, and `while (outsiz) socket_wr(state->output_fd)` spins continuously at 100% CPU without waiting in `select()`/`poll()`. In dom0 client mode, a compromised stubdomain can fill `outbuf` while `libxl`'s socket buffer is full and close vchan to spin a root-owned dom0 process at 100% CPU; in stubdom server mode, a compromised QEMU that stops draining `/tmp/qemu.qmp` triggers an infinite spin on dom0 disconnect.
  2. **Unconditional `libxenvchan_wait()` hang on socket EOF (`data_loop:353-356`):** When `read(state->input_fd)` returns `0` (EOF) while `insiz > 0`, the loop calls `vchan_wr(state->ctrl)` and then **unconditionally** calls `libxenvchan_wait(state->ctrl)` even after `vchan_wr()` has drained `insiz` to `0`. If the remote vchan peer sends no subsequent event-channel notification (or leaves the ring full without closing), `vchan-socket-proxy` hangs forever instead of closing the socket and returning to `main()`.
  3. **Fatal `SIGPIPE` / `EPIPE` on UNIX socket write (`socket_wr:126-128`, `main`):** `vchan-socket-proxy.c` never ignores `SIGPIPE` and does not use `send(..., MSG_NOSIGNAL)`, and exits on `EPIPE`/`ECONNRESET`/`EINTR`. A UNIX socket closing while `outsiz > 0` (e.g., `libxl` timing out a QMP call while the stubdom sends bytes in dom0 client mode, or QEMU closing `/tmp/qemu.qmp` mid-write in stubdom server mode) permanently kills the proxy daemon.
  4. **Uninitialized `ctrl->blocking` (`main:478, 547`):** `main()` never sets `state.ctrl->blocking = 0`, relying on `libxenvchan` (`malloc()` bug in Xen 4.19; `ADV:31-MEDIUM` Bug 2 / `qubes-vmm-xen#224`).
- **Preconditions and unverified assumptions:**
  - The 100%-CPU spin at lines `332-333` requires `outsiz > 0` and a full UNIX socket send buffer at the moment `!libxenvchan_is_open()` is observed.
  - The `libxenvchan_wait()` hang at lines `353-356` requires local socket EOF while `insiz > 0` (e.g., peer filled vchan write ring or `input_fd` delivered data+FIN in back-to-back reads while `insiz > 0`).
  - `qubes-vmm-xen-stubdom-linux` builds only the stubdom `--mode=server` binary; dom0 impact applies to the identical upstream Xen `tools/vchan/vchan-socket-proxy.c` copy (which was not directly inspected in this chunk beyond confirming parity via `ref/tracker/patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch`).
- **Decisive verification observation:**
  1. Fill the `AF_UNIX` socket send buffer (peer stops reading), leave `outsiz > 0`, close the vchan peer, and observe `vchan-socket-proxy` spinning at 100% CPU in `write()` returning `EAGAIN`.
  2. With `insiz > 0` and free space in the vchan ring, close the `input_fd` peer (EOF) without sending any further vchan events from the remote side, and observe `vchan-socket-proxy` blocking indefinitely in `libxenvchan_wait()` despite `insiz == 0`.
  3. Close the `output_fd` peer while `outsiz > 0` and observe `vchan-socket-proxy` terminating via `SIGPIPE` (or `exit(1)` with `SIGPIPE` ignored) instead of returning cleanly to accept/reconnect the next session.
- **Duplicate check:**
  - Items 1, 2, and 3 (non-blocking disconnect busy-spin, unconditional `libxenvchan_wait()` hang on socket EOF, and `SIGPIPE`/`EPIPE` fatal exit) are **new** — not present in `/srv/lanes/qubeswave/history.tsv`, `ADV:31-MEDIUM`, `stubdom-virt.md`, or `m2-04-xen-419-vchan-socket-proxy.patch`.
  - Item 4 (uninitialized `ctrl->blocking`) is already tracked in `ADV:31-MEDIUM` Bug 2 and open PR `QubesOS/qubes-vmm-xen#224`.
- **r43 tree status:** Identical vulnerable code (`diff -u` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:socket_wr` and `qubesidx.py query --tree r44 "nonblocking socket write EAGAIN while loop disconnect flush SIGPIPE"`: checked `qubes-core-qubesdb/daemon/db-cmds.c:write_client_buffered` (returns `0` on `EAGAIN`/`EWOULDBLOCK` after buffering, no busy-spin), `qubes-core-qrexec/libqrexec/write-stdin.c:flush_client_data` and `write_stdin` (return `WRITE_STDIN_BUFFERED` on `EAGAIN`, no busy-spin), `qubes-core-qrexec/libqrexec/ioall.c:write_all` (handles `EINTR`, returns `0` on error). No variant found in other `r44` repos.
- **Confidence:** `low` — the code defects are certain, but cross-boundary security severity is low because in `qubes-vmm-xen-stubdom-linux` (`--mode=server`) the proxy only serves its own HVM stubdom, and even on the identical dom0 client-mode copy it causes per-HVM QMP proxy DoS or bounded-to-1-core dom0 CPU spin (not cross-qube compromise).

---

## LEAD Q44-G-0080-04 | qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:286 | Unbounded discard_buffers() drain loop allows an untrusted vchan peer to pin the proxy at 100% CPU forever

- **Trust boundary:** `compromised stubdom -> dom0 vchan-socket-proxy` (`stubdom -> dom0` CPU exhaustion in a root-owned dom0 daemon on the identical upstream Xen `tools/vchan/vchan-socket-proxy.c` client-mode binary; in `qubes-vmm-xen-stubdom-linux` server mode, the vchan peer is trusted dom0).
- **Call chain:** `main:562` (client mode) -> `data_loop:327-338` (`!libxenvchan_is_open(state->ctrl)`) -> `discard_buffers(state->ctrl)` (`vchan-socket-proxy.c:280-292`), before `main:568` can call `libxenvchan_close(state.ctrl)`.
- **Attacker control and vulnerable code:**
  In client mode, the remote vchan server (the untrusted stubdomain) maps the shared `struct vchan_interface` page (`xen/io/libxenvchan.h`) and controls both `srv_live` and `right.prod` until dom0 calls `libxenvchan_close()`.

  `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:280-292`:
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

- **What goes wrong:**
  Per `libxenvchan.h:117-121`, `libxenvchan_read()` continues reading valid ring bytes even after `srv_live == 0` (returning `-1` only if `prod - cons > ring_size`). When an untrusted vchan server sets `srv_live = 0` and notifies the event channel, `data_loop:329` sees `!libxenvchan_is_open(state->ctrl)`, closes the UNIX socket, and enters `discard_buffers(state->ctrl)` before `main:568` can unmap/close the vchan. Because `discard_buffers()` has **no byte limit or iteration cap**, the untrusted stubdomain can continuously increment `right.prod` in the shared ring (keeping `right.prod - right.cons <= (1 << right_order)`) as dom0 advances `right.cons`. `while (libxenvchan_data_ready(ctrl))` never terminates, pinning the root-owned dom0 `vchan-socket-proxy` at 100% CPU indefinitely with zero preconditions on `libxl`'s socket state. (In client mode, draining the vchan ring at all is unnecessary because `main:568` immediately destroys `state.ctrl`; even in server mode, legitimately pending unread data from a disconnected peer cannot exceed one ring size `1 << ctrl->read.order`.)
- **Preconditions and unverified assumptions:**
  - Requires a compromised HVM stubdomain (reachable from a compromised HVM guest via a QEMU bug, or directly if `sys-net`/`sys-usb` HVM stubdom is compromised).
  - **Deployment caveat:** `qubes-vmm-xen-stubdom-linux` ships this file only inside the stubdom rootfs running `--mode=server` (where the vchan peer is trusted dom0). Cross-boundary `stubdom -> dom0` exploitation applies to the identical upstream Xen `tools/vchan/vchan-socket-proxy.c` copy running in dom0 `--mode=client` (parity confirmed via `ref/tracker/patches/verified/userspace-c/m2-04-xen-419-vchan-socket-proxy.patch`, though the Xen tarball source itself is outside chunk `Q44-G-0080`).
- **Decisive verification observation:**
  In a client-mode `vchan-socket-proxy` session, have the vchan server set `srv_live = 0`, signal the event channel, and continuously advance `right.prod` by up to `ring_size` bytes whenever `right.cons` advances; observe `vchan-socket-proxy` remaining trapped in `discard_buffers()` at 100% CPU indefinitely without returning to `main()` or calling `libxenvchan_close()`. Post-fix (skip `discard_buffers()` in client mode and cap drained bytes to one ring size in server mode), `discard_buffers()` returns in bounded iterations.
- **Duplicate check:**
  - **New** — not present in `/srv/lanes/qubeswave/history.tsv`, `ADV:31-MEDIUM`, `stubdom-virt.md`, or `m2-04-xen-419-vchan-socket-proxy.patch`.
- **r43 tree status:** Identical vulnerable code (`diff -u` empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop` and `qubesidx.py query --tree r44 "libxenvchan_wait libxenvchan_write libxenvchan_read select vchan proxy"`: checked `qubes-core-vchan-xen/vchan/io.c`, `qubes-core-qubesdb/daemon/db-cmds.c`, and `qubes-gui-daemon/gui-common/txrx-vchan.c`; none contain an unbounded post-disconnect `while (libxenvchan_data_ready(ctrl))` drain loop. Only upstream Xen's `tools/vchan/vchan-socket-proxy.c` shares this function.
- **Confidence:** `medium` — the unbounded loop over shared-ring `data_ready` is directly verifiable in source and requires zero race conditions or `libxl` buffer preconditions on the identical dom0 client-mode binary (downgraded from high only because dom0 runs upstream Xen's copy rather than this repo's built binary, and the impact is 1-core dom0 CPU DoS + per-HVM QMP proxy wedge rather than memory corruption).
