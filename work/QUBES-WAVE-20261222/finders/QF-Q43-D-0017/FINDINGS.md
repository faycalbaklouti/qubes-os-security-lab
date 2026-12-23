# Security Audit Findings: Q43-D-0017

Chunk: `Q43-D-0017` (`r43`, `qubes-core-qrexec/daemon/qrexec-daemon.c:1-879`, 23 functions).

## LEAD Q43-D-0017-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:668 | Cross-qube persistent DoS: compromised peer kills target qube's `qrexec-daemon` with >4 KiB service argument

- **Trust boundary:** `compromised AppVM / TemplateVM -> higher-trust or peer target qube's dom0 qrexec-daemon` (e.g., `TemplateVM -> sys-net` or `sys-whonix`, `anon-whonix -> sys-whonix`, `AppVM -> sys-gui` / `vault` / peer qube).
- **Exact call chain:**
  1. Attacker qube `A` runs its own control vchan server on port `512` (`VCHAN_BASE_PORT`) with `65536`-byte rings instead of stock `4096`-byte rings (`agent/qrexec-agent.c:411`); `A`'s `qrexec-daemon` maps `A`'s advertised ring order (`daemon/qrexec-daemon.c:395` / `1647` -> `qubes-core-vchan-xen/vchan/init.c:236`).
  2. `A` sends `MSG_TRIGGER_SERVICE3` or `MSG_TRIGGER_SERVICE4` with an allowed service name and a ~4,500-byte argument (`<= MAX_SERVICE_NAME_LEN = 65000`, `libqrexec/qrexec.h:42`). `A`'s `qrexec-daemon` accepts it in `handle_message_from_agent()` (`daemon/qrexec-daemon.c:1506` / `1552`) because `A`'s control ring is 64 KiB.
  3. After policy returns `allow`, `handle_execute_service_child()` (`daemon/qrexec-daemon.c:1265-1275`) formats `cmd = "%s:QUBESRPC %s%s %s"` and calls `qrexec_execute_vm()` (`daemon/qrexec-daemon-common.c:109-196`), which connects to **target qube `B`'s** dom0 socket (`/var/run/qubes/qrexec.<B>`) and sends `MSG_EXEC_CMDLINE` with `hdr.len > 4096` (`<= MAX_QREXEC_CMD_LEN = 65535`).
  4. Target `B`'s `qrexec-daemon` runs `handle_message_from_client()` (`:757`) -> `handle_cmdline_message_from_client()` (`:709`) -> `handle_cmdline_body_from_client()` (`:560-690`).
  5. At `:668-683`, target `B`'s `qrexec-daemon` calls `libvchan_send(vchan, params, hdr->len)` (or `libvchan_send(vchan, buf+default_user_keyword_len_without_colon, send_len)` when `DEFAULT:` is used) over `B`'s stock `4096`-byte control vchan ring. `libxenvchan_send()` returns `-1` immediately for any single send exceeding the ring size, invoking `handle_vchan_error("send buf")` (`:182-186`) -> `exit(1)` -> `atexit(unlink_qrexec_socket)` (`:165-180, 432`).
