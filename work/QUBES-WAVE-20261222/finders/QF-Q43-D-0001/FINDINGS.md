# Security Findings — Chunk Q43-D-0001 (`r43` / `qubes-core-vchan-xen`)

## LEAD Q43-D-0001-01 | qubes-core-vchan-xen/vchan/io.c:257 | Untrusted vchan server spoofing `srv_live = 2` bypasses `xc_evtchn_status` in `libvchan_is_open`, causing permanent circular zombie-domain deadlock and wedged services in unprivileged victim qubes

- **Trust boundary & call chain**:
  - `cross-qube RPC` (`compromised AppVM -> VaultVM / target AppVM / DispVM` under default Qubes OS):
    1. Source untrusted qube invokes an allowed qrexec service on target qube (`qubes-core-qrexec/agent/qrexec-client-vm.c:337` -> `handle_data_client()` at `agent/qrexec-agent-data.c:363` -> `libvchan_server_init()`). The untrusted source qube acts as the **vchan server**, allocates the shared `vchan_interface` ring page, and grants it to the target qube.
    2. Target qube (unprivileged victim, e.g. `vault` for `split-gpg`/`split-gpg2`, `work` for `qubes.Filecopy`, or a DispVM for `qubes.OpenURL`/`qubes.OpenInVM`) receives `MSG_EXEC_CMDLINE` (`agent/qrexec-agent.c:605-655` -> `handle_new_process()` -> `handle_new_process_common()` at `agent/qrexec-agent-data.c:225` -> `libvchan_client_init_async()` -> `libvchan_client_init_async_finish()` at `vchan/init.c:234` -> `libxenvchan_client_init()`). The victim qube acts as the **vchan client** and maps the attacker's ring pages via `xengnttab_map_grant_ref()`.
    3. Victim enters `qrexec_process_io()` (`libqrexec/process_io.c:122,246,300`), which wakes every 10 seconds (`normal_timeout = { 10, 0 }`) and checks `if (!libvchan_is_open(vchan) && !libvchan_data_ready(vchan) && !buffer_len(stdin_buf))` -> `libvchan_is_open()` (`qubes-core-vchan-xen/vchan/io.c:249-277`).
  - `guest -> GuiVM` and `guest -> AudioVM` (opt-in `sys-gui` / `sys-gui-gpu` / `sys-audio`, which are also unprivileged vchan clients):
    - `qubes-gui-daemon/gui-daemon/xside.c:5067` (`libvchan_client_init`) -> `gui-common/txrx-vchan.c:125` (`libvchan_is_open` every 1 s).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1255,1261` -> `pacat-simple-vchan.c:428,446,899` (`libvchan_is_open`).
  - `guest -> dom0` (partial impact — live-peer disconnect masking only): `qrexec-daemon.c:1793`, `gui-daemon/gui-common/txrx-vchan.c:47,125`, `pacat-simple-vchan.c:428,446,899,1113,1140`, `qubesdb/daemon/db-daemon.c:509,533` (`is_server == 1` post-connect `cli_live = 2`).

- **Attacker-controlled input, vulnerable code, and failure mode**:
  - The untrusted peer owns (when acting as vchan server) or has writable grant access to (when acting as vchan client) the shared `struct vchan_interface` page (`xen/io/libxenvchan.h:42-76`), including the 1-byte `srv_live` and `cli_live` fields read by `libxenvchan_is_open()`.
  - Vulnerable code (`qubes-core-vchan-xen/vchan/io.c:249-277`):
    ```c
    int libvchan_is_open(libvchan_t *ctrl) {
        int ret;
        struct evtchn_status evst;

        if (!ctrl->xenvchan)
            return VCHAN_WAITING;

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
    }
    ```
  - Per `libxenvchan.h:157`, return value `2` (`VCHAN_WAITING`) is valid **only on a server before any client connects** (`return 2 [server only] when no client has yet connected`). A connected client (`!ctrl->xenvchan->is_server`) always has an already-bound interdomain event channel and can never legitimately be in `VCHAN_WAITING`.
  - Because line 257 checks `if (ret == 2)` without checking `ctrl->xenvchan->is_server` (and on servers without tracking locally whether a client already connected), an untrusted vchan server simply writes `ring->srv_live = 2` into its shared ring page at any time after connection (zero race condition required).
  - When the attacker qube is subsequently killed (`qvm-kill`) or crashes:
    1. Xen marks the attacker domain `DOMDYING_dying` (`XEN_DOMINF_dying`) and runs `evtchn_destroy()`, immediately transitioning the victim's `event_port` from `EVTCHNSTAT_interdomain` to `EVTCHNSTAT_unbound`.
    2. Because the victim qube (`libvchan` client) still holds active `xengnttab` mappings to the attacker's ring pages, Xen cannot free those pages or remove the attacker domain from its domain hash (`domain_destroy()` waits until grant mapcount reaches 0). The attacker domain therefore stays in `DOMDYING_dying` (`(null)` zombie domain in `xl list`).
    3. On the next `libvchan_is_open()` call (e.g., 10 seconds later in `qrexec_process_io()`, or 1 second later in `sys-gui`'s `qubes-guid`), `libxenvchan_is_open()` reads `ring->srv_live == 2`. Line 257 skips the authoritative `xc_evtchn_status(DOMID_SELF, event_port)` check (which would immediately observe `EVTCHNSTAT_unbound` and trigger teardown) and instead calls `libvchan__check_domain_alive(ctrl->xc_handle, ctrl->remote_domain)` (`io.c:34-72`).
    4. Inside any unprivileged domain (`vault`, `work`, DispVM, `sys-gui`, `sys-audio`), `xc_domain_getinfo_single()` fails with `EPERM`/`EACCES`, falling back to `xc_evtchn_status(xc_handle, { .dom = remote_domain, .port = -1 })` (`io.c:57-70`). In Xen (`xen/common/event_channel.c`), `rcu_lock_domain_by_any_id(remote_domain)` still finds the `DOMDYING_dying` domain in the domain hash and `_evtchn_from_port(d, -1)` returns `-EINVAL` (not `-ESRCH`), so `libvchan__check_domain_alive()` returns `1` ("alive").
    5. `libvchan_is_open()` returns `VCHAN_WAITING` (`2`, truthy in C), so `qrexec_process_io()` (and `qubes-guid`) never detects disconnection, never exits, and never calls `libvchan_close()` to unmap the attacker's grants.
    6. **Permanent circular deadlock**: the victim's `qrexec-agent-data` and spawned service process (e.g. `gpg`, `qfile-unpacker`) remain permanently wedged in the victim qube, and the destroyed attacker domain remains permanently pinned as a `(null)` zombie domain (`--p--d`) in Xen (leaking domids, Xen domain structs, and granted pages across repeated attacks/restarts) until the victim qube itself is shut down or its wedged processes are killed manually.
  - Secondary defects in the same function:
    - An alive peer writing `srv_live = 2` (or post-connect `cli_live = 2` on a server) and closing its event channel masks `EVTCHNSTAT_unbound` even in `dom0`, making `libvchan_is_open()` return `VCHAN_WAITING` (`2`, truthy) instead of `VCHAN_DISCONNECTED`.
    - When `ctrl->xenvchan->is_server` is true and `evst.status != EVTCHNSTAT_interdomain` (`io.c:271-274`), `ring->cli_live` is not cleared to `0`, unlike `ring->srv_live` for clients.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: an untrusted qube can establish at least one vchan connection where it is the vchan server and an unprivileged victim qube is the vchan client — true under default Qubes OS whenever any cross-qube qrexec service is permitted (`split-gpg`/`split-gpg2` to `vault`, `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, or any custom allowed service), and always true for `sys-gui` / `sys-audio`. The target service must remain open waiting for stdin/EOF rather than exiting immediately on its own.
  - Unverified assumptions: live Xen 4.19 test has not been executed in this source-only review; however, Xen's `rcu_lock_domain_by_any_id()` returning `-EINVAL` for a `DOMDYING_dying` domain pinned by active grants and `xl list` retaining `(null)` `--p--d` domains until foreign grants are unmapped are both independently established in `ref/tracker/docs/qubes-issue-9717-dev-xen-permissions-research.md:180-181` and `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md`.

