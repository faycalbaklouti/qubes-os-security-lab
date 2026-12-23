# Chunk Q44-G-0031 Findings

Chunk: `Q44-G-0031` (`r44`, class `G`, `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1689`)

## LEAD Q44-G-0031-01 | qubes-core-qrexec/daemon/qrexec-daemon.c:1621 | handle_agent_restart clears policy_pending without killing child processes, allowing unbounded dom0 process and shared qrexec-policy-daemon FD exhaustion

- **Trust boundary**: `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, NetVM, or USBVM exhausting dom0 processes, shared `qrexec-policy-daemon` file descriptors, and `policy.Ask` GUI prompts, causing persistent system-wide qrexec DoS affecting all qubes).
- **Call chain**:
  1. `main()` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1786-1788`) detects `!libvchan_is_open(vchan)` when the guest closes its control vchan server on `VCHAN_BASE_PORT` (512) and calls `handle_agent_restart(remote_domain_id)`.
  2. Prior to disconnect, `main()` (`qrexec-daemon.c:1800`) -> `handle_message_from_agent()` (`qrexec-daemon.c:1448-1589`) -> `handle_execute_service()` (`qrexec-daemon.c:1279-1314`) forks up to `MAX_CLIENTS` (256) `handle_execute_service_child()` processes (`qrexec-daemon.c:1182-1277`) stored in `policy_pending[0..255]`.
  3. Each child either:
     - blocks in `connect_daemon_socket()` (`qrexec-daemon.c:1080-1088`) -> `qrexec_policy_daemon.py:handle_client_connection()` (`qrexec_policy_daemon.py:84-139`) -> `AgentAskResolution.execute()` (`qrexec_policy_exec.py:61-107`) -> `call_socket_service_local()` (`qrexec/server.py:99-114`) -> `qrexec_policy_agent.py:handle_ask()` (`qrexec_policy_agent.py:592`), holding 1 dom0 child process, 2 open AF_UNIX sockets in the single shared `qrexec-policy-daemon`, and 1 socket + GTK window in `qrexec-policy-agent` (no concurrency limit in `SocketService._client_connected`, `qrexec/server.py:54-77`), OR
     - executes an allowed dom0 service in `run_qrexec_to_dom0()` (`qrexec-daemon-common.c:499-564`) or an allowed `@dispvm` call in `qrexec_execute_vm()` (`qrexec-daemon-common.c:109-228` with `wait_connection_end = true`).
  4. `handle_agent_restart()` (`qrexec-daemon.c:1621-1625`) zeroes `policy_pending[i].pid = 0` without terminating those children, then reconnects via `libvchan_client_init(remote_domain_id, VCHAN_BASE_PORT)` (`qrexec-daemon.c:1641`) and re-enters the main loop with all 256 slots free again.
