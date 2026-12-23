# Security Audit Findings: Q44-G-0057

Chunk: `qubes-core-qubesdb/daemon/db-daemon.c:1-869` (tree `r44`, identical to `r43`).

---

## LEAD Q44-G-0057-01 | qubes-core-qubesdb/daemon/db-daemon.c:541 | Unbounded vchan drain loop starves dom0 clients (freezing qubesd) and ignores SIGTERM

- **Trust boundary and call chain**:
  - Boundary: `guest -> dom0` (any compromised AppVM/DispVM -> per-VM dom0 `qubesdb-daemon` -> dom0 `qubesd` affecting all other qubes on the host).
  - Daemon path: `main()` (`qubes-core-qubesdb/daemon/db-daemon.c:1070`) -> `mainloop()` (`db-daemon.c:471-591`) -> `while (libvchan_data_ready(d->vchan))` (`db-daemon.c:541-560`) -> `handle_vchan_data()` (`qubes-core-qubesdb/daemon/db-cmds.c:707-785`).
  - Dom0 `qubesd` freeze amplification path: guest invokes `qrexec-client-vm dom0 qubes.FeaturesRequest` or `qubes.NotifyTools` (allowed for `@anyvm` by `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28`) -> dom0 `qubes-rpc/qubes.FeaturesRequest` -> `qubesd` single-threaded asyncio event loop (`qubes-core-admin/qubes/tools/qubesd.py:102`, `loop.run_forever()`) -> `QubesMiscAPI.qubes_features_request()` (`qubes-core-admin/qubes/api/misc.py:56`, `self.src.untrusted_qdb.list(prefix)`) or `qubes_notify_tools()` (`qubes/api/misc.py:102`) -> `qdbpy_list()` / `qdbpy_read()` (`qubes-core-qubesdb/python/qubesdb.c:96,164`) -> `qdb_list()` / `qdb_read()` (`qubes-core-qubesdb/client/qdb-client.c:377,440`) -> `get_response()` (`client/qdb-client.c:321-331`, blocking `read(h->fd, hdr, sizeof(*hdr))` with no timeout).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest (with root/kernel control inside the VM) controls the guest-to-dom0 Xen vchan ring on port 111 (4096 bytes) and its producer index.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-daemon.c:541-560`):
    ```c
            while (libvchan_data_ready(d->vchan)) {
                int handle_ret = handle_vchan_data(d);
                if (!handle_ret && d->remote_name) {
                    /* bad data from the VM: drop the connection and wait for
                     * the VM to reconnect and re-sync */
                    fprintf(stderr, "vchan data processing failed, reconnecting\n");
                    if (!init_vchan(d)) {
                        fprintf(stderr, "vchan reconnection failed\n");
                        return 0;
                    }
                    break;
                }
                if (!handle_ret) {
                    fprintf(stderr, "FATAL: vchan data processing failed\n");
                    exit(1);
                }
                /* No progress until the peer writes the rest. */
                if (handle_ret == 2)
                    break;
            }
    ```
  - The `while (libvchan_data_ready(d->vchan))` loop has no per-iteration message or byte budget. It never returns to the outer `ppoll()` loop (`db-daemon.c:481-589`) until `libvchan_data_ready(d->vchan)` drops below `sizeof(struct qdb_hdr)` (72 bytes, causing `handle_vchan_data` to return `2`).
  - If the guest continuously supplies valid frames — such as 72-byte `QDB_RESP_OK` frames (accepted by `verify_hdr(..., 1)` at `db-cmds.c:112` and handled as a zero-allocation, zero-reply no-op at `db-cmds.c:763-764`) or repeated 128-byte `QDB_CMD_WRITE` updates overwriting a single small key (where `32 * 128 == 4096` divides the ring evenly and bypasses storage quotas like PR `#88`) — `handle_vchan_data()` always returns `1` and `libvchan_data_ready(d->vchan)` remains nonzero.
  - While trapped inside lines `541-560`, dom0's `qubesdb-daemon` never processes existing local Unix socket clients (`db-daemon.c:563-580`), never accepts new local clients (`db-daemon.c:583-588`), and never checks `sigterm_received` (`db-daemon.c:493-496`), making it immune to `SIGTERM`.
  - When the same guest then calls `qubes.FeaturesRequest` (or `qubes.NotifyTools`), dom0's single-threaded `qubesd` calls blocking `qdb_list()`/`qdb_read()` directly on its asyncio event-loop thread and hangs indefinitely, freezing all `qubesd` management operations (`qvm-ls`, `qvm-start`, `qvm-shutdown`, `qvm-kill`, `qvm-firewall`, `qvm-device`, Qube Manager, Admin API) for every qube on the system until an administrator manually sends `SIGKILL` to the offending `qubesdb-daemon` or uses `xl destroy`.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Preconditions: default Qubes OS installation; any compromised AppVM or DispVM with root/kernel access to vchan port 111. Zero user interaction is required because `qubes.FeaturesRequest` and `qubes.NotifyTools` are allowed for `@anyvm` in `90-default.policy:25,28`.
  - Assumptions not yet verified live: exact guest-vs-dom0 ring-fill throughput under single-vCPU scheduling (trivially satisfied on multi-vCPU guests or when the guest kernel advances `in_prod` over pre-populated ring frames, or sends `QDB_CMD_WRITE` updates whose dom0 per-frame cost far exceeds guest ring writes).

