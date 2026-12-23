# Security Audit Findings: Q44-G-0002

Chunk: `Q44-G-0002` (`r44`, `qubes-core-vchan-xen/vchan/{io.c,libvchan.h,libvchan_private.h}`)

---

## LEAD Q44-G-0002-01 | qubes-core-vchan-xen/vchan/io.c:328 | Guest-writable ring->cli_live = 2 wedges dom0 libvchan_wait() on @releaseDomain, freezing qubesdb-daemon and dom0 qubesd system-wide

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0` (compromised AppVM/DispVM -> dom0 `qubesdb-daemon` -> dom0 `qubesd`, causing persistent system-wide denial of service across all qubes; also wedges dom0 `qrexec-client`).
  - Call chain (setup & wedge):
    1. `qubes-core-qubesdb/daemon/db-daemon.c:729`: dom0 `qubesdb-daemon` calls `libvchan_server_init(d->remote_domid, QUBESDB_VCHAN_PORT, 4096, 4096)` -> `init.c:63` -> `libvchan__watch_peer_death()` (`io.c:97-142`), which opens a XenStore watch on `@releaseDomain` (on Xen < 4.22, the default on Qubes R4.3/R4.4 Xen 4.19 per `vchan/Makefile.linux:37-38`) and creates `ctrl->epoll_fd`.
    2. After normal guest boot connects to QubesDB (`cli_live = 1`), `db-daemon.c:508` calls `libvchan_wait(d->vchan)` -> `libvchan__wait_event()` (`io.c:364,186`) -> `libvchan__arm_death_watch()` (`io.c:149-171`), which adds `xs_fileno(ctrl->death_xs)` to `ctrl->epoll_fd` and sets `ctrl->death_watch_armed = true`.
    3. `db-daemon.c:449,496` polls `fds[2].fd = libvchan_fd_for_select(d->vchan)` (`io.c:443-444`), which returns `ctrl->epoll_fd`.
    4. When any other domain stops/restarts on the host, XenStore fires `@releaseDomain` -> `ctrl->death_xs` and `ctrl->epoll_fd` become readable (`POLLIN`), while the vchan event-channel fd (`libxenvchan_fd_for_select(ctrl->xenvchan)`) is **not** readable.
    5. `db-daemon.c:507-508` observes `fds[2].revents` and calls `libvchan_wait(d->vchan)` -> `io.c:328-363` sees `ctrl->xenvchan->is_server && libxenvchan_is_open(ctrl->xenvchan) == 2` and enters an infinite 10-second `poll()` loop on `vchan_fd` alone.
    6. Even `SIGTERM` cannot break the loop: `db-daemon.c:85-87,998` registers `sigterm_handler` setting `sigterm_received = 1`, `poll()` returns `EINTR`, and `io.c:356` (`if (errno == EINTR) break;`) repeats the `while` loop.
  - Call chain (escalation to system-wide dom0 `qubesd` freeze):
    1. The compromised guest invokes `qubes.FeaturesRequest` or `qubes.NotifyTools` targeting `dom0` (both `allow` for `@anyvm -> dom0` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28`).
    2. `/etc/qubes-rpc/qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc/qubes.FeaturesRequest:3-4`) queries `/var/run/qubesd.misc.sock` -> `qubesd` (`qubes/tools/qubesd.py:56-102`, single-threaded `asyncio` loop) -> `AbstractQubesAPI.execute()` (`qubes/api/__init__.py:311`) -> `QubesMiscAPI.qubes_features_request()` (`qubes/api/misc.py:42-56`) or `qubes_notify_tools()` (`qubes/api/misc.py:88-104`).
    3. `qubes/api/misc.py:56,102` synchronously calls `self.src.untrusted_qdb.list(prefix)` / `.read(...)` -> `qubes-core-qubesdb/python/qubesdb.c:100,169` -> `qubes-core-qubesdb/client/qdb-client.c:330` (`read(h->fd, hdr, sizeof(*hdr))` on `/var/run/qubes/qubesdb.<vm>.sock` with no timeout).
    4. Even without `qubes.FeaturesRequest`, routine dom0 `qubesd` operations touching running VMs' QubesDB (e.g., `qubes/ext/block.py:416` `on_device_list_block`, `qubes/ext/gui.py:150,157` keyboard layout updates) hit the same blocking `read()`.
    5. Similarly, dom0 `qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:398` `libvchan_server_init` -> `qubes-core-qrexec/libqrexec/process_io.c:315` `libvchan_wait`) is wedged by the same trigger.

