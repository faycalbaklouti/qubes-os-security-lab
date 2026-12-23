# Findings: Q44-G-0055 (`qubes-core-qubesdb/daemon/db-cmds.c:1-891`)

All five leads below cover the seven `lead` functions recorded in `LEDGER.tsv` (`vchan_write_nonblock`, `write_vchan_or_client`, `read_vchan_or_client`, `write_client_buffered`, `handle_write`, `handle_rm`, `handle_vchan_data`).

## LEAD Q44-G-0055-01 | qubes-core-qubesdb/daemon/db-cmds.c:713 | Blocking vchan TOCTOU double-fetch in handle_vchan_data, read_vchan_or_client, and vchan_write_nonblock hangs dom0 qubesdb-daemon and deadlocks qubesd system-wide

- **Trust boundary and call chain:** `guest -> dom0` (any compromised AppVM, DispVM, TemplateVM, USBVM, or NetVM -> per-VM dom0 `qubesdb-daemon` -> system-wide dom0 `qubesd`).
  - Vchan setup leaves blocking mode enabled: `qubes-core-qubesdb/daemon/db-daemon.c:729` calls `libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096)` -> `qubes-core-vchan-xen/vchan/init.c:59` sets `ctrl->xenvchan->blocking = 1` (`libvchan_set_blocking(d->vchan, false)` is never called).
  - Read path double-fetch: `db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:713` `libvchan_data_ready(d->vchan)` then `db-cmds.c:717` `libvchan_recv(d->vchan, &untrusted_hdr, sizeof(untrusted_hdr))`; and `db-cmds.c:733` `libvchan_data_ready(d->vchan)` then `db-cmds.c:742` `handle_write()` -> `db-cmds.c:417` `read_vchan_or_client()` -> `db-cmds.c:248` `libvchan_recv(d->vchan, data, data_len)` (or `db-cmds.c:478`/`562`/`749` -> `discard_data_and_send_error()` -> `discard_data()` -> `db-cmds.c:292` `read_vchan_or_client()` -> `db-cmds.c:248` `libvchan_recv()`) -> `qubes-core-vchan-xen/vchan/io.c:308-316` blocking `libvchan__wait_event(ctrl, false)`.
  - Write path double-fetch: `db-daemon.c:540` `mainloop()` or `db-cmds.c:438,440,445,486,491,496,590,592,603,318` -> `db-cmds.c:162` `write_vchan_or_client()` -> `db-cmds.c:196,217` `vchan_write_nonblock()` -> `db-cmds.c:146` `libvchan_buffer_space(vchan)` then `db-cmds.c:149` `libvchan_write(vchan, buf, size)` -> `qubes-core-vchan-xen/vchan/io.c:240-245` blocking `libvchan__wait_event(ctrl, false)`.
  - Escalation to system-wide dom0 `qubesd` deadlock: guest calls `qubes.FeaturesRequest` or `qubes.NotifyTools` (both permitted for `@anyvm -> dom0` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28`) -> `qubes-core-admin/qubes/api/misc.py:56,102` calls `self.src.untrusted_qdb.list(...)` / `.read(...)` synchronously on `qubesd`'s single-threaded `asyncio` loop -> `qubes-core-qubesdb/client/qdb-client.c:331` `get_response()` executes blocking `read(h->fd, hdr, sizeof(*hdr))` with no socket timeout.
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted guest maps the Xen vchan shared ring page and directly controls `rd_prod` (read ring producer index) and `wr_cons` (write ring consumer index) in shared memory.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-cmds.c:145-155`, `244-255`, `711-737`):
    ```c
    static int vchan_write_nonblock(libvchan_t *vchan, char *buf, size_t size) {
        size_t avail = libvchan_buffer_space(vchan);
        if (avail < size)
            size = avail;
        int ret = libvchan_write(vchan, buf, size);
        if (ret == 0) {
            ret = -1;
            errno = EWOULDBLOCK;
        }
        return ret;
    }
    ```
    ```c
        if (c == NULL) {
            /* vchan */
            if (!d->vchan)
                /* if vchan not connected, return error */
                return 0;
            if (libvchan_recv(d->vchan, data, data_len) < 0) {
    ```
    ```c
        if (d->vchan_pending_hdr.type == QDB_INVALID_CMD) {
            /* no previous header, retrieve it */
            if (libvchan_data_ready(d->vchan) < sizeof(untrusted_hdr)) {
                /* not enough data in vchan, wait for more */
                return 2;
            }
            if (libvchan_recv(d->vchan, &untrusted_hdr, sizeof(untrusted_hdr)) < 0) {
                perror("vchan read");
                return 0;
            }
            ...
        }
        if (libvchan_data_ready(d->vchan) < (int)hdr.data_len) {
            /* save the header, but process the message when the rest is available */
            d->vchan_pending_hdr = hdr;
            return 2;
        }
    ```
  - Because `d->vchan` runs in blocking mode, `libvchan_data_ready` / `libvchan_buffer_space` and the subsequent `libvchan_recv` / `libvchan_write` perform separate fetches from guest-writable shared memory. If the guest advertises ready data or free buffer space and then rewinds `rd_prod` (or `wr_cons`) between the two reads while withholding further event-channel notifications, `libvchan_recv` / `libvchan_write` enters `libvchan__wait_event(ctrl, false)` and blocks the dom0 `qubesdb-daemon` indefinitely (only exiting when the guest domain is destroyed). Once the daemon is blocked, triggering any synchronous `untrusted_qdb` read/list/write in `qubesd` (on demand via `qubes.FeaturesRequest` or `qubes.NotifyTools`, or via any admin operation on that VM) permanently hangs `qubesd`'s main `asyncio` event loop for all qubes on the host, preventing VM start/stop/kill (`qvm-kill`), firewall updates, and device management until manual recovery with `xl destroy` or killing `qubesdb-daemon`.
  - Secondary defects in the same sites: `db-cmds.c:146` assigns signed `int` `libvchan_buffer_space(vchan)` to unsigned `size_t avail` and `db-cmds.c:713` compares signed `int` `libvchan_data_ready(d->vchan)` against `size_t sizeof(untrusted_hdr)` (any negative return converts to a huge unsigned value); and `vchan_write_nonblock` does not clear `errno` before `libvchan_write`, while `libvchan_write` (`qubes-core-vchan-xen/vchan/io.c:233-252`) returns `-1` without setting `errno`, allowing stale `EWOULDBLOCK` to make `write_vchan_or_client` (`db-cmds.c:197,219`) treat fatal vchan errors as temporary backpressure.
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: root (or `/dev/xen/gntdev` access / custom kernel module) inside any single running qube so the guest can directly manipulate its vchan shared ring indices concurrently with dom0's reads. No non-default Qubes configuration or user interaction is required (`qubes.FeaturesRequest` and `qubes.NotifyTools` are `allow` for `@anyvm -> dom0` by default).
  - Unverified assumption: winning the race window in a live Xen VM has not been timed here (source review only), though a guest can retry continuously on every vchan packet/event until the race lands and `qubesdb-daemon` never recovers once blocked. Also, Xen's `libxenvchan_data_ready`/`libxenvchan_buffer_space` return range on corrupted indices was not verified from Xen C source (absent from `trees/r44`), so the negative-return sign-conversion branch is defensive unless `libxenvchan` can return `< 0`.