- **Decisive verification observation**:
  - A test should continuously feed valid `QDB_RESP_OK` (or single-key `QDB_CMD_WRITE`) frames into a dom0 `qubesdb-daemon`'s vchan while issuing a local `qubesdb-read` / `qubesdb-list` (or `qubes.FeaturesRequest` against `qubesd`) and sending `SIGTERM` to `qubesdb-daemon`. Before a fix (bounding messages per `mainloop` iteration), local client requests time out/block indefinitely, `qubesd` stops answering unrelated `qvm-ls`/Admin API queries, and `SIGTERM` does not terminate `qubesdb-daemon`. After bounding the vchan drain loop per iteration, local clients and `SIGTERM` are serviced promptly despite sustained guest vchan traffic.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**.
  - Distinct from `QubesOS/qubes-issues#11144` (fixed busy-loop on partial `< 72`-byte frames via `handle_ret == 2`), `QubesOS/qubes-core-qubesdb#88` (caps DB size to 16 MiB; does not touch `db-daemon.c`), `QubesOS/qubes-core-qubesdb#80` (bounds queued vchan output), and `EXP-U7` (caps `/features-request/` key count in `qubes-core-admin`, which does not prevent a starved `qubesdb-daemon` from blocking `self.src.untrusted_qdb.list()`).

- **Other tree (`r43`) check**:
  - `diff -u /srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/daemon/db-daemon.c /srv/lanes/qubeswave/trees/r44/qubes-core-qubesdb/daemon/db-daemon.c` returned empty (exit 0). `r43` has the exact same vulnerable code.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-daemon.c:mainloop:471 -k 10` and `qubesidx.py query --tree r44 'while libvchan_data_ready unbounded loop draining vchan messages without yielding to local clients or poll' -k 10`.
  - Checked hits:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1799` (`main`): **Sibling variant present** — `while (libvchan_data_ready(vchan)) handle_message_from_agent();` has no iteration cap before servicing local client FDs (`1802-1805`) or checking `terminate_requested`.
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:454`: **Sibling variant present** — `while (libvchan_data_ready(u->rec_ctrl) >= (int)sizeof(cmd))` drains guest control commands without an iteration cap inside the PulseAudio IO callback.
    - `qubes-gui-daemon/gui-daemon/xside.c:5431`: **Safe** — uses `if (libvchan_data_ready(...) >= (int)sizeof(struct msg_hdr))` (single message per mainloop pass, alternating with `XPending`).
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:370`: **Bounded** — `while (libxenvchan_data_ready(state->ctrl) && outsiz < BUFSIZE)` stops once `BUFSIZE` is reached.

- **Confidence**: `high` — every step from the unbounded loop in `db-daemon.c:541-560` through `db-cmds.c:707-764`, `90-default.policy:25,28`, `qubes/api/misc.py:56`, and blocking `client/qdb-client.c:330` is verified directly in the `r44` source tree.