- **Attacker control and vulnerable code**:
  Because `qrexec-agent` inside the untrusted guest is the vchan server (`qubes-core-qrexec/agent/qrexec-agent.c:411`) and dom0's `qrexec-daemon` is the vchan client (`qrexec-daemon.c:1641`), a compromised guest unilaterally controls when control vchan disconnects and reconnects. After filling all `MAX_CLIENTS` (256) slots with blocking requests, closing and reopening port 512 triggers `handle_agent_restart()`:
  ```c
      /* Abort pending qrexec requests */
      for (i = 0; i < MAX_CLIENTS; i++) {
          if (policy_pending[i].pid != 0)
              policy_pending[i].pid = 0;
      }
      policy_pending_max = -1;
  ```
  Despite the comment `/* Abort pending qrexec requests */`, no `kill(policy_pending[i].pid, SIGTERM/SIGKILL)` is sent. All 256 forked children continue running untracked while the guest immediately queues another 256 requests in an unbounded loop.
  - **Shared `qrexec-policy-daemon` and `qrexec-policy-exec` amplification**: Every pending `ask` request (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, `qubes.GetImageRGBA`, `qubes.ClipboardPaste` in default `90-default.policy`) keeps 2 FDs open inside the single system-wide `qrexec-policy-daemon` process (`systemd/qubes-qrexec-policy-daemon.service`, no `LimitNOFILE` increase or per-qube cap). Repeated restart cycles exhaust `qrexec-policy-daemon`'s `RLIMIT_NOFILE` (`EMFILE`), breaking policy evaluation for all other qubes on the host, and then cause `connect_daemon_socket()` (`qrexec-daemon.c:1080-1140`) to fall back to forking and execing unbounded standalone Python `/usr/bin/qrexec-policy-exec` processes in dom0.
  - **Headless qube amplifier (no GuiVM / no `ask` rules)**: For headless qubes (e.g., `sys-net`, `sys-firewall`, `sys-usb`) that still have default dom0 `allow` rules (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.SyncAppMenus`, `qubes.NotifyUpdates`, `qubes.GetDate`, `qubes.Notifications` in `90-default.policy`), chaining `MSG_CONNECTION_TERMINATED` (`handle_connection_terminated`, `qrexec-daemon.c:1317-1336` -> `release_vchan_port(port, 0)`, which marks `used_vchan_ports[]` unused even while `run_qrexec_to_dom0()` keeps the already-spawned dom0 RPC handler and data vchan alive) with `handle_agent_restart()` bypasses both the 256-slot `policy_pending` cap and the 256-port `used_vchan_ports` cap, accumulating unbounded simultaneous dom0 Python RPC service processes.
  - **Secondary stale-child ident collision**: Surviving untracked children can send `MSG_SERVICE_CONNECT` after reconnect and match a newly allocated `policy_pending` slot if the guest reuses a `request_id`.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS configuration is affected with zero non-default settings: every standard AppVM matches default `ask` rules (`qubes.Filecopy * @anyvm @anyvm ask`, `qubes.OpenURL`, `qubes.OpenInVM`), default `@dispvm` `allow` rules (`qubes.VMShell * @anyvm @dispvm allow`), and default dom0 `allow` rules (`qubes.FeaturesRequest * @anyvm dom0 allow`, `qubes.SyncAppMenus`, `qubes.NotifyUpdates`).
  - Unverified runtime detail: exact `RLIMIT_NOFILE` configured by systemd for `qubes-qrexec-policy-daemon.service` on a live dom0 (typically 1024 soft / 524288 hard; Python `asyncio` uses `epoll` and inherits the soft limit unless raised, and regardless of FD limit, unbounded dom0 `qrexec-daemon` child processes, GTK windows, and Python `qrexec-policy-exec` / dom0 RPC processes exhaust dom0 memory and PIDs).
- **Decisive observation for verification**:
  In an isolated test environment with `qrexec-daemon` and `qrexec-policy-daemon`, have a test guest initiate 256 concurrent `ask`-policy calls (so all `policy_pending` slots fill and the 257th returns `MSG_SERVICE_REFUSED`), then close and reopen the guest control vchan server on port 512 and submit a second batch of 256 calls. Verify before any fix that (1) the original 256 `qrexec-daemon` children remain alive after `handle_agent_restart()` rather than being terminated, (2) total live dom0 child processes and open sockets inside `qrexec-policy-daemon` grow past 256 (to 512+ and unboundedly across cycles), and (3) after a fix sending `SIGTERM`/`SIGKILL` to `policy_pending[i].pid` before clearing slots, the count of live policy children for that qube never exceeds `MAX_CLIENTS` (256) and orphaned children are terminated on reconnect.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Partially noted in `ADV:25` (`advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md:186,199`), which documented only the benign `SOCKET<fd>` ident-reuse collision on rare agent restarts and rated it low-impact/no cross-boundary security effect.
  - The cross-boundary dom0 resource-exhaustion / `MAX_CLIENTS`-bypass / system-wide shared `qrexec-policy-daemon` FD-exhaustion / `qrexec-policy-exec` fallback storm impact, as well as the headless `handle_connection_terminated` + `handle_agent_restart` dom0-RPC amplification chain, are **new / unreported**, and the code remains unfixed upstream in both `r44` and `r43`.
- **Other tree (`r43`) status**: Same vulnerable code at `trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:1627-1632`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_restart` (checked `agent/qrexec-agent.c:init:407`, `agent/qrexec-agent.c:main:1014`, `daemon/qrexec-daemon.c:init:289`, `daemon/qrexec-daemon-common.c:handle_agent_handshake:317`): `qrexec-agent` runs inside the guest (trusted side is dom0) and exits/restarts rather than resetting an untrusted child-PID table.
  - `qubesidx.py query "clear pending child pid array without killing child process on reconnect restart"` (checked `daemon/qrexec-daemon.c:reap_children:813`, `agent/qrexec-agent.c:reap_children:808`, `qubes-gui-daemon/pulse/pacat-simple-vchan.c:cleanup_pidfile:1144`): no sibling dom0 daemon maintains an analogous `policy_pending` child-PID table cleared across untrusted guest reconnects.
- **Confidence**: `high` — directly visible in `qrexec-daemon.c:1621-1625`, `qrexec-daemon.c:1641`, `qrexec/server.py:54-114`, `qrexec_policy_agent.py:592`, and `90-default.policy`; zero non-default preconditions required.

---

## LEAD Q44-G-0031-02 | qubes-core-qrexec/daemon/qrexec-daemon.c:1261 | Compromised caller widening its control vchan ring can forward >4 KiB service_name through handle_execute_service_child to permanently kill a peer qube's qrexec-daemon in dom0

- **Trust boundary**: `cross-qube RPC` / `guest -> dom0` (compromised calling qube permanently killing a victim peer qube's `qrexec-daemon` in dom0, breaking all qrexec from dom0 and every other qube to the victim until the victim qube is rebooted).
- **Call chain**:
  1. Compromised caller qube creates its control vchan server on `VCHAN_BASE_PORT` (512) with a ring larger than 4096 bytes (e.g., 8192 or 65536 bytes; stock `qrexec-agent` chooses `4096, 4096` at `qrexec-agent.c:411`, while Xen `libxenvchan` supports `VCHAN_BUFFER_SIZE = 65536` used by `qrexec-agent-data.c:50,367` and `qrexec-client.c:45,399`).
  2. Caller sends `MSG_TRIGGER_SERVICE3` or `MSG_TRIGGER_SERVICE4` with a >4096-byte `service_name` (e.g., `<service>+<4500-byte-arg>`, well within `MAX_SERVICE_NAME_LEN = 65000`).
  3. Caller's `qrexec-daemon` in dom0: `handle_message_from_agent()` (`qrexec-daemon.c:1458`) -> `sanitize_message_from_agent()` (`qrexec-daemon.c:1358-1378`, accepts up to `MAX_SERVICE_NAME_LEN = 65000`) -> `libvchan_recv(vchan, untrusted_params3/4, hdr.len)` (`qrexec-daemon.c:1501,1546`, succeeds because caller's vchan ring order satisfies `hdr.len <= (1U << xenvchan->read.order)` in `qubes-core-vchan-xen/vchan/io.c:309`).
  4. `handle_execute_service()` (`qrexec-daemon.c:1279-1314`) -> `handle_execute_service_child()` (`qrexec-daemon.c:1261-1275`) formats `cmd = "%s:QUBESRPC %s%s %s"` (length >4096, <= `MAX_QREXEC_CMD_LEN = 65535`) and invokes `qrexec_execute_vm(selected_target, ...)` (`qrexec-daemon-common.c:109-228`).
  5. `qrexec_execute_vm()` sends `MSG_EXEC_CMDLINE` with `cmd` over the dom0 Unix socket to the **victim target qube's `qrexec-daemon`**, where `handle_cmdline_body_from_client()` (`qrexec-daemon.c:661-684`) executes single-shot `libvchan_send(vchan, ...)` into the victim's stock 4096-byte control vchan ring (`qubes-core-vchan-xen/vchan/io.c:264-273`), receives `-1`, and calls `handle_vchan_error("send buf")` -> `exit(1)` (`qrexec-daemon.c:182-186`), unlinking `/var/run/qubes/qrexec.<victim>` and terminating the victim's `qrexec-daemon`.
- **Attacker control and vulnerable code**:
  The compromised caller qube controls both its own control vchan server ring size (`libxenvchan_server_init`) and the `service_name` (including argument) up to `MAX_SERVICE_NAME_LEN` (65000 bytes). `sanitize_message_from_agent()` (`qrexec-daemon.c:1358-1360,1374-1376`) permits up to 65000 bytes (assuming a 64 KiB control ring per `qrexec.h:40-42`), and `handle_execute_service_child()` (`qrexec-daemon.c:1261-1275`) forwards the resulting `cmd` directly to the target qube's `qrexec-daemon` without checking that the serialized `MSG_EXEC_CMDLINE` fits inside the target's 4096-byte control vchan ring:
  ```c
        bool const use_uuid = target_uuid != NULL;
        const char *const selected_target = use_uuid ? target_uuid : target;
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
  Because the target qube runs the unmodified stock `qrexec-agent` (4096-byte control ring, `qrexec-agent.c:411`), the victim's `qrexec-daemon` fails `libvchan_send` with `-1` and exits permanently, severing all qrexec operations to the victim qube (from dom0 `qvm-run` and from all other qubes) until the victim is restarted.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a policy rule permitting the compromised caller to invoke a service with `*` (arbitrary) argument on a running target qube. Under **default Qubes OS policies (`qubes-core-admin/qubes-rpc-policy/90-default.policy:74,78`)**, this holds out of the box without user interaction for:
    - any compromised TemplateVM (`@type:TemplateVM`) targeting `sys-net` via `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net`, and
    - any compromised Whonix update VM (`@tag:whonix-updatevm`) targeting `sys-whonix` via `qubes.UpdatesProxy * @tag:whonix-updatevm @default allow target=sys-whonix`.
    It also holds for any qube granted a `*`-argument service to another qube (e.g., `qubes.Gpg`, `qubes.Gpg2`, `qubes.SshAgent`, `qubes.USBAttach`) or any `ask` service approved by the user (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.StartApp`).
  - Unverified runtime assumption: exact `libxenvchan_client_init` behavior in Xen 4.19 when a guest advertises `write_order = 13` (8192 bytes) or `16` (65536 bytes) on `VCHAN_BASE_PORT`. Because `libvchan_client_init` (`qubes-core-vchan-xen/vchan/init.c:235`) imposes no ring-order cap and Qubes data vchans routinely use `VCHAN_BUFFER_SIZE = 65536` via the same `libxenvchan` implementation, an 8 KiB or 64 KiB server ring is expected to succeed. (On the target side, the crash of stock `qrexec-daemon` on a 5013-byte `MSG_EXEC_CMDLINE` was already empirically confirmed on bare-metal Qubes 4.3.2 in `ref/tracker/work/RESUBMIT-V3-core-qrexec-2/PR-261/FACTS-withdraw.md`.)