- **Attacker-controlled data and vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:574-579, 668-683`):**
  The attacker controls both its own control vchan server ring size (as root in `A`) and the service argument length (up to `MAX_SERVICE_NAME_LEN = 65000` bytes).
  ```c
    if (hdr->len > MAX_QREXEC_CMD_LEN) {
        LOG(ERROR, "Too-long packet received from client %d: "
                   "type %" PRIu32 ", len %" PRIu32 "(max %lu)",
                   fd, hdr->type, hdr->len, MAX_QREXEC_CMD_LEN);
        goto terminate;
    }
  ...
    if (libvchan_send(vchan, hdr, sizeof(*hdr)) != sizeof(*hdr))
        handle_vchan_error("send");
    if (use_default_user) {
        int send_len = strlen(default_user);
        if (libvchan_send(vchan, params, sizeof(*params)) != sizeof(*params))
            handle_vchan_error("send params");
        if (libvchan_send(vchan, default_user, send_len) != send_len)
            handle_vchan_error("send default_user");
        send_len = len-default_user_keyword_len_without_colon;
        if (libvchan_send(vchan, buf+default_user_keyword_len_without_colon,
                    send_len) != send_len)
            handle_vchan_error("send buf");
    } else {
        if (libvchan_send(vchan, params, hdr->len) != (int)hdr->len)
            handle_vchan_error("send buf");
    }
  ```
  Target `B`'s `qrexec-daemon` in dom0 exits permanently and unlinks `/var/run/qubes/qrexec.<B>`, `/var/run/qubes/qrexec.<B_domid>`, and `/var/run/qubes/qrexec.uuid:<B_uuid>`. Neither `qrexec-daemon` nor `qubes-qrexec-agent.service` automatically restarts, so target `B` permanently loses all qrexec connectivity (including dom0 `qvm-run`, updates, shutdown hooks, and inter-qube RPC) until `B` is rebooted. Note that even if `B`'s daemon chunked the write without updating `B`'s agent, `B`'s stock `qrexec-agent` fails the same way at `agent/qrexec-agent.c:606` (`libvchan_recv(ctrl_vchan, params, hdr->len)`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Attacker has root inside compromised qube `A` (standard Qubes guest compromise) to recreate its own control vchan server on port 512 with a >4 KiB ring (e.g., 64 KiB) and trigger `handle_agent_restart()` in `A`'s daemon.
  - A policy rule permits `A` to invoke any service accepting a free-form argument (`*`) on target `B`. Under default Qubes OS 4.3 policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy`), non-interactive (`allow`) rules include: `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net` and `qubes.UpdatesProxy * @tag:whonix-updatevm @default allow target=sys-whonix`; with user approval of one `ask` dialog, `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, and `qubes.StartApp` reach any chosen target qube; in GuiVM configurations, `qubes.WindowIconUpdater`/`qubes.Notifications`/`qubes.SyncAppMenus` reach `sys-gui`.
  - Unverified assumption: live Xen behavior when `A` restarts its port-512 server with `read_min=65536, write_min=65536` was verified from `qubes-core-vchan-xen/vchan/init.c`, `daemon/qrexec-daemon.c:1647`, and `h01-qrexec-c` dom0 `/proc/<pid>/maps` ring-size checks, not executed on a live Xen host here (source-review-only constraint).
- **Decisive verification observation:**
  With throwaway qubes `A` (TemplateVM or policy-allowed caller whose control vchan server uses a 64 KiB ring on port 512) and stock `B` (default 4 KiB `qrexec-agent`), invoke an allowed service from `A` to `B` with a 4,500-byte argument. Observe `/var/log/qubes/qrexec.<B>.log` in dom0 ending with `handle_vchan_error: Error while vchan send buf, exiting`, `/var/run/qubes/qrexec.<B>` unlinked, and subsequent `qvm-run B true` from dom0 failing with `No such file or directory` while `A`'s daemon stays alive.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - `QubesOS/qubes-issues#11377` and closed PR `QubesOS/qubes-core-qrexec#261` (`ADV:50`) reported only the *self-DoS* where a stock caller crashes its own daemon (`Error while vchan recv params4(service_name), exiting`), and `ref/tracker/proofs/QubesOS__qubes-core-qrexec__261-v3/README.md` explicitly (and erroneously) stated that on stock packages *"one qube can't make another lose qrexec this way"*.
  - Internal third-pass audit (`ref/tracker/verification/adversarial-review/third-pass/h01-qrexec-c-result.json`, `L1`) did identify this cross-qube attack via an enlarged guest control ring, but rejected it solely because DoS was excluded in that hunt.
  - Status: **unfixed** in upstream `r43` and `r44`, and **not reported upstream as cross-qube DoS**.