---

## LEAD Q44-G-0057-02 | qubes-core-qubesdb/daemon/db-daemon.c:729 | Unthrottled vchan server reinitialization lets any qube exhaust dom0 xen_gntalloc grant pool and logs

- **Trust boundary and call chain**:
  - Boundary: `guest -> dom0` (any compromised AppVM/DispVM -> per-VM dom0 `qubesdb-daemon` -> dom0 global `xen_gntalloc` pool and dom0 `/var/log/qubes/`, affecting all other qubes on the host).
  - Call chain: `main()` (`db-daemon.c:1070`) -> `mainloop()` (`db-daemon.c:509-537` on guest disconnect, or `db-daemon.c:543-552` on any invalid vchan header from guest) -> `init_vchan()` (`db-daemon.c:707-752`) -> `libvchan_close(d->vchan)` (`db-daemon.c:710`) + `libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096)` (`db-daemon.c:729`) -> `libxenvchan_server_init()` (`qubes-core-vchan-xen/vchan/init.c:54`).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest controls its Xen grant mappings (`xen-gntdev` / `GNTTABOP_map_grant_ref` for the 3 grant pages published in `/local/domain/0/data/vchan/<domid>/111/`), its vchan ring state (`cli_live`), and the vchan message stream.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-daemon.c:509-537, 543-552, 707-737`):
    ```c
            if (!libvchan_is_open(d->vchan)) {
                fprintf(stderr, "vchan closed\n");
                if (d->remote_connected) {
                    d->remote_connected = 0;
                    /* it was connected before, try to reconnect */
                    fprintf(stderr, "reconnecting\n");
                    if (!init_vchan(d)) {
                        fprintf(stderr, "vchan reconnection failed\n");
                        break;
                    }
                    ...
                } else {
                    /* not connected: the domain is dead (the new vchan is then
                     * DISCONNECTED), or the VM closed it before syncing */
                    if (!d->remote_name || !init_vchan(d) ||
                            libvchan_is_open(d->vchan) == VCHAN_DISCONNECTED)
                        break;
                    fprintf(stderr, "reconnecting\n");
                }
            }
    ```
    ```c
                if (!handle_ret && d->remote_name) {
                    /* bad data from the VM: drop the connection and wait for
                     * the VM to reconnect and re-sync */
                    fprintf(stderr, "vchan data processing failed, reconnecting\n");
                    if (!init_vchan(d)) {
                        fprintf(stderr, "vchan reconnection failed\n");
                        return 0;
                    }
                    break;
                }
    ```
    ```c
    int init_vchan(struct db_daemon_data *d) {
        buffer_free(d->vchan_buffer);
        if (d->vchan) {
            libvchan_close(d->vchan);
            d->vchan = NULL;
        }
        ...
        if (d->remote_name) {
            ...
            d->vchan = libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096);
            if (!d->vchan)
                return 0;
            d->remote_connected = 0;
        }
    ```
  - Every call to `libvchan_server_init(d->remote_domid, 111, 4096, 4096)` allocates 3 dom0 grant pages from `/dev/xen/gntalloc` (1 ring page + 1 4096-byte read ring + 1 4096-byte write ring). On default Qubes OS dom0, `/sys/module/xen_gntalloc/parameters/limit` is `1024` pages globally across the entire host (confirmed on live Qubes 4.3.2 dom0 in tracker advisory `61-MEDIUM`).
  - Neither `mainloop()` nor `init_vchan()` enforces any reconnect rate limit, backoff, or maximum reconnect count. A compromised guest maps the 3 grant pages and intentionally keeps them mapped, then triggers `init_vchan()` either by sending any invalid 72-byte header (e.g., `type = 0xff` -> `db-daemon.c:547`) or setting `cli_live = 0` (`db-daemon.c:515,532`).
  - When dom0's `init_vchan()` calls `libvchan_close()`, Linux's `drivers/xen/gntalloc.c` cannot revoke or decrement `gref_size` for grants that the foreign guest still holds mapped; those 3 pages stay charged against dom0's global `1024`-page `xen_gntalloc` limit while `libvchan_server_init()` immediately allocates 3 fresh grant pages.
  - After ~340 reconnects (~1020 pinned pages), dom0's global `xen_gntalloc` pool is exhausted system-wide: starting any new qube or opening any new `qrexec` call across any qubes fails, and the pinned grants remain held even after the offending `qubesdb-daemon` exits on `init_vchan()` failure, until the offending guest unmaps them or is destroyed.
  - Secondary effect in the same unthrottled paths: each reconnect writes multiple stderr lines (`db-daemon.c:510,514,535,546` and `db-cmds.c:722`) to dom0's `/var/log/qubes/qubesdb.<vm>.log` (`db-daemon.c:970-981`), allowing unbounded dom0 log-disk growth if the guest unmaps old grants between reconnects.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Preconditions: default Qubes OS installation; any compromised AppVM or DispVM with root/kernel access to map Xen grants (`/dev/xen/gntdev` or kernel grant-table hypercalls) and access its QubesDB vchan. Unlike `ADV:61-MEDIUM` (`qubes.GetDate`), no `clockvm` (`sys-net`) compromise and no user interaction are needed.
  - Assumptions not yet verified live: live dom0 kernel `xen_gntalloc` `gref_size` retention under repeated guest-held `gntdev` mappings across `qubesdb-daemon` reconnects was deduced from standard Linux `drivers/xen/gntalloc.c` (`__del_gref` returning early when `gnttab_query_foreign_access` is non-zero) and live `xen_gntalloc.limit=1024` / 3-pages-per-QubesDB observations from `ADV:61-MEDIUM`, not executed on a live host in this source-only audit.

- **Decisive verification observation**:
  - A test should run a guest that maps its QubesDB vchan's 3 dom0 grant references without unmapping them, triggers repeated invalid-header or disconnect reconnects against dom0 `qubesdb-daemon`, and monitors dom0's active `xen_gntalloc` count (or attempts to start another qube / run a `qrexec` call in an unrelated qube) and `/var/log/qubes/qubesdb.<vm>.log` size. Before a fix (rate-limiting/capping reconnects or reusing grants/backing off), ~340 reconnects exhaust dom0's `1024`-page `gntalloc` pool and prevent unrelated qubes from starting or running `qrexec`, while unmapped reconnects grow the dom0 log file without bound. After a fix, reconnects are bounded/rate-limited so a single guest cannot exhaust dom0's global `gntalloc` pool or flood dom0 disk.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**.
  - `ADV:61-MEDIUM` (`qubes-issues#11373`, `qubes-core-admin#1016`) documented `xen_gntalloc` exhaustion via stalled `qubes.GetDate` calls, which only a compromised `clockvm` (`sys-net`) can trigger; `qubes-core-admin-linux#253` (raising the `gntalloc` limit) was closed without merge on 16 Dec 2026. Neither `history.tsv` nor the tracker identified `qubesdb-daemon`'s unthrottled `init_vchan()` reconnect loop as a universal `any-qube -> dom0` `xen_gntalloc` and log-exhaustion vector.

