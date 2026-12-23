# Security Findings: Q43-D-0018

- **Chunk:** `Q43-D-0018` (`tree r43`, `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1696`)
- **Leads:** 3 distinct leads (covering 5 functions in `LEDGER.tsv`: `connect_daemon_socket`, `handle_execute_service_child`, `sanitize_message_from_agent`, `handle_message_from_agent`, `handle_agent_restart`)

---

## LEAD Q43-D-0018-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:1630 | `handle_agent_restart()` clears `policy_pending[]` without killing running children, letting any qube bypass the 256-request cap to exhaust dom0 processes, `qrexec-policy-daemon` FDs, and GUI prompts

### Trust Boundary & Call Chain
- **Boundary:** `guest -> dom0` (any compromised AppVM, DispVM, or TemplateVM -> dom0 `qrexec-daemon`, shared dom0 `qrexec-policy-daemon`, and dom0 `qrexec-policy-agent` / Xorg).
- **Call chain:**
  1. Guest sends up to `MAX_CLIENTS` (`256`) `MSG_TRIGGER_SERVICE3` / `MSG_TRIGGER_SERVICE4` frames over its Xen control vchan (`VCHAN_BASE_PORT = 512`).
  2. `main()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1807`) -> `handle_message_from_agent()` (`:1454`, `:1533` / `:1580`) -> `handle_execute_service()` (`:1281-1318`).
  3. `handle_execute_service()` allocates slots `0..255` in `policy_pending[MAX_CLIENTS]` (`:1291`), calls `fork()` (`:1299`), and launches `handle_execute_service_child()` (`:1309`).
  4. Each child calls `connect_daemon_socket()` (`:1203`) -> `send_request_to_daemon()` (`:1081`) to `/run/qubes/policy.sock`, then blocks in `qubes_read_all_to_malloc()` (`:1088`) waiting for `qrexec-policy-daemon`.
  5. For any default `ask` service (e.g., `qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.ClipboardPaste` in `90-default.policy`), `qrexec-policy-daemon` (`qrexec/tools/qrexec_policy_exec.py:62-104`, `qrexec/server.py:92-110`) opens a local Unix socket to `qrexec-policy-agent` (`policy.Ask`), which spawns a `set_keep_above(True)` GTK3 window (`qrexec/tools/qrexec_policy_agent.py:553-614`) and stays open indefinitely waiting for user input.
  6. Guest closes its port-512 vchan server and immediately creates a new one on port 512.
  7. `main()` detects `!libvchan_is_open(vchan)` (`:1793`) -> calls `handle_agent_restart(remote_domain_id)` (`:1795`, `:1601-1671`).

### Attacker Control, Vulnerable Code & Mechanism
The compromised guest controls:
- the content and volume of `MSG_TRIGGER_SERVICE3`/`4` requests sent on port 512;
- when to close and recreate its port-512 vchan server (`handle_agent_restart()` has no reconnect rate limit).

Vulnerable code in `qubes-core-qrexec/daemon/qrexec-daemon.c:1630-1657`:
```c
    /* Abort pending qrexec requests */
    for (i = 0; i < MAX_CLIENTS; i++) {
        if (policy_pending[i].pid != 0)
            policy_pending[i].pid = 0;
    }
    policy_pending_max = -1;
...
    vchan = libvchan_client_init(remote_domain_id, VCHAN_BASE_PORT);
    if (!vchan) {
        PERROR("cannot connect to qrexec agent");
        return -1;
    }
    protocol_version = handle_agent_hello(vchan, remote_domain_name);
```

Although the comment says `/* Abort pending qrexec requests */`, `handle_agent_restart()` never sends `SIGTERM`/`SIGKILL` to `policy_pending[i].pid`. It only clears the tracking entries in `policy_pending[]` and immediately reconnects to the guest's fresh vchan server. The previously forked `handle_execute_service_child` processes remain alive in dom0, blocked in `qubes_read_all_to_malloc()` with their Unix sockets to `qrexec-policy-daemon` still open. Because `policy_pending[]` is reset to empty, `handle_execute_service()` immediately allows another 256 forks, and the guest can repeat the disconnect/reconnect cycle without bound.