- **Decisive observation for verification:**
  - On a stock dom0 `qubesdb-daemon` connected to a test qube whose vchan ring driver oscillates `rd_prod` (or `wr_cons`) after signalling an event, observe dom0 `qubesdb-daemon` blocked permanently in `poll()` inside `libvchan__wait_event()` (`libvchan_recv` or `libvchan_write`) while the test qube remains alive, and then invoke `qubes.FeaturesRequest` from the test qube and observe `qvm-ls` / `qubesd` hanging globally across all qubes. After setting `libvchan_set_blocking(d->vchan, false)` in `init_vchan()`, checking exact return counts on `libvchan_recv`, and fixing `vchan_write_nonblock` signed/errno handling, observe `qubesdb-daemon` dropping/reconnecting cleanly without blocking and `qubesd` remaining responsive.
- **Duplicate check:**
  - **New as a system-wide `qubesd` deadlock and unsubmitted upstream.** Not present in `/srv/lanes/qubeswave/history.tsv` and NOT included in open PR `QubesOS/qubes-core-qubesdb#88` (`ref/tracker/proofs/QubesOS__qubes-core-qubesdb__88-rev2/final.patch` only caps `db->size` in `handle_write`). Partially anticipated only in an unsubmitted draft patch in `ref/tracker/patches/verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch` (which added `libvchan_set_blocking(d->vchan, false)` and exact-length `libvchan_recv` checks, without fixing `vchan_write_nonblock`'s signedness/stale-`errno` or identifying the `qubesd` system-wide deadlock via `qubes.FeaturesRequest`).
- **Status in `r43`:** Identical vulnerable code (`diff -u` between `trees/r43` and `trees/r44` on `qubes-core-qubesdb/daemon/db-cmds.c` is empty).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar` on `vchan_write_nonblock`, `handle_vchan_data`, `read_vchan_or_client` and `query --tree r44 'libvchan_data_ready libvchan_buffer_space libvchan_recv libvchan_write blocking vchan'`:
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:71-85` (`write_data`) and `:94-108` (`read_data`): **confirmed sibling variant** in `r44` (`write_data` checks `libvchan_buffer_space` then calls blocking `write_data_exact` -> `libvchan_write`; `read_data` checks `libvchan_data_ready` then calls blocking `libvchan_read`; tracker `RESUBMIT-V3-gui-daemon-3/PR-197` addresses `write_data` via `libvchan_set_blocking(vchan, false)` for interrupt reduction, unmerged in `r44`).
    - `qubes-core-qrexec/libqrexec/txrx-vchan.c:52-78` (`write_vchan_all`, `read_vchan_all`): checked; intentionally blocking helpers for per-connection processes rather than a shared daemon answering `qubesd`.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:103-119` (`vchan_wr`): checked; calls `libxenvchan_write` directly on a fixed 8 KiB buffer without double-fetch.
- **Confidence:** `high` — every step from blocking `libvchan_server_init` to double-fetch in `db-cmds.c` / `qubes-core-vchan-xen/vchan/io.c` to default-allowed `qubes.FeaturesRequest` calling blocking `qdb-client.c` on `qubesd`'s single-threaded event loop is verified directly in the `r44` source tree, and `db-cmds.c:142-143` explicitly admits the race in its `FIXME` comment.

## LEAD Q44-G-0055-02 | qubes-core-qubesdb/daemon/db-cmds.c:201 | Unbounded d->vchan_buffer growth, O(N^2) copy DoS, ignored buffer_append errors, and signed int overflow in write_vchan_or_client bypass DB-size caps

- **Trust boundary and call chain:** `guest -> dom0` (any compromised qube -> per-VM dom0 `qubesdb-daemon`).
  - `db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:742` `handle_write()` (`:445`), `db-cmds.c:759` `handle_rm()` (`:486,496`), `db-cmds.c:752` `handle_multiread()` (`:590,592,603`), or `db-cmds.c:749` `discard_data_and_send_error()` (`:318`) -> `db-cmds.c:162` `write_vchan_or_client(d, NULL, ...)` -> `db-cmds.c:196,217` `vchan_write_nonblock()` returning `-1`/`EWOULDBLOCK` -> `db-cmds.c:201,222` `buffer_append(d->vchan_buffer, ...)` -> `qubes-core-qubesdb/daemon/buffer.c:60-77`.
  - Also local-to-vchan replication: `handle_write()` (`db-cmds.c:438-441`) and `handle_rm()` (`db-cmds.c:491`) call `write_vchan_or_client(d, NULL, ...)` and discard its return value.
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted guest controls both vchan RX backpressure (by ceasing to drain its RX ring so `libvchan_buffer_space(d->vchan) == 0`) and inbound vchan command rate (`QDB_CMD_RM` on a nonexistent key `"/x"`, repeated 0-byte `QDB_CMD_WRITE` overwriting one key, or `QDB_CMD_MULTIREAD`).
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-cmds.c:195-227` and `qubes-core-qubesdb/daemon/buffer.c:60-77`):
    ```c
            ret = vchan_write_nonblock(d->vchan, buffer_data(write_queue), buf_datacount);
        if (ret < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) {
                /* receiver doesn't have space for more data,
                 * buffer actual requested data and exit */
                buffer_append(write_queue, data, data_len);
                return 1;
            }
            perror("vchan/client write");
            return 0;
        }
    ...
            ret = vchan_write_nonblock(d->vchan, data+count, data_len-count);
        if (ret < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) {
                /* receiver doesn't have space for more data,
                 * buffer remaining requested data and exit */
                buffer_append(write_queue, data+count, data_len-count);
                return 1;
            }
    ```
    ```c
    int buffer_append(struct buffer *b, char *buf, int size)
    {
        if (size + b->data_offset + b->data_count > b->buffer_size) {
            int newsize = b->data_count + size + BUFFER_SIZE_MIN;
            char *newbuf;
            newbuf = malloc(newsize);
            if (!newbuf) {
                perror("malloc");
                return 0;
            }
            memcpy(newbuf, b->buffer + b->data_offset, b->data_count);
            buffer_secure_zero(b->buffer, b->buffer_size);
            free(b->buffer);
            ...
        }
        memcpy(b->buffer + b->data_offset + b->data_count, buf, size);
        b->data_count += size;
        return 1;
    }
    ```
  - Because `d->vchan_buffer` has no upper bound and `handle_vchan_data()` never throttles inbound requests when `d->vchan_buffer` grows, a guest that stops reading its RX ring and floods `QDB_CMD_RM "/x"` (adding zero DB entries and bypassing open PR `QubesOS/qubes-core-qubesdb#88`) appends 72 bytes per request to `d->vchan_buffer` indefinitely.
  - Because `buffer_append` grows linearly by only `BUFFER_SIZE_MIN` (8192 bytes) and calls `malloc` + `memcpy` + `explicit_bzero` + `free` on every growth step, growing the buffer incurs O(N^2) dom0 CPU/memory-bandwidth amplification while exhausting dom0 RAM.
  - When `buffer_append` eventually fails (`malloc` returns `NULL` on OOM or negative `newsize` overflow), `write_vchan_or_client` ignores its `0` return and returns `1`, silently dropping partial/whole frames and desynchronizing the protocol stream. Additionally, `size + b->data_offset + b->data_count` (`buffer.c:62`) is signed 32-bit `int`; if `b->buffer_size` reaches near `INT_MAX` and `data_count + size > INT_MAX`, signed overflow wraps negative, skips reallocation, and overflows `b->buffer` in `memcpy` (`buffer.c:75`).
  - Separately, `handle_write` (`db-cmds.c:438-441`) and `handle_rm` (`db-cmds.c:491`) ignore `write_vchan_or_client(d, NULL, ...)` errors during local-to-vchan replication, risking header/payload split on vchan write failure.
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: any compromised qube (root or direct vchan client access) stopping RX reads while sending `QDB_CMD_RM`/`QDB_CMD_WRITE` over vchan; zero user interaction required.
  - Unverified assumption: reaching the 2 GiB signed `int` heap overflow in `buffer.c:62,75` requires dom0 to have >4 GiB available RAM/swap for the dual-buffer `malloc`+`memcpy` and sustained CPU time for ~262k linear 8 KiB reallocations; in practice dom0 OOM-kills or becomes severely CPU/memory-starved long before reaching `INT_MAX`.