- **Other tree (`r43`) check**:
  - Identical in `r43` (`diff -u` empty).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-daemon.c:init_vchan:707 -k 10`, `qubesidx.py query --tree r44 'vchan server reconnect loop calling libvchan_server_init repeatedly on peer disconnect or invalid message without rate limit' -k 10`, and grepped all `libvchan_server_init` callers in `r44`.
  - Checked hits:
    - `qubes-core-qubesdb/daemon/db-daemon.c:729` (`init_vchan`): **Only dom0 daemon** calling `libvchan_server_init()` in an unbounded reconnect loop.
    - `qubes-core-qrexec/daemon/qrexec-client.c:398`: calls `libvchan_server_init()` once per `qrexec` exec session (not an unbounded reconnect loop on a single process; `qrexec-daemon` is a vchan client, not server).
    - `qubes-core-qrexec/agent/qrexec-agent.c:411` and `qrexec-agent-data.c:367`: run inside the guest VM (lower trust), not dom0.
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1090,1117`: calls `libvchan_client_init_async` (client side, does not allocate dom0 `gntalloc` grant pages).
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:423-583`: in dom0 runs in client mode; server mode runs in stubdom.

- **Confidence**: `high` — the unbounded reconnect calls (`db-daemon.c:515,532,547` -> `729`), 3-page QubesDB grant allocation, and default dom0 `gntalloc.limit=1024` are all confirmed; deferred `gref_size` accounting is standard Linux `xen_gntalloc` behavior and straightforward to verify live.

---

## LEAD Q44-G-0057-03 | qubes-core-qubesdb/daemon/db-daemon.c:729 | Dom0 vchan left in blocking mode enables shared-ring TOCTOU hang of qubesdb-daemon and qubesd

- **Trust boundary and call chain**:
  - Boundary: `guest -> dom0` (any compromised AppVM/DispVM -> per-VM dom0 `qubesdb-daemon` -> dom0 `qubesd` affecting all other qubes).
  - Setup path: `main()` (`db-daemon.c:1036`) or `mainloop()` (`db-daemon.c:515,532,547`) -> `init_vchan()` (`db-daemon.c:729`, `libvchan_server_init(...)`, which sets `ctrl->xenvchan->blocking = 1` at `qubes-core-vchan-xen/vchan/init.c:57`) without calling `libvchan_set_blocking(d->vchan, false)`.
  - Write TOCTOU path: `mainloop()` (`db-daemon.c:540`) or `handle_write()`/`handle_rm()`/`handle_multiread()` -> `write_vchan_or_client()` (`db-cmds.c:193,213`) -> `vchan_write_nonblock()` (`db-cmds.c:145-155`, checks `libvchan_buffer_space()` then calls `libvchan_write()`) -> `libvchan_write()` (`qubes-core-vchan-xen/vchan/io.c:223-255`) -> `libvchan__wait_event(ctrl, false)` (`io.c:178-214`).
  - Read TOCTOU path: `mainloop()` (`db-daemon.c:542`) -> `handle_vchan_data()` (`db-cmds.c:713-738`, checks `libvchan_data_ready()` then calls `libvchan_recv()` at `db-cmds.c:717` or via `read_vchan_or_client()` at `db-cmds.c:248`) -> `libvchan_recv()` (`qubes-core-vchan-xen/vchan/io.c:301-318`) -> `libvchan__wait_event(ctrl, false)` (`io.c:178-214`).
  - Dom0 `qubesd` freeze amplification: once `qubesdb-daemon` is blocked, guest calls `qubes.FeaturesRequest` (`90-default.policy:25`), blocking `qubesd` (`qubes/api/misc.py:56` -> `client/qdb-client.c:330`).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest has direct write access to the shared Xen vchan ring indices (`cons` and `prod`) in the granted ring page.
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-daemon.c:728-737`):
    ```c
    #ifndef _WIN32
            d->vchan = libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096);
    #else
            // We give a 5 minute timeout here because xeniface can take some time
            // to load the first time after reboot after pvdrivers installation.
            d->vchan = VchanInitServer(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 5 * 60 * 1000);
    #endif
            if (!d->vchan)
                return 0;
            d->remote_connected = 0;
    ```
  - Although `qubes-core-vchan-xen` exposes `libvchan_set_blocking(libvchan_t *ctrl, bool blocking)` (`vchan/libvchan.h:78`, `vchan/io.c:294-299`), `init_vchan()` never calls `libvchan_set_blocking(d->vchan, false)`.
  - Both `vchan_write_nonblock()` (`db-cmds.c:146-149`) and `handle_vchan_data()` (`db-cmds.c:713-738`) check shared-ring availability (`libvchan_buffer_space()` / `libvchan_data_ready()`) and then call blocking `libvchan_write()` / `libvchan_recv()`.
  - If a malicious guest flips the shared-ring `cons` or `prod` pointer between the check and the I/O call (making available space `0` or ready bytes `< size` while keeping `cli_live == 1`), `libvchan_write()` (`io.c:241-245`) or `libvchan_recv()` (`io.c:310-315`) enters `libvchan__wait_event(ctrl, false)`, which calls `poll(fds, ..., -1)` (`io.c:194`) and explicitly retries on `EINTR` (`io.c:196-197`: `if (errno == EINTR) continue;`).
  - Dom0's `qubesdb-daemon` then blocks indefinitely (and cannot be stopped by `SIGTERM`), and the guest can self-trigger a host-wide `qubesd` freeze via `qubes.FeaturesRequest` (`90-default.policy:25`). Note also that `qubes-core-vchan-xen` itself still has a second TOCTOU between `libvchan_write`/`libvchan_recv` checking space/ready and calling blocking `libxenvchan_write`/`libxenvchan_recv` (`io.c:249,317`, noted in tracker `QubesOS__qubes-core-vchan-xen__48-blocking-toctou`), which setting `libvchan_set_blocking(d->vchan, false)` in `init_vchan()` completely avoids for `qubesdb-daemon`.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Preconditions: default Qubes OS installation; a compromised AppVM/DispVM with root/kernel write access to the shared vchan ring page. Zero user interaction required.
  - Assumptions not yet verified live: winning the check-to-I/O race window on `qubesdb-daemon` specifically (the identical ring-index flipper race was proven live in 0.6-3.1 seconds against `qrexec-daemon` in tracker proof `QubesOS__qubes-core-vchan-xen__48-blocking-toctou`).