Impact across trust boundaries (affecting dom0 and all other qubes):
1. **System-wide qrexec DoS via `qrexec-policy-daemon` FD exhaustion:** `qrexec-policy-daemon` is a single shared dom0 process (`systemd/qubes-qrexec-policy-daemon.service` sets no `LimitNOFILE`, so soft `RLIMIT_NOFILE` is 1024 on default Fedora dom0). Each pending `ask` request holds 2 FDs in `qrexec-policy-daemon` (the accepted client socket + the local Unix socket to `qrexec-policy-agent`). Just 2–3 restart cycles (~512 pending requests) exhaust `qrexec-policy-daemon`'s FD table (`EMFILE`), breaking policy evaluation for every qube on the system.
2. **Dom0 process/RAM exhaustion (OOM):** When `qrexec-policy-daemon` fails to accept or answer (`connect_result != 0` or `RESPONSE_MALFORMED`), `connect_daemon_socket()` (`:1111-1135`) falls back to forking and execing `qrexec-policy-exec` (a full Python 3 interpreter per request) in dom0. Combined with the unbounded `handle_execute_service_child` forks, a single guest can exhaust dom0 PIDs and memory.
3. **Dom0 GUI / `qrexec-policy-agent` DoS:** `qrexec-policy-agent` (`qrexec/tools/qrexec_policy_agent.py:553-614`) has no queue or concurrency cap; each pending `policy.Ask` holds an FD and displays a `set_keep_above(True)` GTK3 top-level window in dom0 Xorg, rapidly overwhelming Xorg / xfwm4 / `qrexec-policy-agent`.
4. **Secondary state confusion:** Live pre-restart children can also finish after reconnect and send `MSG_SERVICE_CONNECT` matching a reused `request_id` in the reset `policy_pending[]` table (previously noted in `h01 L2`).