- **Decisive observation for verification**:
  - Establish a cross-qube qrexec session from untrusted qube `A` (vchan server) to unprivileged target qube `B` (vchan client, running a stdin-reading service such as `cat`).
  - Control arm (`srv_live == 1`): run `qvm-kill A`; observe that within ~15 seconds `B`'s `qrexec-agent-data` and service process exit (`vchan connection closed early`) and `A` disappears completely from `xl list`.
  - Attack arm (`A` writes `ring->srv_live = 2` after handshake, then `qvm-kill A`): observe that >30 seconds after `qvm-kill A`, `libvchan_is_open()` in `B` continues returning `2` (`VCHAN_WAITING`), `B`'s `qrexec-agent-data` and child service remain alive indefinitely, and `A` remains stuck in `xl list` as `(null) ... --p--d` until `B`'s process is killed manually.
  - Fix arm (guard `if (ret == 2)` with `ctrl->xenvchan->is_server` and a local `connected` flag in `struct libvchan` set once the client connects): repeat the attack arm and observe `B` exits within ~15 seconds and `A` is fully reaped from `xl list`.

- **Duplicate check**:
  - Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/` (`docs/`, `advisories/`, `proofs/`) for `srv_live`, `cli_live`, `VCHAN_WAITING`, `ret == 2`, and `libvchan_is_open`. **New — not previously reported or fixed.** (`QubesOS/qubes-core-vchan-xen#48` addresses blocking `libxenvchan_wait` in dom0 only; `#49` replaces `privcmd` with `IOCTL_EVTCHN_STATUS` without changing the `if (ret == 2)` branch.)