- **Comparison with `r44`:**
  Identical vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` is byte-for-byte identical between `r43` and `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_cmdline_body_from_client`:
    - `qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_init` (`596-655`, score `0.7195`) — **VARIANT**: uses single `libvchan_recv(ctrl_vchan, params, hdr->len)` at `:606` on the 4096-byte control ring, so even if the daemon chunked writes, a stock agent still exits on >4 KiB payloads.
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_message_from_agent` (`1448-1589`, score `0.7122`) — **VARIANT**: uses single `libvchan_recv(vchan, untrusted_params3/4, hdr.len)` at `:1506` and `:1552` (the caller self-DoS in `#11377`).
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` (`348-413`, score `0.7404`) — clean (data vchan uses 64 KiB rings and chunked `write_vchan_all`/`read_vchan_all`).
  - `qubesidx.py query "libvchan_send control vchan message larger than ring buffer size exit"`:
    - `qubes-core-qrexec/libqrexec/txrx-vchan.c:write_vchan_all` (`52-64`, score `0.7182`) — properly loops with `libvchan_write`.
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:write_data_exact` (`56-69`, score `0.7434`) — loops with `libvchan_write` instead of `libvchan_send`.
    - `qubes-core-qubesdb/daemon/db-cmds.c:vchan_write_nonblock` (`145-155`, score `0.6931`) — uses non-blocking chunked `libvchan_write`.