- **Attacker control, vulnerable code, and failure mode:**
  - The compromised guest maps its vchan shared ring page (`struct vchan_interface`) read-write via Xen `gntdev` and controls `ring->cli_live` (1 byte at offset `0x14`). Disassembly of `libxenvchan.so` confirms `libxenvchan_is_open()` on a server directly returns `ctrl->ring->cli_live` with no validation or monotonicity.
  - Vulnerable code (`qubes-core-vchan-xen/vchan/io.c:328-364`):
    ```c
    if (ctrl->xenvchan->is_server && libxenvchan_is_open(ctrl->xenvchan) == 2) {
        ...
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
    ret = libvchan__wait_event(ctrl, true);
    ```
  - Because `libvchan_fd_for_select()` (`io.c:443-444`) returns `ctrl->epoll_fd` (which multiplexes `@releaseDomain` alongside `vchan_fd`), `libvchan_wait()` is now invoked when `vchan_fd` is **not** readable. Because `libvchan_wait()` does not guard the pre-connect loop with `!ctrl->death_watch_armed` (or a latched `client_connected` flag) and polls only `vchan_fd`, writing `ring->cli_live = 2` traps dom0 `qubesdb-daemon` permanently inside `libvchan_wait()`, unresponsive to local Unix socket clients and `SIGTERM`. Calling `qubes.FeaturesRequest` or `qubes.NotifyTools` then blocks `qubesd`'s single event loop forever, halting all Qubes administration system-wide (including `qvm-start`, `qvm-ls`, `qvm-shutdown`, `qvm-kill`, device operations) until an administrator manually sends `SIGKILL` to `qubesdb-daemon` or destroys the guest via `xl destroy`.