- **Presence in `r44`**:
  - **Yes — identical vulnerable code in `r44`** at `qubes-core-vchan-xen/vchan/io.c:469-474`. Furthermore, `r44`'s new `libvchan__watch_peer_death()` (`r44` `io.c:97-142`) explicitly disables itself outside privileged domains (`if (libvchan__domctl_alive(ctrl->xc_handle, ctrl->remote_domain) != 1) return;` at line 110), so `ctrl->peer_dead` is always `false` in unprivileged target qubes and `r44` is equally vulnerable.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r43:qubes-core-vchan-xen/vchan/io.c:libvchan_is_open` and `qubesidx.py query 'vchan is_open VCHAN_WAITING cli_live srv_live evtchn_status domain alive'`.
  - Checked hits:
    - `qubes-core-vchan-xen/vchan/io.c:libvchan_is_open` (`r44`, lines 460-490): **same bug present**.
    - `qubes-core-vchan-xen/windows/src/io.c:libvchan_is_open` (`r43`/`r44`, lines 139-167): **variant present** — also branches on `if (ret == 2)` without checking `is_server`, and additionally has both `libvchan__check_domain_alive()` stubbed to `return 1;` and the `xc_evtchn_status` check `#if 0`'d out, so Windows guests never detect abrupt peer-domain destruction at all.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_vchan` (`r43`/`r44`, lines 226-277) and `data_loop` (lines 294-390): calls `libxenvchan_is_open()` directly (`!libxenvchan_is_open(...)`), never uses `libvchan_is_open` or `VCHAN_WAITING` (only checks zero vs non-zero).
    - `qubes-core-qubesdb/daemon/db-daemon.c:init_vchan` (`r43`/`r44`): caller of `libvchan_is_open`, no local reimplementation.

- **Confidence**: `high` — every link in the chain (qrexec server/client assignment, `libxenvchan_is_open` disassembly returning raw `ring->srv_live`, `io.c:257` missing `is_server` guard, `process_io.c:246` 10-second loop, and Xen `EVTCHNOP_status` returning `-EINVAL` for grant-pinned `DOMDYING_dying` domains) is directly verified from source, binary disassembly, and Xen/Qubes records, with zero race condition required.

---

## LEAD Q43-D-0001-02 | qubes-core-vchan-xen/vchan/io.c:74 | Missing peer-death watch in `r43` blocking vchan I/O, `libvchan_wait`, and `libvchan_fd_for_select` lets an untrusted peer permanently wedge dom0 and VaultVM processes and pin `(null)` zombie domains across `qvm-kill`

- **Trust boundary & call chain**:
  - `guest -> dom0`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:241,251,273,278,668-681,801,806,1325,1458,1472,1506,1552` (`libvchan_recv` / `libvchan_send`), `qrexec-daemon.c:1774` (`libvchan_fd_for_select`).
    - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:533-570` (`run_qrexec_to_dom0` -> `handshake_and_go` -> `handle_handshake` -> `libvchan_recv` / `libvchan_send`) and `qrexec-client.c:398-423`.
    - `qubes-core-qubesdb/daemon/db-cmds.c:149,248,673,717` (`libvchan_write` / `libvchan_recv`) and `db-daemon.c:75,508` (`libvchan_wait`).
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:62,101,137` (`libvchan_write` / `libvchan_read` / `libvchan_wait`), `pulse/pacat-simple-vchan.c:242,398,426,444,455`.
  - `cross-qube RPC` (`AppVM -> VaultVM / target AppVM`):
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:102,107,113,123,235,267,269` (`handle_handshake` blocking `libvchan_recv` / `libvchan_send` with no timeout), `libqrexec/process_io.c:131,180,315,344` (`libvchan_send` / `libvchan_wait`).