### Preconditions & Unverified Assumptions
- **Preconditions under Qubes OS 4.3.2 defaults:** None beyond code execution inside any standard AppVM/DispVM with a GUI domain (`dom0` by default) and stock `90-default.policy` (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.ClipboardPaste` are all `ask` for `@anyvm` by default). On default dom0 GuiVM, `call_socket_service_local()` (`qrexec/server.py:92-110`) uses plain local Unix sockets (no `xen_gntalloc` grant pages consumed per `ask`).
- **Unverified assumptions:** Exact dom0 soft `RLIMIT_NOFILE` on a live Qubes 4.3.2 install (standard systemd default is `1024:524288`; even if raised, `handle_agent_restart()` has no upper bound so dom0 PIDs, X11 clients, and RAM remain unbounded).

### Decisive Verification Observation
Run a test qube against stock dom0 `qrexec-daemon`, `qrexec-policy-daemon`, and `qrexec-policy-agent`: send 256 `MSG_TRIGGER_SERVICE3` requests for an `ask` service, close and reopen the port-512 vchan server 3 times (sending 256 more requests each cycle), and observe in dom0:
1. The number of live `qrexec-daemon` child processes (`pgrep -P <daemon_pid> | wc -l`) exceeds `MAX_CLIENTS` (`256`, reaching `> 500`–`768`).
2. Open FDs in `qrexec-policy-daemon` (`/proc/<policy_daemon_pid>/fd | wc -l`) grow past 500+ until `EMFILE` / connection errors appear and an unrelated second qube's legitimate qrexec call fails or falls back to spawning `qrexec-policy-exec` processes.
After a fix that sends `SIGTERM`/`SIGKILL` to `policy_pending[i].pid` (and reaps/tracks them) in `handle_agent_restart()`, the child count must remain `<= 256`, pending `qrexec-policy-daemon` sockets from pre-restart requests must close immediately on restart, and an unrelated qube's qrexec calls must continue succeeding.

### Duplicate Check
- **Partially known root cause, NEW security impact:** `ref/tracker/advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md:199` and `ref/tracker/verification/adversarial-review/third-pass/h01-qrexec-c-result.json:109` (`h01 L2`) noted that `handle_agent_restart()` clears `policy_pending` without killing children, but analyzed **only** the stale `SOCKET<fd>` ident-matching race and dismissed it as rare/low-impact; no upstream fix was submitted or merged. Neither `history.tsv` nor `ref/tracker/` identified the `MAX_CLIENTS=256` fork-cap bypass, shared `qrexec-policy-daemon` FD exhaustion (`EMFILE`), `qrexec-policy-exec` Python fork-bomb fallback, or unbounded dom0 `policy.Ask` dialog flood.

### Comparison Against `r44`
- **Same vulnerable code in `r44`:** Yes — identical lines in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:1620-1625` and `1641`.

### Cross-Repo Variant Check
- `qubesidx.py similar r43:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_restart`: checked top hits including `qubes-core-qrexec/agent/qrexec-agent.c:main` (1012-1145), `qubes-core-qrexec/daemon/qrexec-daemon.c:init` (289-457), `qubes-gui-daemon/gui-daemon/xside.c:main` (4927-5157). None fork untracked per-request dom0 children cleared across reconnect.
- `qubesidx.py query "clear pending child pid array on disconnect restart without killing child process"`: checked `qubes-core-qrexec/daemon/qrexec-daemon.c:reap_children` (813-848; known signal-killed slot leak in `QubesOS/qubes-core-qrexec#256`), `qubes-core-qrexec/agent/qrexec-agent.c:reap_children` / `release_connection` (runs inside guest VM, not dom0), `qubes-core-qubesdb/daemon/db-daemon.c:disconnect_client` (133-158; single-process loop, frees client cleanly with no child forks).

### Confidence
- **High:** Every step of the mechanism is directly verified in the `r43` and `r44` C and Python source (`qrexec-daemon.c:1291-1317, 1630-1657`, `qrexec/server.py:92-110`, `qrexec_policy_agent.py:553-614`, `qubes-qrexec-policy-daemon.service`).

---

## LEAD Q43-D-0018-02 | qubes-core-qrexec/daemon/qrexec-daemon.c:1364 | Compromised qube can enlarge its own control vchan ring (>4 KiB) to send oversized `MSG_TRIGGER_SERVICE3/4` requests that permanently crash a victim qube's `qrexec-daemon` in dom0

### Trust Boundary & Call Chain
- **Boundary:** `cross-qube RPC / peer qube -> dom0 (victim qube's qrexec-daemon) & victim qube's qrexec-agent` (compromised TemplateVM or peer AppVM permanently breaking qrexec for `sys-net`, `sys-whonix`, `vault`, or any peer qube until the victim qube is rebooted).
- **Call chain:**
  1. Compromised caller qube closes its stock 4096-byte port-512 control vchan server (`agent/qrexec-agent.c:411`) and creates a new port-512 vchan server with a larger ring (e.g., 65536 bytes, `write_min = 65536`).
  2. Caller's dom0 `qrexec-daemon` reconnects via `handle_agent_restart()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1648`) -> `libvchan_client_init(remote_domain_id, VCHAN_BASE_PORT)` (no ring-size check; Xen `libxenvchan_client_init` maps the server's 64 KiB ring).
  3. Caller sends `MSG_TRIGGER_SERVICE3` (or `MSG_TRIGGER_SERVICE4`) with a service argument of e.g. 4500 bytes (total `hdr.len` ~ 4600 bytes) for any service allowed with `*` argument to a victim qube (e.g., default `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net` or `target=sys-whonix` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:74,78`).
  4. `sanitize_message_from_agent()` (`qrexec-daemon.c:1352-1383`) accepts `hdr.len - sizeof(struct trigger_service_params3/4) <= MAX_SERVICE_NAME_LEN (65000)`.
  5. `handle_message_from_agent()` (`qrexec-daemon.c:1506` / `:1552`) calls `libvchan_recv(vchan, untrusted_params3/4, hdr.len)`, which **succeeds** on the caller's 64 KiB ring (since `hdr.len <= 65536`), and dispatches `handle_execute_service()` (`:1533` / `:1580`).
  6. `handle_execute_service_child()` (`qrexec-daemon.c:1265-1276`) formats `cmd = "%s:QUBESRPC %s%s %s"` (`service_length` ~ 4550 bytes `<= MAX_QREXEC_CMD_LEN (65535)`) and calls `qrexec_execute_vm()` (`daemon/qrexec-daemon-common.c:109-198`).
  7. `qrexec_execute_vm()` sends `MSG_EXEC_CMDLINE` over `/var/run/qubes/qrexec.<victim>` to the **victim qube's** dom0 `qrexec-daemon`.
  8. The victim qube's `qrexec-daemon` in `handle_cmdline_body_from_client()` (`qrexec-daemon.c:668-683`) writes the 8-byte `msg_header` (`hdr->len > 4096`), then calls single-shot `libvchan_send(vchan, ...)` with length `> 4096` on the victim qube's stock 4096-byte control vchan ring (`qubes-core-vchan-xen/vchan/io.c:82-88`, `r44` `io.c:257-274`).
  9. `libxenvchan_send()` returns `-1` because `size > (1U << xenvchan->write.order)` (`4096`). The victim qube's `qrexec-daemon` calls `handle_vchan_error("send buf")` (`qrexec-daemon.c:182-186`) -> `exit(1)`, running `atexit(unlink_qrexec_socket)` and permanently removing `/var/run/qubes/qrexec.<victim>`. Meanwhile the victim's `qrexec-agent` (`agent/qrexec-agent.c:606`) reads the 8-byte header and fails `libvchan_recv(ctrl_vchan, params, hdr->len)` -> `handle_vchan_error("read exec params")` -> exits too.

### Attacker Control, Vulnerable Code & Mechanism
The compromised caller controls:
- the ring size (`read_order`/`write_order`) of its own port-512 control vchan server (the guest is the vchan server);
- the length of `service_name` (service + argument) up to `MAX_SERVICE_NAME_LEN = 65000` bytes.

Vulnerable code in `qubes-core-qrexec/daemon/qrexec-daemon.c`:
```c
// sanitize_message_from_agent (lines 1362-1366, and identically 1378-1382 for V4)
            if (untrusted_header->len - sizeof(struct trigger_service_params3)
                    > MAX_SERVICE_NAME_LEN) {
                LOG(ERROR, "agent sent too large MSG_TRIGGER_SERVICE3 packet");
                exit(1);
            }

// handle_message_from_agent (lines 1506-1510, and identically 1552-1556 for V4)
            if (libvchan_recv(vchan, untrusted_params3, hdr.len)
                    != (int)hdr.len) {
                free(untrusted_params3);
                handle_vchan_error("recv params3(service_name)");
            }

// handle_execute_service_child (lines 1265-1275)
        int service_length = asprintf(&cmd, "%s:QUBESRPC %s%s %s",
                                      user,
                                      target_service_name,
                                      trailer,
                                      source_domain);
        if (service_length < 0)
            daemon__exit(QREXEC_EXIT_PROBLEM);
        daemon__exit(qrexec_execute_vm(selected_target, autostart,
                                       remote_domain_id,
                                       cmd,
                                       (size_t)service_length + 1,
                                       request_id->ident, false, false,
                                       use_uuid)
                ? 0 : QREXEC_EXIT_PROBLEM);
```

Because `qrexec-daemon` allows up to 65000-byte service arguments from a caller without checking either the caller's control ring size (`handle_agent_restart:1648`) or the target's 4096-byte control ring limit (`handle_execute_service_child:1265-1275`), an attacker with an enlarged control ring bypasses the self-crash that happens to honest callers and delivers a poison-pill `MSG_EXEC_CMDLINE` (> 4096 bytes) straight to the victim qube's `qrexec-daemon` in dom0, terminating it permanently until the victim qube is restarted.

### Preconditions & Unverified Assumptions
- **Preconditions under Qubes OS 4.3.2 defaults:**
  - **Zero user interaction on default installs:** Any compromised TemplateVM (or `@tag:whonix-updatevm` qube) is allowed by default (`qubes-core-admin/qubes-rpc-policy/90-default.policy:74,78`) to call `qubes.UpdatesProxy` with `*` argument targeting `sys-net` or `sys-whonix`, letting it permanently kill `sys-net`'s or `sys-whonix`'s dom0 `qrexec-daemon` (breaking updates, firewall reloads, and `qvm-run` for `sys-net`/`sys-whonix` until reboot).
  - **With user `ask` approval or opt-in `allow *` rules** (e.g. `qubes.Gpg`/`qubes.Gpg2` to `vault`, `qubes.OpenURL`/`qubes.Filecopy`/`qubes.OpenInVM` once approved, `qubes.RestoreById`): any compromised peer AppVM can permanently kill the target qube's `qrexec-daemon` (e.g. `vault`) until reboot.
- **Unverified assumptions:** Confirmed in `qubes-core-vchan-xen/vchan/init.c` and `r44/qubes-core-vchan-xen/vchan/io.c:265,309` that `libxenvchan` uses `1U << order` and already supports 64 KiB server rings on data vchans (`MAX_DATA_CHUNK_V3 = 65536`); exact Xen `libxenvchan_client_init` maximum accepted order on live Qubes 4.3.2 dom0 (at least `order = 16`, 64 KiB) should be verified in a live test.

### Decisive Verification Observation
In a live Qubes 4.3.2 test with a compromised TemplateVM (caller) and untouched stock `sys-net` (victim):
1. Caller stops its stock `qrexec-agent` and starts a port-512 Xen vchan server with 65536-byte rings; observe caller's dom0 `qrexec-daemon` log `qrexec-agent has reconnected`.
2. Caller sends `MSG_TRIGGER_SERVICE3` targeting `@default` with `qubes.UpdatesProxy+` followed by 4500 `'a'` bytes.
3. Observe that the caller's own `qrexec-daemon` stays alive, while `sys-net`'s dom0 `qrexec-daemon` logs `Error while vchan send buf, exiting` and exits, `/var/run/qubes/qrexec.sys-net` disappears, and `qvm-run sys-net true` from dom0 fails until `sys-net` is rebooted.

### Duplicate Check
- **Refutes prior assumption / NEW cross-qube security vector:** Tracker `QubesOS/qubes-core-qrexec#261` (`ref/tracker/proofs/QubesOS__qubes-core-qrexec__261-v3/README.md`, closed without merging) reported only that a >4 KiB argument crashes the *calling* qube's own `qrexec-daemon` (`[bug:low]`), and explicitly wrote: *"With the official packages, the caller's own daemon exits before anything is forwarded... So one qube can't make another lose qrexec this way. That is read from the message layouts, not tested."* That analysis overlooked that a compromised caller is the vchan server on port 512 and can enlarge its own control ring to 64 KiB via `handle_agent_restart()`, turning the unfixed bug into a real cross-qube persistent DoS against `sys-net`/`sys-whonix`/victim qubes on unmodified stock Qubes OS 4.3.2.

### Comparison Against `r44`
- **Same vulnerable code in `r44`:** Yes — identical limits and calls in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:1262-1275, 1362-1382, 1501-1505, 1546-1549, 1641`, and `r44/qubes-core-vchan-xen/vchan/io.c:265, 309` still enforce `size <= (1U << order)` in `libvchan_send`/`libvchan_recv`.

### Cross-Repo Variant Check
- `qubesidx.py similar r43:qubes-core-qrexec/daemon/qrexec-daemon.c:sanitize_message_from_agent` and `handle_message_from_agent`: checked `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_cmdline_body_from_client` (`668-683`, direct crash sink in victim daemon) and `qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_init` (`596-615`, direct crash sink in victim agent using single-shot `libvchan_recv` on a 4096-byte ring).
- `qubesidx.py query "libvchan_recv libvchan_send message larger than 4096 vchan ring buffer size"`: checked `qubes-gui-daemon/gui-common/txrx-vchan.c:read_data`/`write_data_exact` (loops with `libvchan_read`/`libvchan_write`, not single-shot `libvchan_send`/`libvchan_recv`), `qubes-core-qrexec/libqrexec/txrx-vchan.c:read_vchan_all`/`write_vchan_all` (loops with `libvchan_read`/`libvchan_write`, unused by `qrexec-daemon.c` control channel), `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:vchan_wr` (chunked `libxenvchan_write`).

### Confidence
- **High:** Both the caller-side acceptance (`sanitize_message_from_agent:1364`, `handle_message_from_agent:1506`, `handle_execute_service_child:1265-1275`) and victim-side crash (`handle_cmdline_body_from_client:677,681`, `qrexec-agent.c:411,606`, `vchan/io.c:265`) plus default `90-default.policy:74,78` rules are directly confirmed in source, and `#261-v3` already proved live that sending a 4500-byte command to a stock victim qube's `qrexec-daemon` kills the victim's `qrexec-daemon` with `Error while vchan send buf, exiting`.

---

## LEAD Q43-D-0018-03 | qubes-core-qrexec/daemon/qrexec-daemon.c:1088 | `connect_daemon_socket()` drops `requested_source_domain` on `qrexec-policy-exec` fallback and `handle_execute_service_child()` fails open to `remote_domain_name`, actively triggerable via the 4096-byte response cap

### Trust Boundary & Call Chain
- **Boundary:** `RemoteVM (via relayvm) -> dom0 / target qube` (compromised `RemoteVM` escalating its evaluated policy source and `QREXEC_REMOTE_DOMAIN` identity to its `relayvm`).
- **Call chain:**
  1. A `RemoteVM` (`remote-src`) sends a qrexec request via its relay qube (`sys-relay`), which sends `MSG_TRIGGER_SERVICE4` with `source_domain = "remote-src"` to `sys-relay`'s dom0 `qrexec-daemon`.
  2. `handle_message_from_agent()` (`qrexec-daemon.c:1580`) -> `handle_execute_service()` (`:1309`) -> `handle_execute_service_child()` (`:1182-1228`) -> `connect_daemon_socket()` (`:1052-1164`).
  3. `connect_daemon_socket()` sends `source=sys-relay\nrequested_source=remote-src\n...` to `qrexec-policy-daemon` (`:1081`) and reads the reply with `qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes)` (`:1088`).
  4. If `connect_result != 0` (policy daemon down/restarting) **OR** `parse_policy_response()` returns `RESPONSE_MALFORMED` (`:1091`), `connect_daemon_socket()` falls back to `execl(policy_program, "qrexec-policy-exec", "--", remote_domain_name, target_domain, requested_service_name, NULL)` (`:1130-1135`) — **silently dropping `requested_source_domain`**.
  5. `qrexec-policy-exec` evaluates policy as `source = sys-relay` and omits `policy_source=`.
  6. `handle_execute_service_child()` (`:1223-1228`) sees `policy_source == NULL` and unconditionally sets `source_domain = remote_domain_name` (`sys-relay`) instead of rejecting the call when `requested_source_domain` was non-empty.

### Attacker Control, Vulnerable Code & Mechanism
The compromised `RemoteVM` controls `target_domain` and `requested_service_name` (including argument length up to `MAX_SERVICE_NAME_LEN = 65000`), and its relay forwards `requested_source_domain = remote-src`.

Vulnerable code in `qubes-core-qrexec/daemon/qrexec-daemon.c`:
```c
// connect_daemon_socket (lines 1088-1097)
        char *result = qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes);
        int policy_result = parse_policy_response(result, result_bytes, true, user, target_uuid, target,
            requested_target, service_name, autostart, policy_source);
        if (policy_result != RESPONSE_MALFORMED) {
            return policy_result;
        }
        free(result);
...
// connect_daemon_socket fallback (lines 1129-1135)
                execl(policy_program,
                        "qrexec-policy-exec",
                        "--",
                        remote_domain_name,
                        target_domain,
                        requested_service_name,
                        NULL);

// handle_execute_service_child (lines 1223-1228)
    /* If source domain is not provided by policies, use remote domain name*/
    const char *source_domain = NULL;
    if (policy_source) {
        source_domain = policy_source;
    } else {
        source_domain = remote_domain_name;
    }
```

Two distinct triggers break the `RemoteVM -> relayvm` boundary:
1. **Active trigger even while `qrexec-policy-daemon` is healthy and running:** When `remote-src` calls a service targeting a `RemoteVM` (`remote-dst`), `qrexec/policy/parser.py:844-856` echoes `service=<transport_rpc>+<remote-dst>+<service><arg>` AND appends `\npolicy_source=<remote-src>` (`15 + len(remote-src)` extra bytes). `qubes_read_all_to_malloc(..., 4096, ...)` (`libqrexec/ioall.c:150-160`) fails and returns `NULL` (`result_bytes = 0`) whenever the response is `>= 4096` bytes (`4095` max readable bytes). By picking an argument length (~3880–3920 bytes, which fits cleanly inside the stock 4096-byte Xen control vchan ring: `160 + 3881 = 4041 < 4096`) such that the daemon response (with `\npolicy_source=<remote-src>`) is `>= 4096` bytes while the `qrexec-policy-exec` response (without `policy_source=`, plus 1 trailing `\n` from `qrexec_policy_exec.py:346`) is `<= 4095` bytes (a `14 + len(remote-src)`-byte window), `remote-src` actively forces `parse_policy_response()` to return `RESPONSE_MALFORMED` -> fallback to `qrexec-policy-exec` without `requested_source_domain` -> policy re-evaluated as `sys-relay` -> `RESPONSE_ALLOW` with `policy_source == NULL` -> target receives `QREXEC_REMOTE_DOMAIN = sys-relay` (and `sys-relay`'s policy `user=`/`autostart=` privileges) instead of `remote-src`.
2. **Daemon-unavailable trigger:** Whenever `/run/qubes/policy.sock` is unreachable/restarting (`connect_result != 0`), any `RemoteVM` call (including calls that policy explicitly denies for `remote-src` while allowing `sys-relay`) falls back to `qrexec-policy-exec` and is evaluated and executed as `sys-relay`.
3. **Fail-open defense gap in `handle_execute_service_child:1223-1228`:** Even when `requested_source_domain` is non-empty, `handle_execute_service_child()` silently falls back to `remote_domain_name` whenever `policy_source == NULL` — which also fails open when `qrexec/policy/parser.py:792-804` omits `policy_source=` for `dom0` targets.
4. **Related minor defects in same functions:** `parse_policy_response` (`:893`) omits `*policy_source = NULL` from its out-parameter reset list, and `connect_daemon_socket` (`:1161`) passes `daemon = true` instead of `false` on the `qrexec-policy-exec` fallback.

### Preconditions & Unverified Assumptions
- **Preconditions:** Opt-in `RemoteVM` configuration (`type == "RemoteVM"` with a `relayvm`). Not reachable on an unmodified default Qubes OS 4.3.2 installation (no `RemoteVM` exists by default). For Trigger 1 (healthy policy daemon), `remote-src` must be allowed to invoke a service with a ~3.9 KB argument on a `RemoteVM` target and `sys-relay` must also be allowed for that target; for Trigger 2, `qrexec-policy-daemon` must be stopped, restarting, or unreachable (note Trigger 2 can also be combined with **LEAD Q43-D-0018-01** exhausting `qrexec-policy-daemon`).
- **Unverified assumptions:** None on the byte math; exact argument length depends on `len(transport_rpc) + len(relay_b) + len(remote_dst) + len(remote_src)`.

### Decisive Verification Observation
In a RemoteVM setup (`remote-src` relayed by `sys-relay`, `remote-dst` relayed by `relay-b`) with `qrexec-policy-daemon` running normally:
1. Send a `MSG_TRIGGER_SERVICE4` call from `remote-src` (via `sys-relay`) to `remote-dst` with a service argument sized so the daemon response including `\npolicy_source=remote-src` is `4096..4110` bytes while the same response without `policy_source=` plus `\n` is `<= 4095` bytes.
2. Observe in `qrexec-daemon` logs `Too many bytes read (limit 4095)` and `qrexec-policy-daemon didn't return any data`, followed by fallback execution of `qrexec-policy-exec`, and observe that the delivered command passes `sys-relay` (instead of `remote-src`) as `source_domain` (`QREXEC_REMOTE_DOMAIN`).
After fixing `connect_daemon_socket()` to refuse fallback when `requested_source_domain && requested_source_domain[0] != '\0'` and fixing `handle_execute_service_child()` to refuse `requested_source_domain && requested_source_domain[0] && !policy_source`, the call must fail closed (`QREXEC_EXIT_REQUEST_REFUSED`) rather than running as `sys-relay`.

### Duplicate Check
- **Partially reported in tracker, NOT fixed upstream; active healthy-daemon trigger & `handle_execute_service_child` fail-open are NEW:**
  - `ref/tracker/advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md:38-41` (`S6-03`) reported Trigger 2 (`policy.sock` down -> `qrexec-policy-exec` fallback dropping `requested_source_domain`), noted as **not sent upstream** (and still unfixed in `r43` and `r44`).
  - `ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md:48-50` reported `parser.py:792-804` omitting `policy_source=` for `dom0` targets (not yet merged in `r43`/`r44`).
  - Neither `history.tsv` nor `ref/tracker/` identified **Trigger 1** (active trigger against a completely healthy `qrexec-policy-daemon` via the 4096-byte `qubes_read_all_to_malloc` cap vs `policy_source=` length delta) or the `handle_execute_service_child:1223-1228` fail-open fallback to `remote_domain_name`.

### Comparison Against `r44`
- **Same vulnerable code in `r44`:** Yes — identical lines in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/daemon/qrexec-daemon.c:893, 1088-1097, 1129-1135, 1147, 1161, 1219-1225`.

### Cross-Repo Variant Check
- `qubesidx.py similar r43:qubes-core-qrexec/daemon/qrexec-daemon.c:connect_daemon_socket` and `handle_execute_service_child`: checked `qubes-gui-daemon/gui-daemon/xside.c:evaluate_clipboard_policy_socket` (`1455-1501`), which uses a fixed 63-byte buffer for `policy.EvalSimple`/`policy.EvalGUI` without `requested_source` and returns `false` (fail-closed) on any non-allow or malformed response.
- `qubesidx.py query "fallback to qrexec-policy-exec drops requested source domain policy_source"`: checked `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:get_result` (`244-325`, CLI lacks `--requested-source` option altogether), `qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute` (`795-889`, omits `policy_source=` in the `is_dom0(target)` branch at lines `792-804`, reinforcing the fail-open in `handle_execute_service_child:1223-1228`), and `qubes-gui-daemon/gui-daemon/xside.c:evaluate_clipboard_policy_dom0`/`domU` (fail closed).

### Confidence
- **High:** Both the daemon-down fallback (`connect_daemon_socket:1130-1135`), the exact byte-boundary healthy-daemon trigger (`connect_daemon_socket:1088` + `ioall.c:150-160` + `parser.py:849-856` + `qrexec_policy_exec.py:345-346`), and the fail-open fallback (`handle_execute_service_child:1223-1228`) are directly verified in source.