- **Decisive verification observation**:
  - A test should run a guest that rapidly toggles its QubesDB vchan shared-ring `prod`/`cons` pointers while exchanging valid writes/headers, then issue a local dom0 `qubesdb-list` (or `qubes.FeaturesRequest`) and send `SIGTERM` to `qubesdb-daemon`. Before calling `libvchan_set_blocking(d->vchan, false)` in `init_vchan()` (and handling short/non-blocking `libvchan_recv` safely in `db-cmds.c`), `qubesdb-daemon` parks inside `libvchan__wait_event` / `evtchn_read`, ignores `SIGTERM`, and blocks `qubesd`. After enabling non-blocking mode, `qubesdb-daemon` never enters a blocking wait inside vchan read/write calls.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **Already reported upstream (`QubesOS/qubes-issues#7269`), still unfixed in `r44` and `r43`**.
  - An earlier draft of `QubesOS/qubes-core-qubesdb#88` (`d6b5e283`) included non-blocking vchan in `init_vchan()`, but rev2 (`f8f46463`, currently open) dropped that change because it was untested live (`RESUBMIT-V3-core-qubesdb/SUMMARY.md:9`). The `libvchan_recv` read-side TOCTOU, `SIGTERM` `EINTR` immunity in `libvchan__wait_event`, and `qubesd` freeze amplification via `qubes.FeaturesRequest` further establish cross-qube dom0 impact beyond single-daemon unavailability.