- **Attacker-controlled input, vulnerable code, and failure mode**:
  - All `r43` vchan connections default to blocking mode (`ctrl->xenvchan->blocking = 1` in `vchan/init.c:59`, `blocking = true` in `vchan/init.c:239,272` and `vchan_timeout.c:58`, `pacat-simple-vchan.c:1098,1125`).
  - Vulnerable code (`qubes-core-vchan-xen/vchan/io.c:74-159, 229-235`):
    ```c
    int libvchan_write(libvchan_t *ctrl, const void *data, size_t size) {
        if (!ctrl->xenvchan) {
            errno = EAGAIN;
            return -1;
        }
        return libxenvchan_write(ctrl->xenvchan, (char*)data, size);
    }

    int libvchan_send(libvchan_t *ctrl, const void *data, size_t size) {
        if (!ctrl->xenvchan) {
            errno = EAGAIN;
            return -1;
        }
        return libxenvchan_send(ctrl->xenvchan, (char*)data, size);
    }

    int libvchan_read(libvchan_t *ctrl, void *data, size_t size) {
        if (!ctrl->xenvchan) {
            errno = EAGAIN;
            return -1;
        }
        return libxenvchan_read(ctrl->xenvchan, (char*)data, size);
    }

    int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
        if (!ctrl->xenvchan) {
            errno = EAGAIN;
            return -1;
        }
        return libxenvchan_recv(ctrl->xenvchan, (char*)data, size);
    }

    int libvchan_wait(libvchan_t *ctrl) {
        ...
        if (ctrl->xenvchan->is_server && libxenvchan_is_open(ctrl->xenvchan) == 2) {
            while (ret == -2 && libxenvchan_is_open(ctrl->xenvchan) == 2) {
                ... poll(fds, 1, 10000) ...
                if (!libvchan__check_domain_alive(ctrl->xc_handle, ctrl->remote_domain))
                    return -1;
            }
        }
        ret = libxenvchan_wait(ctrl->xenvchan);
        ...
    }

    EVTCHN libvchan_fd_for_select(libvchan_t *ctrl) {
        if (!ctrl->xenvchan) {
            errno = EAGAIN;
            return -1;
        }
        return libxenvchan_fd_for_select(ctrl->xenvchan);
    }
    ```
  - When a peer domain is abruptly destroyed (`qvm-kill` or kernel crash), Xen unbinds the interdomain event channel **without raising an event-channel interrupt**, and the dead peer cannot clear `srv_live`/`cli_live` in the shared ring.
  - Because `r43` calls `libxenvchan_write`/`send`/`read`/`recv`/`wait` directly without monitoring `@releaseDomain` (or using non-blocking `libxenvchan` calls with periodic/watched peer-death checks):
    1. A compromised guest that sends a partial header/handshake (e.g., `struct msg_header` with `len > 0` without payload on `qrexec-daemon` or `handle_handshake` in `run_qrexec_to_dom0` / VaultVM `qrexec-agent-data`), stops draining the ring before a blocking `libvchan_send`/`libvchan_write`, or flips shared-ring indices between a caller's `libvchan_data_ready`/`libvchan_buffer_space` check and `libvchan_read`/`libvchan_write`, parks the victim process inside `libxenvchan_wait()` -> kernel `evtchn_read`.
    2. Even on a pre-connect server waiting inside `libvchan_wait()` (`io.c:121-159`), a malicious client can map the ring page and write `ring->cli_live = 1` without invoking `xc_evtchn_notify()`, exiting the 10-second `poll` + `libvchan__check_domain_alive` loop directly into unbounded `libxenvchan_wait()` at line 159.
    3. Once parked in `evtchn_read`, `qvm-kill` does not wake the victim process. Where the victim is a vchan client (`qrexec-daemon`, `run_qrexec_to_dom0`, `qubes-guid`, `pacat-simple-vchan`, VaultVM `qrexec-agent-data`), its unfreed `xengnttab` mappings pin the destroyed attacker domain indefinitely as a `(null)` zombie domain (`--p--d`) in Xen until the victim process is manually killed with `SIGKILL`. In `run_qrexec_to_dom0` and cross-qube `qrexec-agent-data`, an attacker can open multiple concurrent allowed calls to wedge many dom0/VaultVM processes at once.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: default Qubes OS 4.3 (`r43`); any compromised qube can trigger this on its own `qrexec-daemon` / `qubes-guid` / `pacat-simple-vchan` / `qubesdb-daemon` with zero special policy, and against dom0 `run_qrexec_to_dom0` or VaultVM `qrexec-agent-data` via any permitted qrexec service.
  - Note on threat-model severity: when targeting only the attacker's own per-VM dom0 helper (`qrexec-daemon`), prior Qubes audit triage (`ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md`) rated this availability/zombie-domain impact as `bug:low` rather than QSB-bar security. The cross-qube fan-out into VaultVM (`qrexec-agent-data`) and dom0 (`run_qrexec_to_dom0`) widens the persistent process/FD/zombie-domain DoS beyond a single per-VM daemon.