- **Decisive observation for verification**:
  With stock `qubes-core-qrexec` in dom0 and stock `qrexec-agent` (4096-byte control ring) in a victim target qube (such as `sys-net`), run a test control vchan server in an allowed caller qube configured with an 8192-byte or 65536-byte write ring and submit a `MSG_TRIGGER_SERVICE3` call with a ~4500-byte argument for an allowed service (`qubes.UpdatesProxy`). Observe that the caller's `qrexec-daemon` accepts and forwards the call while the victim's `qrexec-daemon` logs `Error while vchan send buf, exiting` and exits, causing subsequent dom0 `qvm-run` calls to the victim qube to fail with `connect /var/run/qubes/qrexec.<victim>: No such file or directory`.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Related to `QubesOS/qubes-issues#11377`, `ADV:25`, and withdrawn `QubesOS/qubes-core-qrexec#261`, which only reported a **self-DoS** when a caller runs the stock 4 KiB agent and explicitly assumed stock dom0 packages prevented one qube from killing another qube's `qrexec-daemon` (`ADV:25:178`: *"The message layouts rule out disabling another qube's qrexec this way, but this wasn't tested"*; `PR-261/FACTS-withdraw.md`: *"with the official dom0 packages only the calling qube loses qrexec on such a call"*).
  - The cross-qube victim `qrexec-daemon` kill on unmodified stock dom0 via a compromised caller widening its own control vchan server ring is **new** and refutes the prior assumption.