- **Decisive observation for verification:**
  - Pause RX consumption in a test qube and send repeated 72-byte `QDB_CMD_RM` frames for a nonexistent key `/x` (so `db->size` stays unchanged, even with PR `#88` applied); observe dom0 `qubesdb-daemon` RSS and CPU time climbing quadratically via `d->vchan_buffer` growth. In a unit harness with a small buffer cap / injected `malloc` failure, observe `write_vchan_or_client` returning `1` despite `buffer_append` returning `0` and dropping frames.
- **Duplicate check:**
  - **Partially known in internal tracker drafts, NOT fixed in open PR `#88` or merged upstream.** `ADV:06` and open PR `QubesOS/qubes-core-qubesdb#88` (`final.patch`) only cap stored DB bytes (`db->size <= 16 MiB` in `handle_write`) and explicitly leave `d->vchan_buffer` uncapped (`ADV:06`: *"the quota for queued replies was not exercised"*). Unchecked `buffer_append()` and signed overflow were noted in `ref/tracker/audit/phase1/qubesdb.md` item 4, an overflow guard was drafted in `s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch`, and a 1 MiB `QDB_VM_MAX_QUEUED` pause was drafted in unsubmitted `10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch`; none are merged in `r44` or `r43`.
- **Status in `r43`:** Identical vulnerable code (`diff -u` empty on `db-cmds.c` and `buffer.c`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar` on `write_vchan_or_client` and `query --tree r44 'unbounded write buffer_append queue vchan memory exhaustion ignored return'`:
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:71-85` (`write_data`): checked; uses `double_buffer_append` with similar unbounded-buffer pattern when guest pauses GUI RX.
    - `qubes-core-qrexec/libqrexec/write-stdin.c:65-92` (`write_stdin`): checked; ignores `buffer_append` return (however `libqrexec` `buffer_append` exits on OOM rather than returning 0 silently).
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:103-119` (`vchan_wr`): checked; bounded 8 KiB static buffer (`inbuf`), not affected.
- **Confidence:** `high` for unbounded dom0 memory/CPU exhaustion bypassing `#88` and silent frame drop on OOM (`low` for practical reachability of the 2 GiB heap overflow under default 4 GiB dom0 RAM).

## LEAD Q44-G-0055-03 | qubes-core-qubesdb/daemon/db-cmds.c:346 | Guest watch flood on default qubesd-watched paths grows client->write_queue unboundedly, floods dom0 logs, and risks partial-frame desync in write_client_buffered

- **Trust boundary and call chain:** `guest -> dom0` (any compromised qube -> per-VM dom0 `qubesdb-daemon` -> dom0 `qubesd`).
  - Default dom0 watch setup: on every started VM, `qubes-core-admin/qubes/vm/qubesvm.py:1361,1706` calls `start_qdb_watch()`, registering watches for `"/qubes-block-devices"` (`qubes-core-admin/qubes/ext/block.py:340`) and `"/qubes-usb-devices"` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564`), and on AudioVM `"/audio-input-request/"` (`qubes-gui-daemon/qubesguidaemon/mic.py:248`).
  - Guest flood path: `db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:742` `handle_write()` -> `db-cmds.c:447` `qubesdb_fire_watches(d->db, hdr->path)` -> `db-core.c:262` `db->send_watch_notify(watch->client, (char*)&hdr, sizeof(hdr))` -> `db-cmds.c:332` `write_client_buffered(client, &hdr, 72)`.
  - Dom0 consumer callback: `qubes/vm/__init__.py:650-670` `_qdb_watch_reader()` -> `qdb-client.c:795-805` `qdb_read_watch()` -> `block.py:358-384` `on_qdb_change()` (synchronously iterates all running VMs calling `vm.libvirt_domain.XMLDesc()`, `lxml.etree.fromstring()`, and `vm.untrusted_qdb.list("/qubes-block-devices/")` on `qubesd`'s main `asyncio` loop).
- **Attacker control, vulnerable code, and failure mode:**
  - Any compromised VM can repeatedly write a 0-byte value to the single key `"/qubes-block-devices"` (or `"/qubes-usb-devices"`) over vchan while draining its own vchan RX ring (so `db->size` does not grow, bypassing PR `#88`, AND `d->vchan_buffer` stays empty, bypassing even the unsubmitted `QDB_VM_MAX_QUEUED` patch!).
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-cmds.c:341-374`):
    ```c
        while ((buf_datacount = buffer_datacount(client->write_queue))) {
            ret = write(client->fd, buffer_data(client->write_queue), buf_datacount);
            if (ret < 0) {
                if (errno == EAGAIN || errno == EWOULDBLOCK) {
                    buffer_append(client->write_queue, buf, size);
                    ret = 0;
                    goto out;
                } else {
                    /* discard the data, then probably close socket */
                    buffer_substract(client->write_queue, buf_datacount);
                    ret = 0;
                    goto out;
                }
                break;
            }
            buffer_substract(client->write_queue, ret);
        }

        written = 0;
        while (written < size) {
            ret = write(client->fd, buf+written, size-written);
            if (ret < 0) {
                if (errno == EAGAIN || errno == EWOULDBLOCK) {
                    buffer_append(client->write_queue, buf+written, size-written);
                    goto out;
                } else {
                    perror("client write");
                    ret = 0;
                    goto out;
                }
            }
            written += ret;
        }
    ```
  - Because `qubesd` takes milliseconds per watch event (parsing libvirt XML for every running domain) while the guest writes over vchan in microseconds, the Unix socket send buffer fills quickly. Once `write()` hits `EAGAIN`, `write_client_buffered()` appends every 72-byte `QDB_RESP_WATCH` to `client->write_queue` with no size cap and linear 8 KiB O(N^2) reallocation copies (`buffer.c:62-73`), exhausting dom0 RAM and CPU while keeping `qubesd`'s event loop saturated.
  - At `db-cmds.c:364-366`, `ret` remains `-1` (omitting `ret = 0;` present at line 347) and is returned to `qubesdb_fire_watches` (`db-core.c:262-264`), which logs `"Failed to fire watch on %s for client %d\n"` to `/var/log/qubes/qubesdb.<vm>.log` in dom0 on every transition from empty queue to `EAGAIN` (while real write errors at lines 352 and 369 return `0` and are silently suppressed).
  - If `write()` sends a partial header (`0 < written < 72`) before `EAGAIN` and `buffer_append` fails on OOM (return value ignored at `:346,365`), the trailing bytes of the 72-byte `struct qdb_hdr` are silently dropped; subsequent watch events misalign the stream read by `qdb_read_watch()` in `qubesd`, tripping `assert(hdr.type == QDB_RESP_WATCH)` (`qdb-client.c:805`) and aborting `qubesd` (`SIGABRT`).
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: any compromised running qube writing `/qubes-block-devices` or `/qubes-usb-devices` over vchan (both watched by `qubesd` on every VM by default). No special configuration or user action required.
  - Unverified assumption: reaching the OOM partial-frame `SIGABRT` in `qubesd` requires `buffer_append` to fail after a partial 72-byte Unix socket write; the unbounded `client->write_queue` growth, `qubesd` CPU saturation, and `ret = -1` log bug require no OOM condition.
- **Decisive observation for verification:**
  - From a test qube on default Qubes OS, write `"/qubes-block-devices"` in a tight loop while draining vchan RX; observe (1) `qubesd` CPU pinned at ~100% processing `on_qdb_change`, (2) dom0 `qubesdb-daemon` RSS growing unboundedly from `client->write_queue` even when `db->size` and `d->vchan_buffer` stay tiny, and (3) `"Failed to fire watch on /qubes-block-devices for client ..."` entries appearing in `/var/log/qubes/qubesdb.<vm>.log` whenever `EAGAIN` occurs on line 365.
- **Duplicate check:**
  - **New as a concrete default-Qubes `guest -> dom0 qubesd` watch-flood DoS and `ret = -1` log-flood defect.** Not in `/srv/lanes/qubeswave/history.tsv`, not addressed by open PR `QubesOS/qubes-core-qubesdb#88`, and not addressed even by the unsubmitted `10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch` (which only throttles on `d->vchan_buffer`). Only the generic unchecked `buffer_append()` return value at `db-cmds.c:331-355` was noted in `ref/tracker/audit/phase1/qubesdb.md` item 4.
- **Status in `r43`:** Identical vulnerable code (`diff -u` empty).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar` on `write_client_buffered` and `query --tree r44 'nonblocking unix socket write EAGAIN EWOULDBLOCK write_queue watch notify'`:
    - `qubes-core-qubesdb/daemon/db-cmds.c:162-231` (`write_vchan_or_client`): covered by `Q44-G-0055-02`.
    - `qubes-core-qrexec/libqrexec/write-stdin.c:35-92` (`flush_client_data`, `write_stdin`): checked; `write_stdin` buffers on `EAGAIN` into `struct buffer` without cap, though `libqrexec` exits on OOM rather than returning silently.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:121-133` (`socket_wr`): checked; fixed 8 KiB static buffer (`outbuf`), no unbounded queue.
    - `qubes-gui-daemon/gui-daemon/xside.c:1631-1645` (`write_all`): checked; blocking write loop to local helper/clipboard, no unbounded buffer queue.
- **Confidence:** `high` for unbounded `client->write_queue` growth, `qubesd` event-loop saturation, and `ret = -1` return-code bug (`low` for hitting the OOM partial-frame `assert` in `qubesd`).

## LEAD Q44-G-0055-04 | qubes-core-qubesdb/daemon/db-cmds.c:429 | Unbounded guest QubesDB entry storage in handle_write exhausts dom0 qubesdb-daemon memory (known, open PR #88 unmerged)

- **Trust boundary and call chain:** `guest -> dom0` (any compromised qube -> per-VM dom0 `qubesdb-daemon`).
  - `db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:742` `handle_write()` -> `db-cmds.c:429` `qubesdb_write(d->db, hdr->path, data, hdr->data_len)` -> `db-core.c:129-155` (`qubesdb_insert()` + `malloc(data_len)`).
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted guest controls arbitrary unique valid paths (up to 63 bytes) and values (up to 3071 bytes) sent via `QDB_CMD_WRITE` over vchan.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-cmds.c:429-442`):
    ```c
        if (!qubesdb_write(d->db, hdr->path, data, hdr->data_len)) {
            fprintf(stderr, "failed to write path %s\n", hdr->path);
            hdr->type = QDB_RESP_ERROR;
            hdr->data_len = 0;
            write_vchan_or_client(d, client, (char*)hdr, sizeof(*hdr));
            return 0;
        } else {
            if (client != NULL && d->remote_connected) {
                /* if write was from local client, duplicate it through vchan */
                write_vchan_or_client(d, NULL,
                        (char*)hdr, sizeof(*hdr));
                write_vchan_or_client(d, NULL,
                        data, hdr->data_len);
            }
    ```
  - Neither `handle_write` nor `qubesdb_write` bounds the number of entries or total value bytes stored on behalf of the guest, allowing any qube to grow its dom0 `qubesdb-daemon` RSS until dom0 runs out of memory (and on OOM, `db-core.c:137-138` passes `NULL` from `malloc` into `memcpy` before checking `!db_entry->value`, tracked separately in open PR `#89`). Additionally, `db-cmds.c:438-441` ignores the return values of both `write_vchan_or_client(d, NULL, ...)` replication calls.
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: any compromised running qube able to write keys via `qubesdb-write` / vchan. No user interaction required.
  - No unverified assumptions on the growth mechanism (already demonstrated live on bare metal in `ADV:06` / `proofs/QubesOS__qubes-core-qubesdb__88-rev2`).
- **Decisive observation for verification:**
  - Write 40,000 unique 3,000-byte keys from a test qube; observe dom0 `qubesdb-daemon` RSS growing linearly without limit (~124 MiB for 40,000 entries) on stock `r44`, versus capping at 16 MiB and returning `QDB_RESP_ERROR` once patched.
- **Duplicate check:**
  - **Already reported (open upstream PR, unmerged in `r44`/`r43`):** `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md` and open PR `QubesOS/qubes-core-qubesdb#88` (plus `QubesOS/qubes-core-qubesdb#89` for the `db-core.c:138` `NULL` `memcpy`). The unchecked replication returns at `db-cmds.c:438-441` are not fixed in `#88`.
- **Status in `r43`:** Identical vulnerable code (`diff -u` empty).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar` on `handle_write` and `query --tree r44 'unbounded write buffer_append queue vchan memory exhaustion ignored return'`:
    - `qubes-core-qubesdb/client/qdb-client.c:667-700` (`qdb_write`) and `qubes-core-qubesdb/daemon/db-cmds.c:799-872` (`handle_client_data`): checked; client-side/local dispatchers, no separate unbounded persistent store.
    - `qubes-core-qubesdb/daemon/db-cmds.c:162-231` (`write_vchan_or_client`) and `:332-381` (`write_client_buffered`): checked and reported separately as `Q44-G-0055-02` and `Q44-G-0055-03` because `#88` does not cover them.
- **Confidence:** `high` — directly confirmed in `r44` source and already bare-metal reproduced in tracker proof `QubesOS__qubes-core-qubesdb__88-rev2`.

## LEAD Q44-G-0055-05 | qubes-core-qubesdb/daemon/db-cmds.c:481 | Empty-path QDB_CMD_RM from guest triggers 1-byte out-of-bounds read at path[-1] in qubesdb_remove (known UB, low impact)

- **Trust boundary and call chain:** `guest -> dom0` (any compromised qube -> per-VM dom0 `qubesdb-daemon`).
  - `db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:721` `verify_hdr(&untrusted_hdr, 1)` -> `db-cmds.c:125` `verify_path("")` (returns `1`) -> `db-cmds.c:759` `handle_rm(d, NULL, &hdr)` -> `db-cmds.c:481` `qubesdb_remove(d->db, hdr->path)` -> `qubes-core-qubesdb/daemon/db-core.c:158` `path[cmp_len - 1]`.
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted guest sends a valid 72-byte `QDB_CMD_RM` header with `path[0] == '\0'` and `data_len == 0` over vchan.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-cmds.c:481-498` and `qubes-core-qubesdb/daemon/db-core.c:156-164`):
    ```c
        if (!qubesdb_remove(d->db, hdr->path)) {
            /* A replicated removal may arrive after a local removal of the
             * same key. Both sides already agree on the resulting state. */
            hdr->type = client ? QDB_RESP_ERROR_NOENT : QDB_RESP_OK;
            hdr->data_len = 0;
            if (!write_vchan_or_client(d, client, (char*)hdr, sizeof(*hdr)))
                return 0;
        } else {
            if (client != NULL && d->remote_connected) {
                /* if rm was from local client, duplicate it through vchan */
                write_vchan_or_client(d, NULL,
                        (char*)hdr, sizeof(*hdr));
            }
            hdr->type = QDB_RESP_OK;
            hdr->data_len = 0;
            if (!write_vchan_or_client(d, client, (char*)hdr, sizeof(*hdr)))
                return 0;
            qubesdb_fire_watches(d->db, hdr->path);
        }
    ```
    ```c
        cmp_len = (int)strlen(path);
        /* check if requested whole dir remove */
        if (path[cmp_len-1] == '/') {
            remove_dir = 1;
        } else {
    ```
  - When `hdr->path` is `""`, `cmp_len` is `0` and `db-core.c:158` evaluates `path[-1]`, which is a 1-byte subobject out-of-bounds read (C undefined behavior, aborting under `-fsanitize=bounds` / UBSan). In `struct qdb_hdr` (`include/qubesdb.h:123-132`), `path` sits at offset 1 directly after `uint8_t type`, so in uninstrumented builds `path[-1]` reads `hdr->type` (`QDB_CMD_RM == 4 != '/'`), taking the `else` branch (`remove_dir = 0`, `cmp_len = 1`) and returning `0` with no crash or disclosure.
  - Two minor sibling defects in `handle_rm`: line 491 ignores the return value of `write_vchan_or_client(d, NULL, ...)` when replicating a local removal, and line 498 calls `qubesdb_fire_watches(d->db, hdr->path)` only with the removed directory prefix (so removing `"/"` or `"/dir/"` deletes all child entries without firing watches registered on child paths).
- **Preconditions and unverified assumptions:**
  - Preconditions under Qubes OS defaults: any compromised running qube sending a raw vchan `QDB_CMD_RM` with empty `path` (`qdb_rm` in `qdb-client.c` rejects empty paths, so raw vchan framing is required).
  - Unverified assumption: none; struct layout (`include/qubesdb.h:123-132`) and `QDB_CMD_RM == 4` confirm no crash or memory disclosure occurs in stock uninstrumented dom0 binaries.
- **Decisive observation for verification:**
  - Compile `db-cmds.c` and `db-core.c` with `-fsanitize=undefined,bounds` and deliver a vchan `QDB_CMD_RM` with `path=""` and `data_len=0` to `handle_vchan_data()`; observe UBSan flagging `index -1 out of bounds for type 'char[64]'` on stock `r44`, versus clean `QDB_RESP_ERROR` rejection after checking `hdr->path[0] == '\0'`.
- **Duplicate check:**
  - **Already reported and documented as low-impact hygiene (`unmerged` in `r44`/`r43`):** recorded in `/srv/lanes/qubeswave/history.tsv` under `ADV:17-INFO-qubesdb-daemon-cleanup.md` (which refuted the earlier heap-OOB severity because `path[-1]` reads `hdr->type` inside the stack struct), `ADV:50-LOW`, and `ref/tracker/audit/phase1/qubesdb.md` items 1 and 8; patched in tracker `pass2-unified/qubes-core-qubesdb-pass2-main.patch` (not yet merged upstream).
- **Status in `r43`:** Identical vulnerable code (`diff -u` empty on `db-cmds.c` and `db-core.c`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `similar` on `handle_rm` and `query --tree r44 'strlen minus one empty path out of bounds read remove key'`:
    - `qubes-core-qubesdb/daemon/db-core.c:157-188` (`qubesdb_remove`): the callee executing `path[cmp_len-1]`.
    - `qubes-core-qubesdb/client/qdb-client.c:363-372` (`verify_path`): checked; rejects `path[0] != '/'`, so empty path cannot pass.
    - `qubes-linux-utils/qrexec-lib/unicode.c:166-239` (`validate_path`): checked; explicitly checks `if (untrusted_name[0] == '\0')` at line 176 before indexing `i - 1`.
- **Confidence:** `low` (for security impact; `high` that C UB / `-fsanitize=bounds` triggers) — in stock uninstrumented builds, `path[-1]` aliases `hdr->type` (`4`) inside the same stack struct with no crash, corruption, or data leak.