- **Confidence:** `high` — every link in the chain (caller vchan server ring order control, `MAX_SERVICE_NAME_LEN = 65000`, `MAX_QREXEC_CMD_LEN = 65535`, single `libvchan_send` -> `handle_vchan_error` -> `exit(1)` on target's 4096-byte ring, and default `90-default.policy` `allow` rules) is directly verified in source and corroborated by the `#261-v3` live trace showing `Error while vchan send buf, exiting`.

---

## LEAD Q43-D-0017-02 | qubes-core-qrexec/daemon/qrexec-daemon.c:241 | Startup timeout bypass: compromised guest or stubdom hangs `qrexec-daemon` and `qubesd` `vm.start()` / `startup_lock` indefinitely during `handle_agent_hello`

- **Trust boundary:** `compromised guest -> dom0` (`qubesd` / `qrexec-daemon`) and `compromised stubdom -> dom0` (HVM qubes with `stubdom-qrexec` enabled).
- **Exact call chain:**
  1. `qubesd` starts a VM (or its stubdom) in `QubesVM.start()` (`qubes-core-admin/qubes/vm/qubesvm.py:1407`) inside `async with self.startup_lock:`, calling `await self.start_qrexec_daemon()` (`qubesvm.py:1575-1576, 2155-2211`), which sets `QREXEC_STARTUP_TIMEOUT = str(self.qrexec_timeout)` (default `60` s) and awaits `p.communicate()` with no subprocess timeout (`qubesvm.py:2150`).
  2. `qrexec-daemon` enters `main()` (`:1751`) -> `init()` (`:289-457`).
  3. In `init()`, the parent forks (`:314`) and enters an **unbounded** `for (;;)` `poll(fds, 1, 1000)` loop (`:327-360`) waiting for the child to write `\0` (connected), `\1` (timeout), or EOF (error exit) to `pipes[1]`.
  4. The child calls `libvchan_client_init_async(xid, VCHAN_BASE_PORT, &wait_fd)` (`:395`) and `qubes_wait_for_vchan_connection_with_timeout(vchan, wait_fd, false, startup_timeout)` (`:396-402`).
  5. The compromised guest/stubdom creates the XenStore vchan server node `/local/domain/<xid>/data/vchan/0/512/{event-channel,ring-ref}`, causing `libvchan_client_init_async_finish(conn, true)` (`qubes-core-vchan-xen/vchan/init.c:236`) to attach with `blocking = true` and return `0`.
  6. `init()` then calls `handle_agent_hello(vchan, remote_domain_name)` (`:410`) **before** releasing the parent via `write(pipes[1], "", 1)` (`:454`).
  7. `handle_agent_hello()` (`:235-284`) performs **blocking `libvchan_recv(ctrl, &hdr, sizeof(hdr))`** (`:241`), **`libvchan_recv(ctrl, &info, sizeof(info))`** (`:251`), and **`libvchan_send()`** (`:273, 278`) with **no timeout**.
- **Attacker-controlled data and vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:235-284, 327-360, 394-413`):**
  The guest controls whether and when it writes `MSG_HELLO` bytes to the port-512 vchan ring, and owns the shared ring page (allowing it to withhold bytes or present a full write ring).
  ```c
  // daemon/qrexec-daemon.c:241-254
    if (libvchan_recv(ctrl, &hdr, sizeof(hdr)) != sizeof(hdr)) {
        LOG(ERROR, "Failed to read agent HELLO hdr");
        return -1;
    }

    if (hdr.type != MSG_HELLO || hdr.len != sizeof(info)) {
        LOG(ERROR, "Invalid HELLO packet received: type %d, len %d", hdr.type, hdr.len);
        return -1;
    }

    if (libvchan_recv(ctrl, &info, sizeof(info)) != sizeof(info)) {
        LOG(ERROR, "Failed to read agent HELLO body");
        return -1;
    }
  ```
  ```c
  // daemon/qrexec-daemon.c:327-335 (parent wait loop — no timeout)
                struct pollfd fds[1] = {{ .fd = pipes[0], .events = POLLIN | POLLHUP, .revents = 0 }};
                for (;;) {
                    int res = poll(fds, 1, 1000);
                    if (res < 0)
                        err(1, "poll()");
                    if (res) { ... }
                    if (!opt_quiet)
                        fprintf(stderr, ".");
                }
  ```
  ```c
  // daemon/qrexec-daemon.c:395-413
    if (have_timeout) {
        vchan = libvchan_client_init_async(xid, VCHAN_BASE_PORT, &wait_fd);
        if (vchan != NULL && qubes_wait_for_vchan_connection_with_timeout(
                    vchan, wait_fd, false, startup_timeout) < 0) {
            if (!opt_direct && write(pipes[1], "\1", 1)) {}
            LOG(ERROR, "qrexec connection timeout");
            exit(3);
        }
    }
    ...
    protocol_version = handle_agent_hello(vchan, remote_domain_name);
    if (protocol_version < 0) {
        exit(1);
    }
  ```
  By publishing the vchan server on port 512 and withholding `MSG_HELLO` (or sending <8 bytes), the compromised guest completely bypasses `QREXEC_STARTUP_TIMEOUT` / `vm.qrexec_timeout`. Both `qrexec-daemon` processes hang indefinitely; `qubesd`'s `QubesVM.start()` never times out or kills the stalled VM (`qubesvm.py:1596`) and holds `vm.startup_lock` indefinitely, wedging `qvm-start`, `admin.vm.Start`, `admin.vm.Remove` (`qubes/api/admin.py:1370`), `qubesd` shutdown (`qubes/app.py:1553`), `qrexec_execute_vm(..., autostart=True)`, and startup of any dependent AppVM whose `netvm` is starting (`qubesvm.py:1468`). When `vm.debug` is enabled (no `-q`), the parent also writes `.` once per second into `qubesd`'s `stderr=subprocess.PIPE` buffer indefinitely.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any compromised persistent qube (AppVM, TemplateVM, StandaloneVM, NetVM, or stubdom) with default `qrexec` feature enabled (`QREXEC_STARTUP_TIMEOUT` active) that is started by the user, autostart, `qubes-vm@.service`, or `qrexec` autostart.
  - No special policy or non-default configuration is required.
  - Note: Whether `qvm-kill` (`xl destroy`) always unblocks `libxenvchan_recv` when `ring->srv_live` was not cleared before hard domain destruction was not verified on live Xen here (if Xen event channel notification is not delivered on hard destroy, `qrexec-daemon` and `startup_lock` remain wedged even after `qvm-kill` until `qrexec-daemon` is manually killed).
- **Decisive verification observation:**
  Modify a test VM's early boot / `qrexec-agent` so it calls `libvchan_server_init(0, 512, 4096, 4096)` and sleeps without sending `MSG_HELLO`, set `qvm-prefs <vm> qrexec_timeout 10`, and run `qvm-start <vm>`. Observe that `qvm-start` does not time out after 10 seconds (continues hanging past 60+ seconds), `qrexec-daemon` child is blocked in `libvchan_recv` (`handle_agent_hello`), parent is blocked in `poll`, and `qvm-remove <vm>` or a second `qvm-start <vm>` blocks on `startup_lock`.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** No mention of `handle_agent_hello` / `QREXEC_STARTUP_TIMEOUT` bypass in `/srv/lanes/qubeswave/history.tsv`, `h01-qrexec-c-result.json`, or `/srv/lanes/qubeswave/ref/tracker/`.
- **Comparison with `r44`:**
  Identical vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` is identical in `r43` and `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_hello`:
    - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_agent_handshake` (`317-364`, score `0.8825`) — **VARIANT**: called by `run_qrexec_to_dom0` (`:555`) and `qrexec-client.c:main` (`:425`) immediately after `qubes_wait_for_vchan_connection_with_timeout()` with unbounded blocking `read_vchan_all`/`write_vchan_all`, letting a guest bypass the 5-second `connection_timeout` in `run_qrexec_to_dom0` or `qrexec-client`.
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_handshake` (`91-136`, score `0.9055`) — **VARIANT**: called at `:236` / `:374` immediately after `qubes_wait_for_vchan_connection_with_timeout()` with unbounded blocking `libvchan_recv`/`libvchan_send`, letting a malicious peer qube stall a target qube's `qrexec-agent` worker process indefinitely (and occupy a vchan port slot in the target's daemon).
    - `qubes-gui-daemon/gui-daemon/xside.c:get_protocol_version` (`4194-4231` in r43, score `0.7176`) — **PARTIAL MITIGATION**: `gui-daemon`'s `wait_for_connection_in_parent()` (`xside.c:4234-4274`) explicitly enforces `tries >= ghandles.startup_timeout` in the parent poll loop so `qubesd` unblocks on timeout (unlike `qrexec-daemon`'s `init`), though the daemon child itself still calls blocking `read_struct` in `get_protocol_version`.
  - `qubesidx.py query "blocking libvchan_recv handshake no timeout"`:
    - Confirmed the same three sibling handshake functions (`qrexec-daemon-common.c:handle_agent_handshake`, `qrexec-agent-data.c:handle_handshake`, `qrexec-daemon.c:handle_agent_hello`) as the top cross-boundary hits; `handle_client_hello` and `handle_daemon_handshake` operate on trusted dom0 Unix sockets only.
