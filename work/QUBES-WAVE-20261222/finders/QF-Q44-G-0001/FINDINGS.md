# Findings: Q44-G-0001 (`qubes-core-vchan-xen/vchan/init.c:1-286`)

## LEAD Q44-G-0001-01 | qubes-core-vchan-xen/vchan/init.c:241 | Peer death before libvchan__watch_peer_death disables death watch and hangs dom0 qrexec-daemon

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` (compromised AppVM/DispVM/TemplateVM acting as vchan server against its per-VM dom0 `qrexec-daemon`).
  - Call chain:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:395` (`init`) -> `qubes-core-qrexec/libqrexec/vchan_timeout.c:58` (`qubes_wait_for_vchan_connection_with_timeout`) -> `qubes-core-vchan-xen/vchan/init.c:136` (`libvchan_client_init_async_finish`, `blocking=true`) -> `init.c:235` (`libxenvchan_client_init`) -> `init.c:241` (`libvchan__watch_peer_death`) -> `qubes-core-vchan-xen/vchan/io.c:110` (`libvchan__domctl_alive`); immediately followed by `qrexec-daemon.c:410` (`handle_agent_hello`) -> `qrexec-daemon.c:241` (`libvchan_recv`) -> `qubes-core-vchan-xen/vchan/io.c:308` -> `io.c:317` (`libxenvchan_recv` -> `libxenvchan_wait`).
    - Also reached via `qrexec-daemon.c:404` (`init` without timeout) and `qrexec-daemon.c:1641` (`handle_agent_restart`) -> `init.c:250` (`libvchan_client_init`) -> `init.c:274` (`libvchan_client_init_async_finish`, `blocking=true`) -> `qrexec-daemon.c:1646` (`handle_agent_hello`) -> `qrexec-daemon.c:241` (`libvchan_recv`).
    - Secondary site in same chunk: `init.c:63` (`libvchan_server_init`), which also ignores a dead/dying peer from `libvchan__watch_peer_death(ctrl)` (though dom0 server callers `qrexec-client.c:405` and `db-daemon.c:729` mitigate indefinite hangs via connection timeouts and `libvchan_is_open()`).