- **Other tree (`r43`) status**: Same vulnerable code at `trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:1264-1277` and `1366-1384`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:handle_execute_service_child` and `sanitize_message_from_agent`, plus `qubesidx.py query "vchan send recv message larger than 4096 ring buffer size exit"` (checked `qubes-core-vchan-xen/vchan/io.c:libvchan_send:257`, `qubes-core-vchan-xen/vchan/io.c:libvchan_recv:301`, `qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_init:606`, `qubes-gui-daemon/gui-common/txrx-vchan.c:write_data_exact:56`):
    - `qubes-gui-daemon` (`write_data_exact`) loops on `libvchan_write` and is not vulnerable to single-shot >ring-size failure.
    - `qubes-core-qrexec/agent/qrexec-agent.c:606` (`handle_server_exec_request_init`) has the paired receiver-side single-shot `libvchan_recv(ctrl_vchan, params, hdr->len)` on the stock 4096-byte ring, meaning any fix must bound forwarded `cmd` length to the target's control ring capacity (or negotiate ring size) rather than only chunking dom0 sends.
- **Confidence**: `high` — every step is directly verified in `qrexec-daemon.c`, `qrexec-daemon-common.c`, `qubes-core-vchan-xen/vchan/io.c`, `qrexec-agent.c`, and `90-default.policy`, with the target-side stock `qrexec-daemon` exit already empirically proven in `PR-261/FACTS-withdraw.md`.

---

## LEAD Q44-G-0031-03 | qubes-core-qrexec/daemon/qrexec-daemon.c:1088 | connect_daemon_socket drops requested_source_domain on fallback to qrexec-policy-exec and hardcodes a 4096-byte policy response limit that RemoteVM service= replies can overflow

- **Trust boundary**: `cross-qube RPC` (`RemoteVM` -> `dom0` / target qube, in opt-in `RemoteVM` relay configurations).
- **Call chain**:
  1. `handle_message_from_agent()` (`qrexec-daemon.c:1538-1577`) receives `MSG_TRIGGER_SERVICE4` with non-empty `source_domain` (the `RemoteVM` behind a relay qube `remote_domain_name`) -> `handle_execute_service()` (`qrexec-daemon.c:1279-1314`) -> `handle_execute_service_child()` (`qrexec-daemon.c:1201`) -> `connect_daemon_socket()` (`qrexec-daemon.c:1052-1164`).
  2. `connect_daemon_socket()` tries `/run/qubes/policy.sock` (`qrexec-daemon.c:1077-1097`), reading the reply with `qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes)` (`qrexec-daemon.c:1088`) and parsing it with `parse_policy_response()` (`qrexec-daemon.c:881-997`).
  3. On either `connect()` failure (e.g., `qrexec-policy-daemon` restarting, unavailable, or exhausted via LEAD Q44-G-0031-01) OR `RESPONSE_MALFORMED` (e.g., `qrexec-policy-daemon` returning a `RemoteVM` `allow` reply containing `service=<transport_rpc>+<request.target>+<request.service><request.argument>` exceeding 4095 bytes, causing `qubes_read_all_to_malloc` to return `NULL` / `ENOBUFS` and `result_bytes = 0`), `connect_daemon_socket()` falls back to `execl(policy_program, "qrexec-policy-exec", "--", remote_domain_name, target_domain, requested_service_name, NULL)` (`qrexec-daemon.c:1129-1135`).
- **Attacker control and vulnerable code**:
  An untrusted `RemoteVM` sending a relayed `MSG_TRIGGER_SERVICE4` call through an honest relay qube controls `target_domain` and `requested_service_name` (and in a multi-qube system, any compromised qube can also saturate `qrexec-policy-daemon` via LEAD Q44-G-0031-01).
  ```c
        size_t result_bytes;
        // this closes the socket
        char *result = qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes);
        int policy_result = parse_policy_response(result, result_bytes, true, user, target_uuid, target,
            requested_target, service_name, autostart, policy_source);
        if (policy_result != RESPONSE_MALFORMED) {
            ...
            return policy_result;
        }
        free(result);
  ```
  And in the fallback branch (`qrexec-daemon.c:1129-1135`):
  ```c
                execl(policy_program,
                        "qrexec-policy-exec",
                        "--",
                        remote_domain_name,
                        target_domain,
                        requested_service_name,
                        NULL);
  ```
  Two defects compound here:
  1. **Fail-open drop of `requested_source_domain`**: The fallback `execl()` omits `requested_source_domain` (`qrexec-policy-exec` CLI does not accept it). Policy is silently re-evaluated with `source = remote_domain_name` (the relay qube itself) instead of `requested_source_domain`, and `qrexec-policy-exec` returns no `policy_source=`, so `handle_execute_service_child()` (`qrexec-daemon.c:1221-1225`) passes `remote_domain_name` as `QREXEC_REMOTE_DOMAIN` to dom0 or the target VM. If the relay qube has broader permissions than the `RemoteVM` (or different `allow`/redirect rules), the `RemoteVM` gains the relay qube's policy privileges and identity.
  2. **4096-byte response limit vs `RemoteVM` `service=` echo**: `AllowResolution.execute()` (`qrexec/policy/parser.py:863-876`) echoes the full `service=<transport_rpc>+<request.target>+<request.service><request.argument>` in the policy response for `RemoteVM` targets. Even within a stock 4096-byte control vchan ring (~3880-byte `service_name` fits inside a 4095-byte `MSG_TRIGGER_SERVICE4` frame), the added `user=`, `result=`, `target=`, `target_uuid=`, `autostart=`, `requested_target=`, `service=<transport_rpc>+<target>+...`, and `policy_source=` lines exceed 4095 bytes, forcing `qubes_read_all_to_malloc(..., 4096)` to fail with `ENOBUFS` (`result_bytes = 0`) -> `RESPONSE_MALFORMED` -> fallback without `requested_source_domain`. (Also note minor defense-in-depth omissions: `parse_policy_response()` line 893 does not reset `*policy_source = NULL`, and line 1161 passes `daemon = true` instead of `false` on the fallback parse.)
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - **Not reachable under Qubes OS defaults**: requires the opt-in `RemoteVM` feature with a configured `relayvm` forwarding `MSG_TRIGGER_SERVICE4` calls on behalf of a less-privileged `RemoteVM`, plus either a `policy.sock` outage/exhaustion (e.g., via LEAD Q44-G-0031-01) or a `RemoteVM` policy rule allowing a ~3.88 KiB+ service argument whose `policy.sock` response exceeds 4095 bytes while the relay VM itself has a non-`RemoteVM` allow/redirect rule for the same `(target_domain, requested_service_name)`.
  - For a compromised `relayvm` itself (no honest relay boundary), the relay VM could already send `MSG_TRIGGER_SERVICE3` with `requested_source_domain = NULL`, so the security boundary relies on an honest relay forwarding an untrusted `RemoteVM`'s request.
- **Decisive observation for verification**:
  Configure a `RemoteVM` (`remote-a`) behind a relay qube (`relay-vm`) with policy denying `remote-a -> target` (or redirecting `remote-a` to a `RemoteVM` target) while allowing `relay-vm -> target`. With `qrexec-policy-daemon` stopped/unreachable (or returning a >4095-byte `service=` response), send a `MSG_TRIGGER_SERVICE4` with `source_domain="remote-a"` from `relay-vm`. Observe that before a fix, `connect_daemon_socket()` falls back to `qrexec-policy-exec` with `source=relay-vm`, allowing the call and passing `QREXEC_REMOTE_DOMAIN=relay-vm` to `target`; after a fail-closed fix (refusing fallback when `requested_source_domain` is non-empty and increasing/aligning the policy response buffer limit), the call is denied.
- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **Already reported in tracker (unfixed upstream)**: `S6-03` (`patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch`, reviewed in `verification/verified-patches/saturation/reviews/11-opus-review-s6-ipc-unpacker-usb-auth.md`). Not yet merged into `trees/r44` or `trees/r43`.
  - **New findings added here**: `S6-03` did not identify any attacker-triggerable way to force the fallback (explicitly noted as a gap in `11-opus-review-s6-ipc-unpacker-usb-auth.md`). This audit identifies both the 4096-byte `qubes_read_all_to_malloc` response overflow on `RemoteVM` `service=` responses (`qrexec-daemon.c:1088`) and the `qrexec-policy-daemon` FD-exhaustion trigger via LEAD Q44-G-0031-01.
- **Other tree (`r43`) status**: Same vulnerable code at `trees/r43/qubes-core-qrexec/daemon/qrexec-daemon.c:1088, 1129-1135, 1147`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-qrexec/daemon/qrexec-daemon.c:connect_daemon_socket` and `qubesidx.py query "policy socket fallback exec drops requested source domain"` (checked `qubes-gui-daemon/gui-daemon/xside.c:evaluate_clipboard_policy_dom0:1647` and `evaluate_clipboard_policy_socket:1681`, `qubes-core-qrexec/daemon/qrexec-daemon-common.c:connect_unix_socket:244`):
    - `xside.c` fails closed (`return false`) on `connect()` failure or invalid response from `policy.EvalSimple`, with no `qrexec-policy-exec` fallback and no `requested_source` concept. No cross-repo sibling found.
- **Confidence**: `medium` — the missing `requested_source_domain` in fallback and 4096-byte cap are `high`-confidence code defects directly visible at `qrexec-daemon.c:1088, 1129-1135`, while real-world security impact is `medium` because `RemoteVM` is an opt-in feature not enabled under Qubes OS defaults.