- **Confidence:** `high` — the missing timeout in both `handle_agent_hello()` and `init()`'s parent `poll()` loop, the `blocking = true` vchan setup in `libvchan_client_init_async_finish()`, and the unbounded `await self.start_qrexec_daemon()` inside `async with self.startup_lock:` are all verified directly in source.

---

## LEAD Q43-D-0017-03 | qubes-core-qrexec/daemon/qrexec-daemon.c:611 | OOB read past `policy_pending[256]`, signal-killed slot leak, and guest-triggerable `reap_children()` vs `MSG_SERVICE_CONNECT` race

- **Trust boundary:** `compromised guest -> dom0` (`qrexec-daemon`).
- **Exact call chain:**
  1. Guest sends `MSG_TRIGGER_SERVICE` / `3` / `4` requests -> `handle_message_from_agent()` (`:1455-1589`) -> `handle_execute_service()` (`:1281-1320`) -> allocates slots `0..255` via `find_policy_pending_slot()` (`:850-859`), setting `policy_pending_max = 255`.
  2. **Race path (new):** Slot `0` is an allowed VM-to-VM call (`wait_connection_end = false`); slots `1..255` remain pending (e.g., `ask` or stalled calls), keeping `policy_pending_max == 255`. Slot `0`'s child executes `qrexec_execute_vm()` (`qrexec-daemon-common.c:208-213`), which connects to the caller's `qrexec-daemon`, writes `MSG_HELLO` and `MSG_SERVICE_CONNECT`, immediately calls `close(s)`, and exits `0` (`qrexec-daemon.c:1271`).
  3. While the guest temporarily holds its own control vchan write buffer full (`libvchan_buffer_space(vchan) <= sizeof(struct msg_header)`), `main()` (`:1775`) skips adding client FDs to `fds[]`, while still running `if (child_exited) reap_children();` at `:1770` on `SIGCHLD`.
  4. `reap_children()` (`:813-848`) reaps slot `0`'s child (`WEXITSTATUS(status) == 0`) and immediately sets `policy_pending[0].pid = 0` (`:839`) while `policy_pending_max` remains `255` (`policy_pending[255].pid != 0`).
  5. When the guest drains its control vchan, `main()` polls client `s` -> `handle_message_from_client()` (`:757`) -> `handle_cmdline_message_from_client()` (`:709`) -> `handle_cmdline_body_from_client()` (`:600-614`). The loop scans `i = 0..255`, finds no slot with `pid != 0 && response_sent == RESPONSE_PENDING && ident == buf`, exits with `i == 256`, drops the valid `MSG_SERVICE_CONNECT`, and logs `policy_pending[256].params.ident` out of bounds (`:611`).
  6. **Signal-killed slot leak path (`:821-824`):** Independently, if any policy child dies by signal (`!WIFEXITED(status)`), `reap_children()` executes `continue` without freeing `policy_pending[i].pid` or calling `send_service_refused()`, leaking the slot permanently and pinning `policy_pending_max`.