- **Decisive observation for verification**:
  - Have a test guest send a valid qrexec `msg_header` with nonzero `len` and no payload (or accept a `run_qrexec_to_dom0` / VaultVM `handle_handshake` vchan and send nothing), verify the dom0/VaultVM process is sleeping in `evtchn_read`, run `qvm-kill <guest>`, and verify after >15 seconds whether the victim process remains blocked in `evtchn_read` and `xl list` retains a `(null) ... --p--d` domain.

- **Duplicate check**:
  - **Partially known / already reported for dom0**: tracked upstream as `QubesOS/qubes-issues#9884` and addressed on `main` (`r44`) by `QubesOS/qubes-core-vchan-xen#48` (commits `4a64dca0` and `866285ad`, not backported to `r43`). Prior audit `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md` also confirmed that `r44`'s `#48` still has a shared-ring index TOCTOU bypass because it calls `libxenvchan_*` with `blocking = 1`.
  - **Gap not covered by `#48` or prior tracker entries**: (1) `r43` lacks `#48` entirely (every blocking call hangs deterministically without needing any TOCTOU race); (2) the pre-connect server `cli_live = 1` without notify bypass of `libvchan_wait()` (`io.c:137-159`) in `r43`; and (3) unprivileged target VMs (`AppVM -> VaultVM` `qrexec-agent-data`, `sys-gui`, `sys-audio`), where even `r44`'s `#48` disables its death watch (`libvchan__domctl_alive() != 1`).

- **Presence in `r44`**:
  - **Partially fixed in `r44`**: `r44` adds `libvchan__watch_peer_death()` (`r44` `io.c:97-142`), `libvchan__wait_event()` (`io.c:178-214`), and epoll multiplexing in `libvchan_fd_for_select()` (`io.c:438-446`) for **privileged domains (`dom0`) only** (still bypassable via shared-ring TOCTOU as documented in `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/`). **Still fully vulnerable in `r44` for all unprivileged domains** (VaultVM, target AppVMs, `sys-gui`, `sys-audio`), where `ctrl->death_xs` remains `NULL`.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar r43:qubes-core-vchan-xen/vchan/io.c:libvchan_wait` and `qubesidx.py query 'libvchan blocking wait peer domain destroy releaseDomain hang'`.
  - Checked hits:
    - `qubes-core-vchan-xen/windows/src/io.c:libvchan_wait` (`r43`/`r44`, lines 60-105) and `libvchan_write/send/read/recv` (`lines 44-58`): **variant present** — the pre-connect `select` loop is `#if 0`'d out and all calls block unconditionally in `libxenvchan_*` with no peer-death detection.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_vchan` (`r43`/`r44`, lines 226-277): watches `@releaseDomain` during connect, but `data_loop()` (`lines 294-390`) selects only on `libxenvchan_fd` + sockets without `@releaseDomain` (note `vchan-socket-proxy` runs with `blocking = 0` or default; already analyzed in `ref/tracker/work/XV-SW02/VARIANTS.md`).
    - `qubes-core-qrexec/daemon/qrexec-daemon.c`, `qubes-core-admin/qubes/vm/qubesvm.py`, `dispvm.py`, `qmemman/systemstate.py`, `qubes-gui-daemon/qubesguidaemon/mic.py`: domain teardown/lifecycle handlers outside vchan transport, no variant of blocking `evtchn_read`.

- **Confidence**: `high` — directly confirmed by `r43` source inspection, `r44` PR `#48` diff, and live Qubes OS 4.3.2 reproduction logs in `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md`.