- **Other tree (`r43`) check**:
  - Identical in `r43` (`diff -u` empty).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-daemon.c:init_vchan:707 -k 10`, `qubesidx.py query --tree r44 'libvchan_server_init without libvchan_set_blocking non-blocking mode TOCTOU libvchan_buffer_space libvchan_write' -k 10`, and grepped all `libvchan_set_blocking` calls in `r44`.
  - Checked hits:
    - **Zero callers** anywhere in `r44` call `libvchan_set_blocking()` (declared in `qubes-core-vchan-xen/vchan/libvchan.h:78`, defined at `vchan/io.c:294`).
    - `qubes-core-qrexec/daemon/qrexec-client.c:398` (`libvchan_server_init`), `qubes-core-qrexec/daemon/qrexec-daemon.c` (`libvchan_client_init`), and `qubes-gui-daemon/gui-common/txrx-vchan.c:99-101` (`libvchan_data_ready` -> `libvchan_read`) all operate with `blocking = 1` (the `libvchan-xen` internal double-fetch TOCTOU for `qrexec-daemon` was studied in tracker proof `QubesOS__qubes-core-vchan-xen__48-blocking-toctou`).

- **Confidence**: `high` — `init.c:57`, `db-daemon.c:729`, `db-cmds.c:145-155,713-738`, and `io.c:194-197,223-255,301-318` are directly verified in source, and the identical ring-index race was previously proven live on `libvchan-xen`.

---

## LEAD Q44-G-0057-04 | qubes-core-qubesdb/daemon/db-daemon.c:508 | Unconditional libvchan_wait on epoll wakeup hangs dom0 qubesdb-daemon when guest sets cli_live=2 on Xen < 4.22

- **Trust boundary and call chain**:
  - Boundary: `guest -> dom0` (any compromised AppVM/DispVM -> per-VM dom0 `qubesdb-daemon` -> dom0 `qubesd` affecting all other qubes).
  - Call chain: `main()` (`db-daemon.c:1070`) -> `mainloop()` (`db-daemon.c:484,497,507-508`) -> `libvchan_wait(d->vchan)` (`qubes-core-vchan-xen/vchan/io.c:320-360`) after `libvchan__arm_death_watch()` (`vchan/io.c:149-171`) added `@releaseDomain` to `ctrl->epoll_fd`.
  - Dom0 `qubesd` freeze amplification: once `qubesdb-daemon` hangs in `libvchan_wait()`, guest calls `qubes.FeaturesRequest` (`90-default.policy:25`), blocking `qubesd` (`qubes/api/misc.py:56` -> `client/qdb-client.c:330`).

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest has direct write access to `ctrl->xenvchan->ring->cli_live` (a `uint8_t` in the shared vchan ring header page).
  - Vulnerable code (`qubes-core-qubesdb/daemon/db-daemon.c:506-509` and callee `qubes-core-vchan-xen/vchan/io.c:328-360`):
    ```c
        if (d->vchan) {
            if (fds[2].revents)
                libvchan_wait(d->vchan);
            if (!libvchan_is_open(d->vchan)) {
    ```
    In `qubes-core-vchan-xen/vchan/io.c:328-360`:
    ```c
    if (ctrl->xenvchan->is_server && libxenvchan_is_open(ctrl->xenvchan) == 2) {
        while (ret == -2 && libxenvchan_is_open(ctrl->xenvchan) == 2) {
            int vchan_fd = libxenvchan_fd_for_select(ctrl->xenvchan);
            struct pollfd fds[] = {
                { .fd = vchan_fd, .events = POLLIN, .revents = 0 },
            };
            switch (poll(fds, 1, 10000)) {
                case 0:
                    if (!libvchan__check_domain_alive(ctrl->xc_handle, ctrl->remote_domain))
                        return -1;
                    break;
                case 1:
                    /* break the loop */
                    ret = -1;
                    break;
                default:
                    if (errno == EINTR)
                        break;
                    perror("poll");
                    return -1;
            }
        }
    }
    ```
  - After the guest initially connects (`ring->cli_live = 1`), `libvchan__arm_death_watch()` (`io.c:154-166`) adds `xs_fileno(ctrl->death_xs)` to `ctrl->epoll_fd` (which `libvchan_fd_for_select()` returns as `fds[2].fd` in `db-daemon.c:448`). On Xen < 4.22 (including Qubes OS 4.3's Xen 4.19; `qubes-core-vchan-xen/vchan/Makefile.linux:35-38` only defines `HAVE_RELEASE_DOMAIN_DOMID_WATCH` for Xen >= 4.22.0), `death_xs` watches the global `@releaseDomain` path, which fires whenever any unrelated qube on the system shuts down.
  - If the compromised guest overwrites `ring->cli_live = 2` (`VCHAN_WAITING`) in the shared ring page without firing its event channel, then the next time any other domain shuts down (e.g., any DispVM exits), `@releaseDomain` makes `death_xs` readable, waking `ppoll()` in `db-daemon.c:497` with `fds[2].revents == POLLIN` while `vchan_fd` has no pending event.
  - `db-daemon.c:508` unconditionally calls `libvchan_wait(d->vchan)`. Because `ctrl->xenvchan->is_server` is true and `libxenvchan_is_open()` re-reads `ring->cli_live == 2`, `libvchan_wait()` enters the `while (ret == -2 && libxenvchan_is_open(...) == 2)` loop and polls `vchan_fd` alone forever (every 10 s `libvchan__check_domain_alive()` returns `1` because the attacking guest is still alive, and `SIGTERM` yields `EINTR` which hits `break` and re-enters `poll()`).
  - Dom0's `qubesdb-daemon` never returns to `mainloop()`, ignores `SIGTERM`, stops serving local clients, and blocks dom0's single-threaded `qubesd` once the guest invokes `qubes.FeaturesRequest`. (Root cause is the interaction between `db-daemon.c:508` and `qubes-core-vchan-xen/vchan/io.c:328`, which fails to check `!ctrl->death_watch_armed` before entering the pre-connect wait loop.)

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Preconditions: Xen < 4.22 (so `HAVE_RELEASE_DOMAIN_DOMID_WATCH` is undefined; applies to Qubes OS 4.3 with Xen 4.19 and any Qubes 4.4 build on Xen < 4.22); any compromised AppVM/DispVM with write access to its shared vchan ring page; any unrelated domain exiting on the host to fire `@releaseDomain`.
  - Note: on Xen >= 4.22 built with `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH`, `death_xs` watches `@releaseDomain/<domid>`, which only fires when the attacking guest itself dies, removing the cross-VM wakeup trigger.
  - Assumptions not yet verified live: exact `cli_live = 2` hang sequence has not been executed on a live Xen 4.19 host in this source-only audit.

- **Decisive verification observation**:
  - On a Xen < 4.22 Qubes host, after a test guest connects to dom0 `qubesdb-daemon`, have the guest overwrite `ring->cli_live = 2` in the shared ring without notifying its event channel, then shut down any unrelated throwaway qube to trigger `@releaseDomain`, then send `SIGTERM` to `qubesdb-daemon` and run `qubesdb-list` / `qubes.FeaturesRequest`. Before a fix (e.g., guarding `io.c:328` with `!ctrl->death_watch_armed` and/or rejecting `cli_live` transitioning back to `2`), `qubesdb-daemon` remains stuck in `libvchan_wait()`'s 10-second `poll()` loop indefinitely, ignores `SIGTERM`, and blocks `qubesd`. After the fix, `libvchan_wait()` drains the spurious `@releaseDomain` watch and returns immediately.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**.
  - Distinct from `QubesOS/qubes-core-vchan-xen#48` blocking-wrapper TOCTOU (which concerned `libvchan_{write,send,read,recv}` calling blocking `libxenvchan_*` after ring-index flips, not `libvchan_wait()` re-entering the `is_open == 2` pre-connect loop on a post-connect `@releaseDomain` wakeup).

- **Other tree (`r43`) check**:
  - `db-daemon.c` is identical in `r43` (`diff -u` empty), and `r43` ships Xen 4.19 (`< 4.22`), so `r43` is directly affected.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-daemon.c:mainloop:471 -k 10`, `qubesidx.py query --tree r44 'libvchan_wait server waiting loop libxenvchan_is_open == 2 poll timeout releaseDomain epoll' -k 10`, and grepped all `libvchan_wait` callers in `r44`.
  - Checked hits:
    - `qubes-core-qrexec/libqrexec/process_io.c:315`: **Sibling variant present** — dom0 `qrexec-client` (which uses `libvchan_server_init` at `daemon/qrexec-client.c:398`) calls `libvchan_wait(vchan)` unconditionally on `fds[FD_VCHAN].revents`, hitting the same `io.c:328` loop if the guest writes `cli_live = 2` and another domain exits.
    - `qubes-core-qrexec/libqrexec/txrx-vchan.c:47` (`qrexec-daemon`), `qubes-gui-daemon/gui-common/txrx-vchan.c:137` (`qubes-guid`), `qubes-gui-daemon/pulse/pacat-simple-vchan.c:426,444`: in dom0 these operate as vchan **clients** (`is_server == 0`), so `io.c:328`'s `ctrl->xenvchan->is_server` guard is false.
    - `qubes-core-qrexec/agent/qrexec-agent.c:425`: runs inside the guest VM (dom0 is trusted peer).

- **Confidence**: `high` — every branch in `db-daemon.c:448,497,507-508`, `qubes-core-vchan-xen/vchan/io.c:154-166,320-360`, and `Makefile.linux:35-38` is directly verified in source.