- **Attacker-controlled data and vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:602-615, 821-843`):**
  The guest controls concurrent pending request count (`policy_pending_max`), request idents, and its own control vchan backpressure (`libvchan_buffer_space(vchan)`).
  ```c
  // daemon/qrexec-daemon.c:602-614
        for (i = 0; i <= policy_pending_max; i++) {
            if (policy_pending[i].pid &&
                    policy_pending[i].response_sent == RESPONSE_PENDING &&
                    strncmp(policy_pending[i].params.ident, buf, len) == 0) {
                break;
            }
        }
        if (i > policy_pending_max) {
            LOG(ERROR, "Connection with ident %s not requested or already handled",
                    policy_pending[i].params.ident);
            goto terminate;
        }
        policy_pending[i].response_sent = RESPONSE_ALLOW;
  ```
  ```c
  // daemon/qrexec-daemon.c:821-843
        for (i = 0; i <= policy_pending_max; i++) {
            if (policy_pending[i].pid == pid) {
                if (!WIFEXITED(status))
                    continue;
                status = WEXITSTATUS(status);
                if (status != 0) { ... }
                else {
                    policy_pending[i].response_sent = RESPONSE_ALLOW;
                }
                /* in case of allowed calls, we will do the rest in
                 * MSG_SERVICE_CONNECT from client handler */
                policy_pending[i].pid = 0;
                while (policy_pending_max > 0 &&
                        policy_pending[policy_pending_max].pid == 0)
                    policy_pending_max--;
                break;
            }
        }
  ```
  `policy_pending[256].params.ident` performs a `.bss` out-of-bounds read into dom0's log file (`qrexec.<vm>.log`); no memory is written and no bytes are returned to the guest (`struct _policy_pending` contains no pointers). The `reap_children` (`:839`) vs `MSG_SERVICE_CONNECT` race also causes legitimate non-DispVM VM-to-VM qrexec calls to fail silently under load or backpressure whenever `SIGCHLD` is processed before the client's `MSG_SERVICE_CONNECT` arrives at `handle_cmdline_body_from_client`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reaching the `reap_children` race and OOB read at `i == 256` requires a guest able to initiate 1 allowed VM-to-VM call (non-DispVM) plus 255 concurrent pending calls (e.g., `ask` rules like `qubes.Filecopy`/`OpenURL`, or slow dom0 calls) while applying brief control-vchan backpressure.
  - Even without backpressure, the `reap_children` vs `MSG_SERVICE_CONNECT` race is a real timing window on any non-DispVM VM-to-VM call because `qrexec_execute_vm` closes `s` and exits immediately after writing `MSG_SERVICE_CONNECT`.
  - Reaching `!WIFEXITED(status)` at `:822` requires a signal (e.g., OOM killer or `SIGKILL`) to terminate a policy child in dom0.
- **Decisive verification observation:**
  Build `qrexec-daemon` with `-fsanitize=address,undefined`. Fill slot `0` with an allowed non-DispVM call and slots `1..255` with pending calls, stall control-vchan reads briefly after slot `0`'s child accepts so `reap_children()` runs before `handle_cmdline_body_from_client()` reads `MSG_SERVICE_CONNECT`, then drain vchan. Observe UBSan/ASan reporting `index 256 out of bounds for type 'struct _policy_pending[256]'` at `qrexec-daemon.c:611` and the valid call dropped without sending `MSG_SERVICE_CONNECT` to the agent.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - The OOB read at `:611` and the `!WIFEXITED` slot leak at `:822-823` are **already reported** in `QubesOS/qubes-issues#11331`, `QubesOS/qubes-issues#11399`, open PR `QubesOS/qubes-core-qrexec#256`, `ADV:16`, `ADV:31`, and `h01-qrexec-c` L3/L4 (still **unmerged** in both `r43` and `r44`).
  - The guest-triggerable **`reap_children()` (`:839`) vs `MSG_SERVICE_CONNECT` race** (which makes `#11331` reachable purely from an untrusted guest without any dom0 client bug or agent restart, and drops valid VM-to-VM calls) is **new** (both `#256` and `h01-qrexec-c` L3 previously assumed triggering `:611` required a dom0 client bug or agent restart).