- **Attacker control, vulnerable code, and failure mode**:
  - The untrusted guest controls `/local/domain/<guest>/data/vchan/0/512/{ring-ref,event-channel}`, the shared ring page contents (`ring->srv_live`, ring indices), and when it publishes those keys relative to crashing/shutting down (leaving `ring->srv_live == 1` in the granted page).
  - Vulnerable code in `qubes-core-vchan-xen/vchan/init.c:226-245`:
    ```c
    /* when got here, wait is over, attempt to connect */
    xs_close(ctrl->xs);
    ctrl->xs = NULL;

    /* cut trailing /event-channel */
    tmp_str = strrchr(ctrl->xs_path, '/');
    assert(tmp_str);
    *tmp_str = '\0';

    ctrl->xenvchan = libxenvchan_client_init(NULL, ctrl->remote_domain, ctrl->xs_path);
    free(ctrl->xs_path);
    ctrl->xs_path = NULL;
    if (!ctrl->xenvchan)
        goto err;
    ctrl->xenvchan->blocking = blocking;
    libvchan__watch_peer_death(ctrl);
    /* notify server */
    xc_evtchn_notify(ctrl->xenvchan->event, ctrl->xenvchan->event_port);
    return 0;
    ```
  - Partner code in `qubes-core-vchan-xen/vchan/io.c:97-112` and `io.c:301-318`:
    ```c
    void libvchan__watch_peer_death(libvchan_t *ctrl) {
        ...
        if (libvchan__domctl_alive(ctrl->xc_handle, ctrl->remote_domain) != 1)
            return;
        ...
    }

    int libvchan_recv(libvchan_t *ctrl, void *data, size_t size) {
        struct libxenvchan *xenvchan = ctrl->xenvchan;
        ...
        if (xenvchan->blocking && ctrl->death_xs &&
                size <= (1U << xenvchan->read.order)) {
            ...
        }
        return libxenvchan_recv(xenvchan, (char*)data, size);
    }
    ```
  - What goes wrong: `init.c:227` closes the initial `ctrl->xs` (which watched `@releaseDomain`), `init.c:235` maps the guest's shared ring (`ring->srv_live == 1`, `ring->cli_live = 1`) and binds the interdomain event channel, and then `init.c:241` calls `libvchan__watch_peer_death(ctrl)`. If the peer domain enters `XEN_DOMINF_dying` or disappears (`ESRCH`) before `io.c:110` runs (or if `xs_open`/`xs_watch`/`epoll_create1` fails inside `io.c:112-130`), `libvchan__domctl_alive()` returns `0`, which `io.c:110` (`!= 1`) conflates with `-1` (unprivileged domctl unavailable). `libvchan__watch_peer_death()` returns without opening `ctrl->death_xs` and without setting `ctrl->peer_dead = true`. `init.c:241-244` ignores this and returns `0` (connected). Immediately afterward, `qrexec-daemon` calls `handle_agent_hello()` -> blocking `libvchan_recv()` (`qrexec-daemon.c:241`), without calling `libvchan_is_open()` first. Because `ctrl->death_xs == NULL`, `io.c:308` skips the death-watch loop and calls blocking `libxenvchan_recv()` directly; `libxenvchan_is_open()` only inspects `ring->srv_live` (still `1`) and `ring->cli_live` (`1`), so it enters `libxenvchan_wait()` on `/dev/xen/evtchn` forever (Xen sends no event on domain death). During startup (`qrexec-daemon.c:331-358`), the parent `qrexec-daemon` also polls `pipes[0]` indefinitely without a timeout. Because the hung dom0 process keeps the guest's grant page mapped, Xen cannot finish reclaiming the domain, leaving a zombie `(null)` domain in `xl list` (defeating PR #48 / `qubes-issues#9884`).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS R4.4 configuration (dom0 `qrexec-daemon` with `qubes-core-vchan-xen` PR #48 enabled).
  - Requires a timing race: `libxenvchan_client_init()` (`init.c:235`) must succeed in mapping the guest's ring page and binding the event channel before `domain_kill()` tears them down, while `XEN_DOMINF_dying` (or `ESRCH`) must be set before `libvchan__domctl_alive()` executes at `io.c:110`.
  - Unverified assumption: exact width of the race window between `xengnttab_map_grant_ref_notify` / `xenevtchn_bind_interdomain` inside `libxenvchan_client_init()` and `xc_domain_getinfo_single()` at `io.c:45` under live Xen `domain_kill()`, and whether a guest can trigger it reliably without concurrent `qvm-kill`.
  - Threat-model note: impact is a stuck per-VM dom0 `qrexec-daemon` and a leftover zombie `(null)` domain for that same qube (same reliability / denial-of-service class as `qubes-issues#9884` and the `io.c` PR #48 ring-index TOCTOU lead; does not expose other qubes' data or grant code execution in dom0, so non-QSB under the Qubes threat model).

- **Decisive verification observation**:
  - With a test harness or live dom0 `libvchan` client connecting to a guest server whose ring keeps `srv_live = 1` and empty ring (`prod == cons`), inject or trigger domain destruction (`XEN_DOMINF_dying` / `ESRCH`) between `libxenvchan_client_init()` returning (`init.c:235`) and `libvchan__watch_peer_death()` (`init.c:241`):
    - Pre-fix: `libvchan_client_init_async_finish()` returns `0` with `ctrl->death_xs == NULL` and `ctrl->peer_dead == false`, and an immediate blocking `libvchan_recv()` hangs indefinitely in `libxenvchan_wait()` (leaving the guest domain stuck as `(null)` in `xl list` until `qrexec-daemon` is killed).
    - Post-fix (when `libvchan__watch_peer_death()` distinguishes `domctl_alive == 0` to set `ctrl->peer_dead = true` and `libvchan_client_init_async_finish()` checks `ctrl->peer_dead` / returns `-1` after closing `ctrl->xenvchan`, or `libvchan_{read,recv,write,send}` reject `ctrl->peer_dead` even when `ctrl->death_xs == NULL`): connection setup fails promptly with `-1` (or `libvchan_recv()` returns `-1` immediately) and no `(null)` zombie domain remains.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**.
  - Prior tracker audit `AUDIT:upstream-delta-2026-12-14` (`ref/tracker/work/UPSTREAM-DELTA-REVIEW-20261214/leads/qubes-core-vchan-xen-4a64dca06b52.md`) reported a different PR #48 gap: the steady-state shared-ring index double-fetch TOCTOU in `vchan/io.c:240-317`. Neither `history.tsv` nor `ref/tracker/` reports this init-time `domctl_alive() == 0` / `libvchan__watch_peer_death()` conflation at `init.c:241` + `io.c:110`.

- **Other tree (`r43`) status**:
  - `r43` does **not** contain `libvchan__watch_peer_death()` (`init.c:63, 241` were added in `r44` by PR #48). In `r43`, blocking vchan calls lack `@releaseDomain` death watching altogether (the broader pre-PR-#48 `qubes-issues#9884` behavior).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/init.c:libvchan_client_init_async_finish` and `qubesidx.py query "peer death watch domain dying check domctl"`:
    - `qubes-core-vchan-xen/vchan/init.c:libvchan_server_init` (`47-72`): checked; same void `libvchan__watch_peer_death(ctrl)` call at `init.c:63`, mitigated in current dom0 server callers (`qrexec-client.c:405` timeout + `libvchan_is_open`, `db-daemon.c:729` poll + `libvchan_is_open`).
    - `qubes-core-vchan-xen/vchan/io.c:libvchan__watch_peer_death` (`97-142`), `libvchan__domctl_alive` (`42-59`), `libvchan__arm_death_watch` (`149-171`): checked; `io.c:110` is the partner root cause (`!= 1` conflates `0` dead with `-1` unprivileged), and `io.c:231, 264, 283, 308` do not check `ctrl->peer_dead` when `ctrl->death_xs == NULL` (`libvchan__arm_death_watch` at `io.c:166` does set `ctrl->peer_dead = true`, showing the intended behavior once `death_xs` exists).
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_vchan` (`226-277`): checked; explicitly breaks out of connect loop on `ESRCH` or `XEN_DOMINF_dying` (`262-269`), does not use `libvchan__watch_peer_death`.
    - `qubes-core-vchan-xen/windows/src/init.c:libvchan_client_init` (`84-188`) and `windows/src/io.c:libvchan__check_domain_alive` (`30-42`): checked; Windows guest-only implementation, no `libvchan__watch_peer_death`.
    - `qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.domain_list_changed` (`84-144`): checked; Python `@releaseDomain` watcher enumerating `/local/domain` with `domid` check, different pattern.

- **Confidence**: `medium`
  - Why: The code path from `init.c:235` -> `init.c:241` -> `io.c:110` -> `qrexec-daemon.c:410, 1646` -> `qrexec-daemon.c:241` -> `io.c:308, 317` is verified verbatim in source, and the mechanism is deterministic once `XEN_DOMINF_dying` lands in that window; however, the race window has not been measured live, and impact is reliability/per-VM DoS (non-QSB) rather than a confidentiality/integrity break.

---

## LEAD Q44-G-0001-02 | qubes-core-vchan-xen/vchan/init.c:278 | libvchan_client_init leaks ctrl, xc_handle, xs, and xs_path when connect_ret < 0

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` / `guest -> GuiVM` (untrusted guest acting as vchan server for `qrexec-daemon` or `qubes-guid`).
  - Call chain:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:404` (`init`, when `QREXEC_STARTUP_NOWAIT` is set) -> `qubes-core-vchan-xen/vchan/init.c:250` (`libvchan_client_init`) -> `init.c:274` (`libvchan_client_init_async_finish`) -> `init.c:278-281`.
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:1641` (`handle_agent_restart`) -> `init.c:250` (`libvchan_client_init`) -> `init.c:278-281`.
    - `qubes-gui-daemon/gui-daemon/xside.c:5356` (`main`) -> `init.c:250` (`libvchan_client_init`) -> `init.c:278-281`.
    - `qubes-core-qubesdb/daemon/db-daemon.c:741` (`init_vchan`, VM side connecting to dom0) -> `init.c:250` (`libvchan_client_init`).

- **Attacker control, vulnerable code, and failure mode**:
  - The untrusted guest controls `/local/domain/<guest>/data/vchan/<client>/<port>/{event-channel,ring-ref}` in XenStore. By writing a non-empty invalid value (e.g., `"0"` or `"invalid"`) to `event-channel` or omitting/revoking `ring-ref`, the guest makes `libxenvchan_client_init()` (`init.c:235`) return `NULL`, causing `libvchan_client_init_async_finish()` to return `-1` (`init.c:238-239, 246-247`).
  - Vulnerable code in `qubes-core-vchan-xen/vchan/init.c:273-281`:
    ```c
        if (vchan_wait.revents & POLLIN) {
            connect_ret = libvchan_client_init_async_finish(ctrl, true);
        }
    } while (connect_ret > 0);

    if (connect_ret < 0) {
        /* error, ctrl already cleaned up */
        return NULL;
    }
    ```
  - What goes wrong: Contrary to the stale comment at `init.c:279`, `libvchan_client_init_async_finish()` never cleans up `ctrl` on error (`init.c:161, 246-247`), matching the async API contract in `vchan/libvchan.h:56-59` (*"If connection attempt failed or should be aborted, call libvchan_close() to clean up"*). Returning `NULL` at `init.c:280` without calling `libvchan_close(ctrl)` leaks `ctrl` (heap struct), `ctrl->xc_handle` (`/dev/xen/privcmd` FD), and—for failures before `init.c:227` (such as peer death at `init.c:213`, `xs_watch` error at `init.c:203`, or `xs_check_watch` error at `init.c:161`)—also leaks `ctrl->xs` (XenStore socket FD, active watches, and the `libxenstore` reader thread) and `ctrl->xs_path`. Note also the companion leak in `vchan/io.c:414` (`if (ctrl->xenvchan && ctrl->xs_path)` skips `free(ctrl->xs_path)` when `ctrl->xenvchan == NULL`).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Triggerable by any compromised guest whose dom0/GuiVM peer calls `libvchan_client_init()`.
  - Important mitigation in current Qubes OS callers: every caller of `libvchan_client_init()` in `trees/r44` terminates its process immediately on `NULL` return (`qrexec-daemon.c:407` calls `exit(3)`, `qrexec-daemon.c:1644` -> `1779` returns `1` from `main()`, `xside.c:5359` calls `exit(1)`, `db-daemon.c:745` -> `265`/`1034` exits), so the kernel immediately reclaims the leaked memory, FDs, and thread. Exploitation as a persistent FD/memory/thread exhaustion DoS requires a long-lived caller that retries `libvchan_client_init()` after failure.

- **Decisive verification observation**:
  - Under ASan/LSan (or inspecting `/proc/self/fd` and thread count) in a harness calling `libvchan_client_init()` when `libvchan_client_init_async_finish()` returns `-1` (e.g., invalid guest XenStore `event-channel`/`ring-ref` or dead peer):
    - Pre-fix: `libvchan_client_init()` returns `NULL` while leaking the `libvchan_t` allocation, open `xc_handle` FD (and `xs` FD/thread + `xs_path` if failed before `init.c:227`), reported by LSan and FD count delta.
    - Post-fix (calling `libvchan_close(ctrl)` before `return NULL`, plus unconditionally freeing `ctrl->xs_path` in `io.c:414`): zero leaked allocations, zero leaked FDs, and no lingering `libxenstore` reader thread.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **Already reported/patched in tracker, still unfixed upstream in `r44` and `r43`**.
  - Existing tracker artifacts: `ref/tracker/patches/verified/userspace-c/11327b-qubes-core-vchan-xen-init-cleanup-main.patch` (and `-r43.patch`), linked to `QubesOS/qubes-issues#11327` and `ADV:31` (`31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp.md`, Bug 2 companion patch, non-QSB).

- **Other tree (`r43`) status**:
  - **Yes**, `r43` (`qubes-core-vchan-xen/vchan/init.c:276-279`) has the identical missing `libvchan_close(ctrl)` bug.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-vchan-xen/vchan/init.c:libvchan_client_init` and `qubesidx.py query "xenstore watch client init cleanup leak on error"`:
    - `qubes-core-vchan-xen/vchan/io.c:libvchan_close` (`409-436`): checked; has the companion bug at `io.c:414` where `ctrl->xs_path` is only freed inside `if (ctrl->xenvchan && ctrl->xs_path)`, leaking `ctrl->xs_path` whenever an async client init is closed before `ctrl->xenvchan` is created (reachable in `pacat-simple-vchan.c:1387-1396` reconnect loop if `play_ctrl` connects and closes while `rec_ctrl` is still waiting; already patched in `11327b`).
    - `qubes-core-vchan-xen/windows/src/init.c:libvchan_client_init` (`84-188`): checked; `fail:` label (`178-187`) properly releases `path_watch_handle`, `path_watch_event`, `xc_handle`, and `ctrl`. Not affected.
    - `qubes-core-qrexec/libqrexec/vchan_timeout.c:qubes_wait_for_vchan_connection_with_timeout` (`8-69`): checked; delegates cleanup on `-1` return to callers (`qrexec-daemon-common.c:548` calls `libvchan_close(data_vchan)`; `qrexec-daemon.c:398` and `qrexec-agent-data.c:232` exit immediately).
    - `qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_play_async_connect` (`1090-1115`) and `vchan_rec_async_connect` (`1117-1142`): checked; on `ret < 0`, calls `quit(u, 1)` which reaches `libvchan_close()` at `1389, 1393` and exits.
    - `qubes-core-qubesdb/daemon/db-daemon.c:init_vchan` (`707-752`): checked; calls `libvchan_client_init` in VM mode and exits on failure.

- **Confidence**: `low`
  - Why: While the resource-leak code bug at `init.c:278-281` is 100% confirmed (and already has a verified tracker patch `11327b`), its security impact in Qubes OS defaults is low because every current Qubes caller of `libvchan_client_init()` terminates its process immediately upon receiving `NULL`, preventing cross-boundary resource exhaustion.