- **Preconditions & unverified assumptions:**
  - Qubes OS R4.4 (`qubes-core-vchan-xen` with PR #48) built against Xen < 4.22 (current Qubes ships Xen 4.19, so `HAVE_RELEASE_DOMAIN_DOMID_WATCH` is unset and `@releaseDomain` fires on any domain release).
  - Compromised guest has root or kernel access (or modifies its own `qubesdb-daemon`'s mapped vchan shared page) to write `ring->cli_live = 2`.
  - Any other domain on the host stops or restarts (e.g., any DispVM exit, preloaded DispVM rotation, or VM shutdown) to fire `@releaseDomain`.
  - Default Qubes qrexec policy (`90-default.policy:25,28`) allows `@anyvm -> dom0` for `qubes.FeaturesRequest` and `qubes.NotifyTools`.
  - Assumption not yet runtime-tested: exact live timing/reproduction on a running Qubes R4.4 / PR #48 dom0 system (source-only review).

- **Decisive observation for verification:**
  - With a test AppVM running under dom0 `qubes-libvchan-xen` built from `r44` (`866285a`, Xen 4.19): observe normal `qubesdb-read` and `qvm-ls` responsiveness; have the test AppVM overwrite `ring->cli_live = 2` on its QubesDB vchan shared page and stop sending QubesDB events; shut down an unrelated throwaway VM/DispVM so `@releaseDomain` fires; observe dom0's `qubesdb-daemon` for the test AppVM wedged in `poll()` inside `libvchan_wait()` (failing to exit on `SIGTERM` and failing to answer `qubesdb-read`); then have the test AppVM invoke `qrexec-client-vm dom0 qubes.FeaturesRequest` and observe `qubesd` stop answering `qvm-ls` for all qubes until `kill -9` on the wedged `qubesdb-daemon`. After fixing `libvchan_wait()` to never re-enter the `== 2` wait loop once connected (e.g., gating on `!ctrl->death_watch_armed` / latched `client_connected`), repeat the same steps and observe `qubesdb-daemon` return immediately from `libvchan_wait()` and `qubesd` remain responsive.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (not previously reported or fixed; `upstream-delta-2026-12-14.md` only documented the blocking I/O TOCTOU in `LEAD Q44-G-0002-04`).

- **`r43` comparison:**
  - **Not affected in `r43`.** In `r43`, `libvchan_fd_for_select()` (`r43/vchan/io.c:234`) returned only `libxenvchan_fd_for_select(ctrl->xenvchan)`, so every `fds[2].revents` wakeup in `db-daemon.c:507` guaranteed `vchan_fd` was already readable and `poll(fds, 1, 10000)` returned `1` immediately. This is a regression introduced by `r44` PR #48 (`4a64dca0`).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/io.c:libvchan_wait` and `qubesidx.py query --tree r44 "vchan wait poll is_open cli_live srv_live releaseDomain epoll"`.
  - Checked hits:
    - `qubes-core-vchan-xen/windows/src/io.c:60-105` (`libvchan_wait`): the `is_server && libxenvchan_is_open() == 2` loop is `#if 0`'d out and no `death_xs`/`epoll_fd` exists -> not vulnerable.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:226-277` (`connect_vchan`): watches `@releaseDomain` only during connection setup, not multiplexed into `data_loop` -> not vulnerable to this pattern.
    - `qubes-core-qrexec/libqrexec/process_io.c:315` (`qrexec_process_io`) and `qubes-core-qubesdb/daemon/db-daemon.c:508` (`mainloop`): both are direct dom0 server callers of `libvchan_wait()` impacted by this bug.

- **Confidence:** `high` — every step of the chain (`io.c:328-363`, `io.c:443-444`, `libxenvchan_is_open` disassembly, `db-daemon.c:85-87,507-508,998`, `qubes/api/misc.py:56,102`, `90-default.policy:25,28`, `qdb-client.c:330`, `qubes/tools/qubesd.py:56-102`) is directly verified in source and binary disassembly.

---

## LEAD Q44-G-0002-02 | qubes-core-vchan-xen/vchan/io.c:155 | Unchecked peer-writable srv_live/cli_live == 2 in libvchan__arm_death_watch() and libvchan_is_open() deterministically disables death watch and skips EVTCHNSTAT_interdomain check

- **Trust boundary & call chain:**
  - Boundaries:
    1. `guest -> dom0`: dom0 vchan clients (`qrexec-daemon` `qrexec-daemon.c:395,404,1641`, `run_qrexec_to_dom0` `qrexec-daemon-common.c:541`, `qubes-guid` `xside.c:5356`, `pacat-simple-vchan` `pacat-simple-vchan.c:1255,1261`) and dom0 vchan servers (`qubesdb-daemon` `db-daemon.c:729`, `qrexec-client` `qrexec-client.c:398`) calling `libvchan__watch_peer_death()` -> `libvchan__arm_death_watch()` (`io.c:133,149-171`), `libvchan__wait_event()` (`io.c:186-195`), and `libvchan_is_open()` (`io.c:460-490`).
    2. `guest -> VaultVM / GuiVM / AudioVM` (unprivileged peer domains): cross-qube `qrexec-agent-data` (`qrexec-agent-data.c:226,367`), `sys-gui` `qubes-guid`, `sys-audio` `pacat-simple-vchan` calling `libvchan_is_open()` (`io.c:460-490`).

- **Attacker control, vulnerable code, and failure mode:**
  - When dom0 (or VaultVM/GuiVM) connects as a vchan client (`is_server == 0`), the untrusted guest is the vchan server and owns `ring->srv_live` (offset `0x15` of `struct vchan_interface`). Disassembly of `libxenvchan_client_init` (`libxenvchan.so`) confirms it never validates `ring->srv_live`, and `libxenvchan_is_open()` returns `ring->srv_live` verbatim (`0..255`). Similarly, when dom0 is a vchan server (`is_server == 1`), the untrusted guest owns `ring->cli_live` (which starts at `2` and satisfies `libxenvchan_is_open() != 0` in all `libxenvchan_{read,recv,write,send}` calls).
  - Vulnerable code 1 (`qubes-core-vchan-xen/vchan/io.c:149-168`):
    ```c
    static void libvchan__arm_death_watch(libvchan_t *ctrl) {
    #ifndef CONFIG_STUBDOM
        struct epoll_event ev = { .events = EPOLLIN };
        char **vec;

        if (!ctrl->death_xs || ctrl->death_watch_armed ||
                libxenvchan_is_open(ctrl->xenvchan) == 2)
            return;
    ```
    - Missing `ctrl->xenvchan->is_server` check (a client is never waiting for a client; `libxenvchan.h:148` documents `2 [server only]`) and trusting peer-controlled `== 2`. If a malicious server guest sets `ring->srv_live = 2` before dom0 connects (or a malicious client guest leaves `ring->cli_live = 2` while communicating), `libvchan__arm_death_watch()` returns early every time, leaving `ctrl->death_watch_armed = false`. Every call to `libvchan__wait_event()` (`io.c:195`: `poll(fds, ctrl->death_watch_armed ? 2 : 1, -1)`) then polls **only** `fds[0]` (the event channel) indefinitely — a 100% deterministic, race-free bypass of PR #48's `@releaseDomain` death watch across all five blocking APIs (`libvchan_wait`, `libvchan_read`, `libvchan_recv`, `libvchan_write`, `libvchan_send`). Destroying the guest (`qvm-kill`) leaves the dom0 helper (`qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `qrexec-client`) permanently wedged holding the guest's mapped grant pages and leaves a `(null)` zombie domain in `xl list`.
  - Vulnerable code 2 (`qubes-core-vchan-xen/vchan/io.c:469-488`):
    ```c
        ret = libxenvchan_is_open(ctrl->xenvchan);
        if (ret == 2) {
            if (!libvchan__check_domain_alive(ctrl->xc_handle, ctrl->remote_domain))
                return VCHAN_DISCONNECTED;
            return VCHAN_WAITING;
        }
        if (!ret)
            return VCHAN_DISCONNECTED;
        /* slow check in case of domain destroy */
        evst.port = ctrl->xenvchan->event_port;
        evst.dom = DOMID_SELF;
        if (xc_evtchn_status(ctrl->xc_handle, &evst)) {
            perror("xc_evtchn_status");
            return VCHAN_DISCONNECTED;
        }
        if (evst.status != EVTCHNSTAT_interdomain) {
            if (!ctrl->xenvchan->is_server)
                ctrl->xenvchan->ring->srv_live = 0;
            return VCHAN_DISCONNECTED;
        }
        return VCHAN_CONNECTED;
    ```
    - Because `if (ret == 2)` does not check `ctrl->xenvchan->is_server` (or whether the server already accepted a client), a peer writing `srv_live = 2` (or `cli_live = 2`) makes `libvchan_is_open()` skip the `EVTCHNSTAT_interdomain` check and return `VCHAN_WAITING` (`2`, truthy).
    - While the peer domain is alive, unbinding/closing its event channel is hidden from callers testing `if (!libvchan_is_open(vchan))` (`qrexec-daemon.c:1786`, `process_io.c:246`, `txrx-vchan.c:125`, `pacat-simple-vchan.c:428,446,899`, `db-daemon.c:509`).
    - In unprivileged peer domains (`VaultVM` in cross-qube qrexec, `sys-gui`, `sys-audio`), `libvchan__check_domain_alive()` cannot use domctl and falls back to `xc_evtchn_status(remote_domain, -1)` checking `ESRCH`. If the remote domain is stuck dying because the unprivileged client still holds its grant mappings, skipping `xc_evtchn_status(DOMID_SELF, event_port) != EVTCHNSTAT_interdomain` can prevent the client from ever seeing disconnect and releasing the grants (circular zombie-domain deadlock).

- **Preconditions & unverified assumptions:**
  - Compromised guest writes `ring->srv_live = 2` (as vchan server) or leaves `ring->cli_live = 2` (as vchan client) in its shared vchan ring page.
  - Works under default Qubes OS R4.4 configuration (even on Xen >= 4.22 with `@releaseDomain/<domid>`).
  - Unverified assumption: Xen's `EVTCHNOP_status` return code (`EPERM` vs `ESRCH`) from an unprivileged domain querying a `DOMDYING_dying` peer domain whose grants are still mapped was not inspected directly in Xen hypervisor source during this session (the `libvchan__arm_death_watch` bypass and live `EVTCHNSTAT_interdomain` skip are verified directly).

- **Decisive observation for verification:**
  - Run a guest vchan server (e.g., replacing `qrexec-agent` or a test vchan server on port 512) that sets `ring->srv_live = 2` instead of `1` before dom0 connects via `libvchan_client_init()`, completes the handshake, and parks dom0 in a blocking `libvchan_recv()` or `libvchan_wait()`. Verify `/proc/<dom0-pid>/fdinfo/<epoll_fd>` contains only the `evtchn` fd (not `death_xs`), then run `qvm-kill` on the guest and observe the dom0 process remain blocked in `poll()` indefinitely with a `(null)` domain in `xl list`. Also have the live guest unbind its event channel with `srv_live = 2` and observe `libvchan_is_open()` return `2` (`VCHAN_WAITING`) instead of `0` (`VCHAN_DISCONNECTED`), and test killing a peer with `srv_live = 2` from an unprivileged `VaultVM`/`sys-gui` client.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (distinct from and stronger than the race-based TOCTOU in `QubesOS__qubes-core-vchan-xen__48-blocking-toctou`, and affects `libvchan_wait()` and `libvchan_is_open()` too).

- **`r43` comparison:**
  - `libvchan__arm_death_watch()` (`io.c:155`): **`r44`-only** (added in PR #48).
  - `libvchan_is_open()` (`io.c:469-474`): **present in both `r43` (`r43/vchan/io.c:256-261`) and `r44`**.

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/io.c:libvchan__arm_death_watch` and `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/io.c:libvchan_is_open`.
  - Checked hits:
    - `qubes-core-vchan-xen/windows/src/io.c:139-167` (`libvchan_is_open`): shares the same unchecked `if (ret == 2)` without `is_server` (`windows/src/io.c:144`), though `EVTCHNSTAT_interdomain` is `#if 0`'d out there and Windows only runs inside a guest.
    - `qubes-core-vchan-xen/vchan/init.c:136-248` (`libvchan_client_init_async_finish`): does not inspect `libxenvchan_is_open() == 2` directly (calls `libvchan__watch_peer_death()` at `init.c:241`).

- **Confidence:** `medium` — the deterministic `libvchan__arm_death_watch()` bypass and live `libvchan_is_open()` `EVTCHNSTAT_interdomain` skip are 100% verified from source and `libxenvchan.so` disassembly; rated `medium` because the single-VM dom0 helper hang alone is lower impact than `LEAD Q44-G-0002-01` and the unprivileged-domain `EVTCHNOP_status` dying-domain behavior still needs live verification.

---

## LEAD Q44-G-0002-03 | qubes-core-vchan-xen/vchan/io.c:110 | libvchan__watch_peer_death() conflates dead/dying peer (0) with unavailable domctl (-1), leaving blocking calls without death detection

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0` (`libvchan_server_init()` `init.c:63` and `libvchan_client_init_async_finish()` `init.c:241` -> `libvchan__watch_peer_death()` `io.c:97-142` -> subsequent blocking `libvchan_{write,send,read,recv,wait}` calls in `qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `qubesdb-daemon`, `qrexec-client`).

- **Attacker control, vulnerable code, and failure mode:**
  - A guest can crash or shut down (`SCHEDOP_shutdown`) immediately after `libxenvchan_client_init()` or `libxenvchan_server_init()` succeeds and before `libvchan__watch_peer_death()` executes.
  - Vulnerable code (`qubes-core-vchan-xen/vchan/io.c:110-111`, and bypass sites `io.c:231,264,283,308`):
    ```c
        if (libvchan__domctl_alive(ctrl->xc_handle, ctrl->remote_domain) != 1)
            return;
    ```
  - `libvchan__domctl_alive()` (`io.c:42-59`) returns `1` (alive), `0` (dead or dying), or `-1` (domctl unavailable). When it returns `0`, `libvchan__watch_peer_death()` returns early without setting `ctrl->death_xs` and **without setting `ctrl->peer_dead = true`**.
  - Consequently, `ctrl->death_xs` is `NULL` and `ctrl->peer_dead` is `false`. Subsequent calls to `libvchan_write()` (`io.c:231`), `libvchan_send()` (`io.c:264`), `libvchan_read()` (`io.c:283`), `libvchan_recv()` (`io.c:308`), and `libvchan__wait_event()` (`io.c:184`) see `!ctrl->death_xs` and fall directly into blocking `libxenvchan_*()` (e.g., `qrexec-daemon.c:241` `handle_agent_hello()` calling `libvchan_recv()`, or `qubes-guid` calling `read_data()` -> `libvchan_read()`), hanging forever because the already-dying domain will never send an event and holding its mapped grant pages (`(null)` domain in `xl list`).
  - Note also that even if `libvchan__watch_peer_death()` set `ctrl->peer_dead = true` when `domctl_alive == 0`, `libvchan_write`/`send`/`read`/`recv` check `!ctrl->death_xs` before invoking `libvchan__wait_event()` and never check `ctrl->peer_dead` directly when `ctrl->death_xs == NULL`, so those checks would also need to respect `ctrl->peer_dead` (or set `death_xs` / check `peer_dead` up front).

- **Preconditions & unverified assumptions:**
  - Qubes OS R4.4 (`qubes-core-vchan-xen` with PR #48) in dom0.
  - Remote domain transitions to `XEN_DOMINF_dying` (or is destroyed) in the narrow window between `libxenvchan_{server,client}_init()` and `libvchan__watch_peer_death()`, followed by a blocking vchan call without an intervening `libvchan_is_open()` check.

- **Decisive observation for verification:**
  - In a harness or dom0 test where the remote domain is destroyed (or `libvchan__domctl_alive()` returns `0`) immediately before `libvchan__watch_peer_death(ctrl)` runs, invoke blocking `libvchan_recv()` / `libvchan_read()` / `libvchan_wait()`. Before the fix, `ctrl->death_xs == NULL`, `ctrl->peer_dead == false`, and the call blocks indefinitely in `libxenvchan_*()`; after fixing `libvchan__watch_peer_death()` to set `ctrl->peer_dead = true` on `ret == 0` (and honoring `ctrl->peer_dead` in blocking I/O paths even when `!ctrl->death_xs`), the call returns `-1` immediately (after draining any already-buffered data for reads).

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (not previously reported).

- **`r43` comparison:**
  - **`r44`-only** (`libvchan__watch_peer_death()` was introduced in `r44` PR #48).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/io.c:libvchan__arm_death_watch` (which ranked `libvchan__watch_peer_death` #2 and `vchan-socket-proxy.c:connect_vchan` #6).
  - Checked `vchan-socket-proxy.c:262-268`: `connect_vchan()` explicitly separates `ret == -1 && errno == ESRCH` and `ret == 0 && (dominfo.flags & XEN_DOMINF_dying)` from `EPERM` -> not vulnerable.

- **Confidence:** `low` — the code defect at `io.c:110` is unambiguous, but exploitation requires winning a narrow init-time window and only hangs the attacking guest's own dom0 helper process (single-VM helper DoS / `(null)` domain leak).

---

## LEAD Q44-G-0002-04 | qubes-core-vchan-xen/vchan/io.c:240 | Shared-memory TOCTOU in libvchan_{write,send,read,recv} lets guest bypass @releaseDomain death watch (known unfixed in r44)

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0` (compromised guest -> dom0 `qrexec-daemon`, `qubes-guid`, `pacat-simple-vchan`, `qubesdb-daemon`, `qrexec-client`).
  - Call chain: any blocking dom0 caller invoking `libvchan_write()` (`io.c:223-255`), `libvchan_send()` (`io.c:257-274`), `libvchan_read()` (`io.c:276-292`), or `libvchan_recv()` (`io.c:301-318`), e.g., `qrexec-daemon.c:1321,1454,1468,1501,1546` (`libvchan_recv`), `txrx-vchan.c:58,72` (`libvchan_write`/`libvchan_read`).

- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted peer controls `wr_cons` (for dom0 writes) and `rd_prod` (for dom0 reads) in the shared vchan ring page.
  - Vulnerable code (`qubes-core-vchan-xen/vchan/io.c:240-250`, and symmetric patterns at `266-273`, `284-291`, `310-317`):
    ```c
            space = libxenvchan_buffer_space(xenvchan);
            if (space == 0) {
                if (libvchan__wait_event(ctrl, false) &&
                        libxenvchan_buffer_space(xenvchan) == 0)
                    return -1;
                continue;
            }
            if ((size_t)space > size - pos)
                space = size - pos;
            ret = libxenvchan_write(xenvchan, (char*)data + pos, space);
    ```
  - Because `xenvchan->blocking` remains `1` when calling `libxenvchan_{write,send,read,recv}()`, a guest that flips `wr_cons` or `rd_prod` in shared memory between the wrapper's space/ready check and `libxenvchan_*()`'s internal re-read causes `libxenvchan_*()` to see insufficient space/data and call `libxenvchan_wait()` (`xenevtchn_pending()`) directly, bypassing `ctrl->death_xs`. When the guest is later destroyed (`qvm-kill`), the dom0 helper remains permanently blocked in `evtchn_read` holding the guest's grant pages, leaving a `(null)` zombie domain in `xl list`.

- **Preconditions & unverified assumptions:**
  - Compromised guest with access to its vchan shared ring page repeatedly flips `rd_prod` or `wr_cons` while a dom0 helper is inside a blocking `libvchan_{write,send,read,recv}` call.
  - Works on default Qubes OS R4.4 (`866285a`), regardless of Xen version.
  - No unverified assumptions: already reproduced live in three arms on Qubes OS 4.3.2 with `r44` `866285a` against stock `qrexec-daemon` (see duplicate check below).

- **Decisive observation for verification:**
  - Run a guest flipping `rd_prod` (or `wr_cons`) against dom0 `qrexec-daemon` (or a direct dom0 caller of the four blocking functions), wait until `/proc/<pid>/wchan` enters `evtchn_read`, run `qvm-kill` on the guest, and observe the dom0 process stay blocked in `evtchn_read` with a `(null)` domain in `xl list`. Switching `xenvchan->blocking` to `0` around the `libxenvchan_*` call and retrying via `libvchan__wait_event()` on `0` return prevents entering `evtchn_read`.

- **Duplicate check:**
  - **Already recorded in tracker, still unfixed in `r44`:** documented in `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md` and `/srv/lanes/qubeswave/ref/tracker/docs/audits/upstream-delta-2026-12-14.md` (judged `bug:low`, held in tracker, not posted upstream; `r44` remains unpatched at `866285a`).

- **`r43` comparison:**
  - **`r44`-only regression/bypass of PR #48 death watch** (`r43` had no death watch at all in `libvchan_{write,send,read,recv}`, so any blocking call could already hang on peer death).

- **Cross-repo variant check (`qubesidx.py`):**
  - Ran `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/io.c:libvchan_write` and `qubesidx.py query --tree r44 "vchan buffer_space data_ready blocking TOCTOU shared ring wait"`.
  - Checked hits:
    - `qubes-core-qubesdb/daemon/db-cmds.c:145-155` (`vchan_write_nonblock`): checks `libvchan_buffer_space()` then calls blocking `libvchan_write()` — same shared-memory TOCTOU pattern (already noted with a `FIXME` comment at `db-cmds.c:142`).
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:71-85,94-108` (`write_data`, `read_data`): checks `libvchan_buffer_space()`/`libvchan_data_ready()` before calling blocking `libvchan_write()`/`libvchan_read()`.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:103-119,280-292` (`vchan_wr`, `discard_buffers`): calls `libxenvchan_write()`/`libxenvchan_read()` after readiness checks (already audited in tracker `XF44-0246` / `ADV:31`).
    - `qubes-core-vchan-xen/windows/src/io.c:44-58`: direct passthroughs without death watch.

- **Confidence:** `low` — technically verified (already proven live in tracker), but already known/tracked and limited to single-VM dom0 helper hang / `(null)` domain leak (non-QSB `bug:low`).