- **Comparison with `r44`:**
  Identical vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` is identical in `r43` and `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:reap_children`:
    - `qubes-core-qrexec/agent/qrexec-agent.c:reap_children` (`808-836`, score `0.8539`) — checked and **clean** (always calls `release_connection(id)` regardless of `WIFEXITED`/`WIFSIGNALED`).
  - `qubesidx.py query "waitpid WIFEXITED continue slot leak"`:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:connect_daemon_socket` (`1146-1152`) — note that the fallback `qrexec-policy-exec` wait loop (`do { waitpid(...); } while (!WIFEXITED(status));`) in chunk `Q43-D-0018` similarly breaks if a child is killed by a signal (calls `waitpid` again -> `ECHILD` -> `daemon__exit(QREXEC_EXIT_PROBLEM)`, failing closed).
    - `qubes-app-linux-split-gpg/src/multiplex.c:sigchld_handler` (`47-55`, score `0.6926`) — only sets flag.
- **Confidence:** `high` — lines `602-614` and `821-843` are directly confirmed in source (and the OOB read + signal-killed leak are already UBSan/live confirmed in `ref/tracker/proofs/QubesOS__qubes-core-qrexec__256/`); the `reap_children()` vs `MSG_SERVICE_CONNECT` ordering is directly proven by `main()` (`:1769-1775`), `reap_children()` (`:839`), and `qrexec_execute_vm()` (`qrexec-daemon-common.c:208-213`).

---

## LEAD Q43-D-0017-04 | qubes-core-qrexec/daemon/qrexec-daemon.c:501 | Cross-qube vchan port table exhaustion on shared 128-slot half-table denies peer qrexec calls to target qubes

- **Trust boundary:** `compromised AppVM / TemplateVM -> shared higher-trust or infrastructure target qube's dom0 qrexec-daemon` (affecting all other peer qubes calling that target, e.g., `sys-net`, `sys-whonix`, `vault`, `sys-gui`).
- **Exact call chain:**
  1. Compromised source qube `A` (`domid_A > domid_B`, typical whenever `B` is an early-boot infrastructure qube like `sys-net` or `sys-whonix` and `A` is any later-started TemplateVM or AppVM) sends 128 concurrent `MSG_TRIGGER_SERVICE3`/`4` requests for any service permitted by policy on target `B` (e.g., `qubes.UpdatesProxy`).
  2. Each forked child of `A` runs `qrexec_execute_vm(target=B, ...)` (`qrexec-daemon-common.c:190`), sending `MSG_EXEC_CMDLINE` with `params->connect_port == 0` to `B`'s `qrexec-daemon`.
  3. `B`'s `qrexec-daemon` calls `handle_cmdline_body_from_client()` (`:634`) -> `allocate_vchan_port(domid_A)` (`:479-516`).
  4. `allocate_vchan_port()` assigns odd slots `i = 1, 3, ..., 255` (128 total slots shared across **all** peer qubes with `connect_domain > remote_domain_id`) without any per-source-domain quota.
  5. `A` connects to the 128 allocated data vchans and holds them open indefinitely (or lets each sit for the 120-second connect timeout in `qrexec-agent-data.c` and continuously re-triggers).
  6. When any other legitimate qube `C` (`domid_C > domid_B`, e.g., another TemplateVM running updates via `sys-net`/`sys-whonix`, or another Whonix AppVM) calls any service on `B`, `allocate_vchan_port(domid_C)` scans `i = 1, 3, ..., 255`, finds zero free slots, returns `0`, and `B`'s daemon refuses the call (`:635-638`).
- **Attacker-controlled data and vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:479-516`):**
  The attacker controls the concurrency and lifetime of its allowed qrexec calls to `B`.
  ```c
  static int allocate_vchan_port(int connect_domain)
  {
      int i, step;
      if (connect_domain == 0) {
          i = 0;
          step = 1;
      } else {
          i = connect_domain > remote_domain_id ? 1 : 0;
          step = 2;
      }

      for (; i < MAX_CLIENTS; i += step) {
          if (used_vchan_ports[i] == VCHAN_PORT_UNUSED) {
              used_vchan_ports[i] = connect_domain;
              return VCHAN_BASE_DATA_PORT+i;
          }
      }
      return 0;
  }
  ```
  All 128 odd slots in `used_vchan_ports[MAX_CLIENTS]` are exhausted by a single compromised peer `A`, blocking all inter-qube qrexec calls from any other peer `C` with `domid_C > domid_B` to `B` for as long as `A` holds the connections. (`dom0` itself uses `step = 1` and can still use the 128 even slots, so dom0-to-`B` management continues to work.)
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Attacker controls a qube `A` with `domid_A > domid_B` and at least one non-interactive `allow` policy rule to `B` (default in Qubes OS 4.3: any TemplateVM -> `sys-net` or `sys-whonix` via `qubes.UpdatesProxy`, any `anon-vm` -> `sys-whonix` if Whonix policies allow, or any qube -> `sys-gui` in GuiVM setups).
  - Holding connections open indefinitely requires the target service to remain alive while stdin stays open (true for `qubes.UpdatesProxy` socket proxy); even for short-lived services, withholding the data-vchan handshake holds each port until `qrexec-agent-data`'s connection timeout expires, and `A` can immediately re-acquire released slots.
- **Decisive verification observation:**
  With `sys-net` at low domid and two higher-domid TemplateVMs `T1` and `T2`, open 128 concurrent `qubes.UpdatesProxy` connections from `T1` and hold stdin open. Attempt a `qubes.UpdatesProxy` (or any qrexec) call from `T2` to `sys-net`; observe `/var/log/qubes/qrexec.sys-net.log` logging `Failed to allocate new vchan port, too many clients?` and `T2`'s call refused while `T1` holds the 128 ports.
- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  Briefly noted in internal third-pass audit (`ref/tracker/verification/adversarial-review/third-pass/h01-qrexec-c-result.json`, `L10(d)`, which mentioned holding ports for the 120s connect timeout and dismissed it as availability-only); **not filed upstream** in `history.tsv` and **unfixed** in `r43` and `r44`.
- **Comparison with `r44`:**
  Identical vulnerable code (`qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` is identical in `r43` and `r44`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:allocate_vchan_port`:
    - `qubes-core-qrexec/agent/qrexec-agent.c:register_vchan_connection` (`527-542`, score `0.7633`) — **VARIANT**: target `qrexec-agent` similarly stores all active connections in a fixed `connection_info[MAX_FDS]` (`256`) array with no per-source-domain limit; if filled (e.g., 256 connections across callers), `register_vchan_connection` logs `No free slot for child` and fails to track the connection (so `MSG_CONNECTION_TERMINATED` is never sent for that connection, permanently leaking its vchan port in the daemon too).
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:release_vchan_port` (`549-558`, score `0.8199`) — clean (releases only matching `expected_remote_id`).
  - `qubesidx.py query "vchan port allocation exhaustion shared table"`:
    - Confirmed `allocate_vchan_port` (`qrexec-daemon.c:479-516`) and `register_vchan_connection` (`qrexec-agent.c:527-542`) are the primary fixed-size shared port/connection tables in `qubes-core-qrexec`; `qubes-core-qubesdb/daemon/db-daemon.c:init_vchan` (`707-752`) uses a single fixed vchan per VM.
- **Confidence:** `medium` — directly verified in source and reachable under default `qubes.UpdatesProxy` policy, rated medium because the DoS persists only while the compromised peer keeps connections/re-triggers active and dom0 retains access to the 128 even slots (unlike `LEAD Q43-D-0017-01`, which permanently kills the target's daemon).
