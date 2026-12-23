# Findings for Chunk Q44-G-0023

Chunk: `qubes-core-qrexec/agent/qrexec-agent-data.c:1-420` (`r44`, class `G`, 8 functions).

---

## LEAD Q44-G-0023-01 | qubes-core-qrexec/agent/qrexec-agent-data.c:102 | Unbounded blocking vchan I/O in handle_handshake and spawn-failure replies bypasses 120s timeout

### Trust boundary and call chain
- **Trust boundary:** `cross-qube RPC` (compromised source qube, e.g., `TemplateVM` or AppVM with an `allow` policy rule -> target victim qube such as `sys-net`, `sys-whonix`, `vault`, or `GuiVM`; also reverse direction when a trusted caller qube invokes `qrexec-client-vm` targeting an untrusted qube).
- **Exact call chain:**
  1. Untrusted source qube sends `MSG_TRIGGER_SERVICE4` to dom0 `qrexec-daemon` (`daemon/qrexec-daemon.c:1550`) -> `handle_execute_service_child()` (`daemon/qrexec-daemon.c:1249-1260`) -> `qrexec_execute_vm()` (`daemon/qrexec-daemon-common.c:191`) sends `MSG_EXEC_CMDLINE` with `connect_domain = source_domid` and an allocated port from target's `used_vchan_ports[256]` (`daemon/qrexec-daemon.c:104,631`).
  2. Target qube `qrexec-agent` (`agent/qrexec-agent.c:704`, or `qrexec-fork-server.c:100`) -> `handle_new_process()` (`agent/qrexec-agent-data.c:324`) -> `handle_new_process_common()` (`agent/qrexec-agent-data.c:202`).
  3. `handle_new_process_common()` connects to the untrusted source qube's vchan server with `libvchan_client_init_async()` (`agent/qrexec-agent-data.c:226`) and `qubes_wait_for_vchan_connection_with_timeout(data_vchan, wait_fd, false, 120)` (`agent/qrexec-agent-data.c:231-235`), which finishes with `blocking = true` (`libqrexec/vchan_timeout.c:55`, `qubes-core-vchan-xen/vchan/init.c:239`).
  4. Immediately afterward, `handle_new_process_common()` calls `handle_handshake(data_vchan)` (`agent/qrexec-agent-data.c:236`) -> blocking `libvchan_send()` / `libvchan_recv()` (`agent/qrexec-agent-data.c:102,107,113,123`). Similarly, on service spawn failure (`exit_code != 0`), `handle_new_process_common()` calls blocking `libvchan_send()` and `send_exit_code()` (`agent/qrexec-agent-data.c:268-271`) with no timeout.
  5. Reverse path: `qrexec-client-vm.c:main()` (`agent/qrexec-client-vm.c:337,341`) -> `handle_data_client()` (`agent/qrexec-agent-data.c:373-378`) -> `handle_handshake(data_vchan)` (`agent/qrexec-agent-data.c:378`).

### Attacker-controlled input, vulnerable code, and defect
- **What the attacker controls:** As the vchan server (`connect_domain`), the compromised source qube controls the XenStore server entries (`ring-ref`, `event-channel`), the shared `vchan_interface` ring page (`left.in_prod`/`in_cons`, `right.out_prod`/`out_cons`), and whether/when `MSG_HELLO` bytes are written or read.
- **Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:102-126`, `231-239`, `267-273`):**
```c
    if (libvchan_send(ctrl, &hdr, sizeof(hdr)) != sizeof(hdr)) {
        LOG(ERROR, "Failed to send HELLO hdr to agent");
        return -1;
    }

    if (libvchan_send(ctrl, &info, sizeof(info)) != sizeof(info)) {
        LOG(ERROR, "Failed to send HELLO hdr to agent");
        return -1;
    }

    /* receive MSG_HELLO from remote */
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
    if (qubes_wait_for_vchan_connection_with_timeout(
                data_vchan, wait_fd, false, connection_timeout) < 0) {
        LOG(ERROR, "Data vchan connection failed");
        exit(1);
    }
    data_protocol_version = handle_handshake(data_vchan);
    if (data_protocol_version < 0) {
        exit(1);
    }
```
```c
                struct msg_header hdr = { .type = MSG_DATA_STDOUT, .len = 0 };
                libvchan_send(data_vchan, &hdr, sizeof(hdr));
                hdr.type = MSG_DATA_STDERR;
                libvchan_send(data_vchan, &hdr, sizeof(hdr));
                send_exit_code(data_vchan, exit_code);
                libvchan_close(data_vchan);
                return exit_code;
```
- **What goes wrong:** `handle_new_process_common()` explicitly enforces `connection_timeout = 120` on establishing the vchan so an unresponsive peer cannot hold target agent resources indefinitely, but then performs blocking `libvchan_send()` and `libvchan_recv()` inside `handle_handshake()` (and blocking `libvchan_send()`/`send_exit_code()` on spawn error) with **no timeout**. An untrusted peer that publishes its vchan XenStore entries and then withholds `MSG_HELLO` (or sets `in_prod - in_cons == ring_size` on its shared ring page so `libvchan_send` blocks) bypasses both the 120-second `connection_timeout` and any service-side exit/idle timeout (or non-existent service `QREXEC_EXIT_SERVICE_NOT_FOUND`). Each stalled call pins a forked `qrexec-agent` child (running as root in the target qube), a `connection_info[MAX_FDS]` slot (`MAX_FDS = 256`, `agent/qrexec-agent.c:77`), and a `used_vchan_ports[MAX_CLIENTS]` slot (`MAX_CLIENTS = 256`, `daemon/qrexec-daemon.c:96,104`) in dom0's `qrexec-daemon` for the target qube. Exhausting all 256 slots blocks all subsequent qrexec calls to the target qube—including administrative `dom0` calls (`qvm-run`, firewall/network updates) and calls from other qubes—until the attacking qube is stopped. (Secondary amplification in `handle_new_process_common` at lines 307-308: for socket/`/dev/tcp` services such as `qubes.UpdatesProxy`, `open_logger()` is called even though `stderr_fd == -1`, spawning an unused root `logger` child and pipe for every established connection.)

### Preconditions under Qubes OS defaults & unverified assumptions
- **Preconditions under defaults:** The compromised source qube must be permitted by qrexec policy to call at least one service on the target qube. Under default `90-default.policy`, `@type:TemplateVM` is allowed to call `qubes.UpdatesProxy` on `sys-net` and `@tag:whonix-updatevm` is allowed to call `qubes.UpdatesProxy` on `sys-whonix`; user-configured `allow` rules (e.g., Split-GPG to `vault`, `qubes.ConnectTCP`, `qubes.SshAgent`) expose those targets as well. Even if `tinyproxy` in `sys-net`/`sys-whonix` is stopped or has an idle timeout, stalling in `handle_handshake()` occurs before `execute_parsed_qubes_rpc_command()` and pins the target's ports indefinitely.
- **Assumptions not yet verified:** Exact Linux `libxenvchan` blocking behavior when peer advertises zero write-ring space vs withholding `MSG_HELLO` was traced statically in `qubes-core-vchan-xen/vchan/io.c` (lines 257-318); live dom0/VM verification was not run (source review only).

### Decisive verification observation
- Trigger a policy-allowed cross-qube RPC call (e.g., `qubes.UpdatesProxy` from a TemplateVM to `sys-net`) where the calling side creates the data vchan server (`ring-ref`/`event-channel`) and lets the target connect, then deliberately refrains from writing `MSG_HELLO` (or stops reading after `MSG_HELLO` when calling a non-existent service).
- **Expected defective behavior:** The target's forked `qrexec-agent` child stays blocked inside `handle_handshake()` (`libvchan_recv`) well past `connection_timeout = 120` seconds (indefinitely), keeping its `connection_info` slot and the target's dom0 `qrexec-daemon` `used_vchan_ports` entry occupied. Repeating across 256 calls causes subsequent `qvm-run` calls from dom0 to the target qube to fail with `"Failed to allocate new vchan port, too many clients?"`.
- **Expected fixed behavior:** Handshake and failure-reply I/O use non-blocking/poll-timed vchan operations bounded by a short timeout (e.g., sharing `connection_timeout`), cleanly terminating the child and sending `MSG_CONNECTION_TERMINATED` to free the port.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.** `EXP-U21` (`covered-clean.md`) fuzzed `handle_handshake()` framing/version validation on a mock in-memory vchan, not blocking timeout bypass; `QubesOS/qubes-core-qrexec#257` and `#259` address buffer fallback and idle `ppoll` wakeups only.

### Comparison against `r43`
- **Same vulnerable code in `r43`:** `r43/qubes-core-qrexec/agent/qrexec-agent-data.c:91-136` (`handle_handshake`), `230-238`, and `266-272` (`handle_new_process_common`) are identical.

### Cross-repo variant check
- `qubesidx.py similar -k 8 r44:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_handshake`:
  1. **`qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_agent_handshake` (317-364) — CONFIRMED VARIANT (higher impact: `guest -> dom0`!):** Called from `run_qrexec_to_dom0()` (`daemon/qrexec-daemon-common.c:544-564`) right after a 5-second `qubes_wait_for_vchan_connection_with_timeout(..., 5)` and from `daemon/qrexec-client.c:423`; uses blocking `read_vchan_all()` / `write_vchan_all()` with no timeout, allowing ANY untrusted qube (via default `@anyvm -> dom0` services like `qubes.GetDate` or `qubes.NotifyTools`) to pin dom0 policy-handler children indefinitely.
  2. **`qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_hello` (235-284) — CONFIRMED VARIANT (startup only):** Uses blocking `libvchan_recv()` / `libvchan_send()` during per-VM `qrexec-daemon` startup (only affects that untrusted VM's own `qrexec-daemon`, not other VMs).
  3. `qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_daemon_handshake` (68-107) — local dom0 Unix socket between trusted dom0 processes; not cross-domain.
  4. `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_client_hello` (717-745) — local dom0 Unix socket; not cross-domain.
- `qubesidx.py query --tree r44 -k 8 "vchan handshake libvchan_recv libvchan_send blocking without timeout"`:
  - Checked `qubes-core-vchan-xen/vchan/io.c:libvchan_recv` (301-318) and `libvchan_send` (257-274): confirmed both block indefinitely in `libvchan__wait_event()` / `libxenvchan_*` when `blocking == 1` until data/space arrives or the remote domain dies (`@releaseDomain` / `evtchn` unbind).
  - Checked `qubes-gui-daemon/pulse/pacat-simple-vchan.c:vchan_rec_callback` (438-517): uses `libvchan_data_ready()` before reading (event-driven, no unbounded blocking handshake).

### Confidence
- **Confidence: `medium`.** The unbounded blocking wait bypassing `connection_timeout = 120` is 100% certain from the source. Impact for `qrexec-agent-data.c` specifically is cross-qube persistent DoS against any target qube to which the attacker has an `allow` rule (including `TemplateVM -> sys-net` and `whonix-updatevm -> sys-whonix` under default policy); note that for an active persistent socket service like `qubes.UpdatesProxy`, an allowed caller could already hold connections open post-handshake until backend idle timeout, whereas this bug makes the hang indefinite before service execution regardless of service type, timeout, or existence, and its direct sibling `handle_agent_handshake()` affects `@anyvm -> dom0` under default policy.

---

## LEAD Q44-G-0023-02 | qubes-core-qrexec/agent/qrexec-agent-data.c:331 | Forked qrexec-agent child inherits all parent FDs, hanging refused qrexec-client-vm calls and pinning ctrl_vchan

### Trust boundary and call chain
- **Trust boundary:** `cross-qube RPC` (untrusted peer qube allowed to call a service on a victim qube -> victim qube's `qrexec-agent` and local `qrexec-client-vm` callers; e.g., compromised `TemplateVM` calling `qubes.UpdatesProxy` on `sys-net` or `sys-whonix`, or any peer qube calling a headless/socket/root service on a victim qube).
- **Exact call chain:**
  1. In the victim qube, a local process invokes `qrexec-client-vm` (`agent/qrexec-client-vm.c:260`), connecting to `/var/run/qubes/qrexec-agent`. `qrexec-agent` accepts `client_fd` (`agent/qrexec-agent.c:938`), forwards `MSG_TRIGGER_SERVICE4` with `ident = "SOCKET<client_fd>"` to dom0 (`agent/qrexec-agent.c:917-924`), and keeps `client_fd` open awaiting dom0's verdict (`MSG_SERVICE_CONNECT` or `MSG_SERVICE_REFUSED`).
  2. While `client_fd` is open in `qrexec-agent`, an incoming `MSG_EXEC_CMDLINE` arrives on `ctrl_vchan` for a service that does not use `qrexec-fork-server`—which is **always** true for `qubes.UpdatesProxy` and `qubes.ConnectTCP` (`skip-service-descriptor=true`, `exit-on-service-eof=true` -> `qrexec_cmd_use_fork_server()` returns `false` at `libqrexec/exec.c:478-482`), for any `nogui:` or `root` service, and for every service in headless qubes (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`, stubdomains) where `qrexec-fork-server` is not running.
  3. `qrexec-agent.c:handle_server_exec_request_do()` (`agent/qrexec-agent.c:704`) calls `handle_new_process()` (`agent/qrexec-agent-data.c:324`).
  4. `handle_new_process()` calls `fork()` (`agent/qrexec-agent-data.c:331`) and enters `handle_new_process_common()` (`agent/qrexec-agent-data.c:342`) in the child without calling `exec()` and without closing inherited FDs `>= 3`.
  5. When dom0 rejects the victim's outgoing call with `MSG_SERVICE_REFUSED`, `handle_service_refused()` (`agent/qrexec-agent.c:730`) calls `close(socket_fd)` (without `shutdown()`), expecting EOF to wake `qrexec-client-vm.c:285` (`read(trigger_fd, &exec_params, sizeof(exec_params))`). Similarly, `expire_trigger_clients()` (`agent/qrexec-agent.c:840,859`) calls only `close(client->fd)`.

### Attacker-controlled input, vulnerable code, and defect
- **What the attacker controls:** The untrusted peer qube initiates and controls the lifetime of the incoming service connection handled by `handle_new_process()` -> `handle_new_process_common()` (and can hold it open indefinitely either during `qrexec_process_io()` or via LEAD Q44-G-0023-01 in `handle_handshake()`).
- **Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:324-345`):**
```c
/* Returns PID of data processing process */
pid_t handle_new_process(int type, int connect_domain, int connect_port,
                         struct qrexec_parsed_command *cmd, const char *cmdline_for_logging)
{
    int exit_code;
    pid_t pid;
    assert(type != MSG_SERVICE_CONNECT);

    switch (pid=fork()){
        case -1:
            PERROR("fork");
            return -1;
        case 0:
            break;
        default:
            return pid;
    }

    /* child process */
    exit_code = handle_new_process_common(type, connect_domain, connect_port,
                                          cmd, 0, cmdline_for_logging);
    exit(exit_code);
}
```
- **What goes wrong:** Unlike `qrexec-daemon.c:handle_execute_service_child()` (`daemon/qrexec-daemon.c:1189-1196`) and `libqrexec/exec.c:fix_fds()` (`libqrexec/exec.c:235-246`), the child forked by `handle_new_process()` never closes inherited FDs `>= 3` when running inside `qrexec-agent` (`!qrexec_is_fork_server`). Although `handle_new_process_common()` needs zero FDs `>= 3` from `qrexec-agent` (it creates `data_vchan`, service pipes/sockets, and `logger_fd` fresh, and `qrexec-agent` tracks it by PID rather than socket FD), the child inherits and retains open references to:
  - every in-flight local `qrexec-client-vm` socket (`client_fd`) awaiting policy decision;
  - every pending `trigger_clients[i].fd` and active `connection_info[i].fd`;
  - `trigger_fd` (`/var/run/qubes/qrexec-agent`); and
  - `ctrl_vchan`'s Xen FDs (`/dev/xen/evtchn`, `/dev/xen/gntalloc`, xenctrl, xenstore).
  Note that `SOCK_CLOEXEC` does **not** close FDs across `fork()`, and the `handle_new_process` data-relay process never calls `exec()` (only its grandchild does, via `fix_fds()`). Consequently:
  1. **Indefinite hang of refused/timed-out `qrexec-client-vm` processes:** When `qrexec-agent` executes `close(socket_fd)` in `handle_service_refused()` (`agent/qrexec-agent.c:730`) or `close_trigger_client()` (`agent/qrexec-agent.c:840`), the underlying Unix socket stays open because the forked `handle_new_process` child still holds a duplicate FD. The victim's `qrexec-client-vm` stays blocked indefinitely in `read(trigger_fd, &exec_params, sizeof(exec_params))` (`agent/qrexec-client-vm.c:285`, which has no timeout) instead of receiving EOF and exiting with `Request refused` (126). An untrusted peer holding an incoming call open freezes every refused `qrexec-client-vm` call that overlapped with its `fork()` for as long as the peer keeps its connection open.
  2. **Control vchan pinned across `qrexec-agent` restarts:** Because `systemd/qubes-qrexec-agent.service` sets `KillMode=process`, restarting `qubes-qrexec-agent` kills only the parent while leaving `handle_new_process` children alive; those children retain `ctrl_vchan`'s `/dev/xen/evtchn` and `/dev/xen/gntalloc` FDs until the untrusted peer disconnects.
  3. **O(N^2) kernel FD reference retention:** Every concurrent `handle_new_process` child duplicates all currently open `qrexec-agent` client sockets and holds them for its entire lifetime.
  (Note: in `qrexec-fork-server`, `qrexec_is_fork_server == true`, the child intentionally inherits the single per-request `fd` so `qrexec-agent` detects exit via EOF, though it still unnecessarily inherits the listening socket `s` from `qrexec-fork-server.c:146`.)

### Preconditions under Qubes OS defaults & unverified assumptions
- **Preconditions under defaults:**
  - The incoming call must overlap in time with an open `client_fd` in the victim qube's `qrexec-agent` (for example, any `ask`-policy call while the user considers a prompt and denies it, or any concurrent refused call) AND must execute through `qrexec-agent`'s `handle_new_process()` rather than `qrexec-fork-server`.
  - Under defaults, `qubes.UpdatesProxy` (`@type:TemplateVM -> sys-net` and `@tag:whonix-updatevm -> sys-whonix`) **always** bypasses `qrexec-fork-server` due to `qubes.UpdatesProxy.config` (`skip-service-descriptor=true`, `exit-on-service-eof=true`), and service qubes (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) and stubdomains do not run `qrexec-fork-server` at all.
- **Assumptions not yet verified:** Verified strictly from source code (`qrexec-agent.c`, `qrexec-agent-data.c`, `qrexec-client-vm.c`, `qubes-qrexec-agent.service`); not executed on a live Qubes host.

### Decisive verification observation
- In a victim qube without `qrexec-fork-server` (or invoking a `skip-service-descriptor=true` service like `qubes.UpdatesProxy`), start a local `qrexec-client-vm` call whose policy will pause (e.g., `ask`) and then deny (`MSG_SERVICE_REFUSED`).
- While that `qrexec-client-vm` call is pending in dom0, trigger an incoming qrexec call from a peer qube that stays open (handled via `handle_new_process()`).
- **Expected defective behavior:** Inspecting `/proc/<handle_new_process_child_pid>/fd` shows the child holds open copies of `qrexec-agent`'s `ctrl_vchan` FDs, `trigger_fd`, and the pending `qrexec-client-vm` Unix socket. After dom0 sends `MSG_SERVICE_REFUSED` and `qrexec-agent` closes its copy of `socket_fd`, the victim's `qrexec-client-vm` remains hung in `read(trigger_fd, ...)` and only prints `Request refused` and exits after the peer qube's incoming connection finally closes.
- **Expected fixed behavior:** When `!qrexec_is_fork_server`, `handle_new_process()` closes all FDs `>= 3` (`close_range(3, ~0U, 0)` with fallback loop) in the child immediately after `fork()`, so `qrexec-client-vm` receives EOF and exits with 126 immediately upon `MSG_SERVICE_REFUSED` regardless of active incoming calls.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.** `QubesOS/qubes-core-qrexec#259` modifies `handle_new_process()` only to unblock `SIGTERM`; no prior advisory, QSB, or PR reports inherited FDs in `handle_new_process()`.

### Comparison against `r43`
- **Same vulnerable code in `r43`:** `r43/qubes-core-qrexec/agent/qrexec-agent-data.c:319-341` (`handle_new_process`) has the exact same `fork()` without closing inherited FDs.

### Cross-repo variant check
- `qubesidx.py similar -k 8 r44:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_new_process`:
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_just_exec` (139-188): calls `fix_fds()` (`close_range(3, ~0U, 0)`) in child before `do_exec()` — clean.
  - `qubes-core-qrexec/libqrexec/exec.c:do_fork_exec` (249-300): calls `fix_fds()` (`close_range(3, ~0U, 0)`) in child before `exec_func()` — clean.
  - `qubes-core-qrexec/agent/qrexec-fork-server.c:handle_single_command` (69-105): calls `handle_new_process()`, where child intentionally keeps the accepted client `fd` (for EOF signaling to `qrexec-agent`) but unnecessarily inherits listening socket `s` (minor).
  - `qubes-core-qrexec/agent/qrexec-client-vm.c:main` (135-348): explicitly calls `close(inpipe[1]); close(outpipe[0]); close(trigger_fd);` in forked child (lines 310-312) — clean!
- `qubesidx.py query --tree r44 -k 8 "fork child inherits open file descriptors sockets without close_range"`:
  - Checked `qubes-core-qrexec/libqrexec/exec.c:fix_fds` (222-247) and `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_execute_service_child` (1189-1196): both already use `syscall(SYS_close_range, 3, ~0U, 0)` with fallback loop; `handle_new_process()` is the missing peer site.
  - Checked `qubes-app-linux-split-gpg/src/gpg-common.c:prepare_pipes_and_run` (498-567) and `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:main` (21-92): not affected by this pattern.

### Confidence
- **Confidence: `high`.** The FD inheritance across `fork()` without `exec()` or `close_range()`, the exact `close(socket_fd)` without `shutdown()` in `handle_service_refused()` (`agent/qrexec-agent.c:730`), and the blocking `read(trigger_fd, ...)` in `qrexec-client-vm.c:285` are deterministic POSIX semantics directly verified in source.

---

## LEAD Q44-G-0023-03 | qubes-core-qrexec/agent/qrexec-agent-data.c:373 | Timeout in handle_data_client exits without libvchan_close, leaking XenStore entries and poisoning port reuse

### Trust boundary and call chain
- **Trust boundary:** `cross-qube RPC` (compromised or unresponsive target peer qube / DispVM -> trusted calling qube such as `work`, `vault`, or `GuiVM` invoking `qrexec-client-vm` on the untrusted target).
- **Exact call chain:**
  1. Trusted caller qube runs `qrexec-client-vm <untrusted_target> <service>` (`agent/qrexec-client-vm.c:135,337,341`).
  2. Dom0 `qrexec-daemon` allocates `connect_port` from the lowest free entry in `used_vchan_ports[]` (starting at `VCHAN_BASE_DATA_PORT = 513`), sends `MSG_EXEC_CMDLINE` to the target **first** (`daemon/qrexec-daemon-common.c:191-198`), and then sends `MSG_SERVICE_CONNECT` to the caller (`daemon/qrexec-daemon-common.c:214`).
  3. Caller's `qrexec-client-vm` calls `handle_data_client()` (`agent/qrexec-agent-data.c:348`).
  4. `handle_data_client()` calls `libvchan_server_init(connect_domain, connect_port, buffer_size, buffer_size)` (`agent/qrexec-agent-data.c:367-368`), which writes XenStore entries `/local/domain/<caller_domid>/data/vchan/<target_domid>/<port>/{ring-ref,event-channel}` (`qubes-core-vchan-xen/vchan/init.c:54-56`).
  5. `handle_data_client()` calls `qubes_wait_for_vchan_connection_with_timeout(data_vchan, libvchan_fd_for_select(data_vchan), true, 120)` (`agent/qrexec-agent-data.c:373-377`). When the target does not connect within 120 seconds, it returns `-1` without calling `libvchan_wait()` (`libqrexec/vchan_timeout.c:44-46`), and `handle_data_client()` immediately calls `exit(1)` (`agent/qrexec-agent-data.c:376`) without calling `libvchan_close(data_vchan)`.

### Attacker-controlled input, vulnerable code, and defect
- **What the attacker controls:** The untrusted target qube controls whether and when it connects to the caller's vchan server; simply refusing to connect for 120 seconds triggers the timeout path deterministically.
- **Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:367-381`):**
```c
    data_vchan = libvchan_server_init(connect_domain, connect_port,
                                      buffer_size, buffer_size);
    if (!data_vchan) {
        LOG(ERROR, "Data vchan connection failed");
        exit(1);
    }
    if (qubes_wait_for_vchan_connection_with_timeout(
            data_vchan, libvchan_fd_for_select(data_vchan), true, connection_timeout) < 0) {
        LOG(ERROR, "Data vchan connection failed");
        exit(1);
    }
    data_protocol_version = handle_handshake(data_vchan);
    if (data_protocol_version < 0) {
        exit(1);
    }
```
- **What goes wrong:** Contrast with `daemon/qrexec-client.c:406-411` and `daemon/qrexec-daemon-common.c:544-549`, both of which explicitly call `libvchan_close(data_vchan)` on timeout. In `qubes-core-vchan-xen/vchan/io.c:409-425`, `libvchan_close()` is the **only** cleanup path (`/* remove server xenstore entry in case of no client connected */`) that deletes `ctrl->xs_path` (`data/vchan/<target_domid>/<port>`) when `libvchan_wait()` has never run. Because `handle_data_client()` calls `exit(1)` without `libvchan_close(data_vchan)`, the XenStore nodes persist in `xenstored` after process exit (kernel process teardown closes grants/evtchn but does not touch XenStore). This causes two problems:
  1. **Stale XenStore race breaking subsequent calls on the reused port:** On `exit(1)`, `qrexec-client-vm`'s `trigger_fd` closes -> `qrexec-agent` sends `MSG_CONNECTION_TERMINATED` -> dom0 frees `connect_port` (e.g., 513). On the next call from the same caller to the same target reusing port 513, `qrexec_execute_vm()` sends `MSG_EXEC_CMDLINE` to the target **before** `MSG_SERVICE_CONNECT` to the caller (`daemon/qrexec-daemon-common.c:191-214`). The target's `libvchan_client_init_async_finish()` (`qubes-core-vchan-xen/vchan/init.c:216-235`) immediately observes the **stale** `event-channel` and `ring-ref` from the leaked XenStore directory before the caller calls `libvchan_server_init()`, attempts `libxenvchan_client_init()` against the dead grant/evtchn, and fails immediately; the caller then times out for another 120 seconds and exits without removing the stale entry again.
  2. **Permanent XenStore entry quota leak in the calling qube:** Each timed-out call from a long-lived caller qube to a fresh DispVM (unique `connect_domain`) permanently leaks 4 XenStore entries (`<domid>`, `<port>`, `ring-ref`, `event-channel`) in `/local/domain/<caller>/data/vchan/` against the domain's XenStore entry quota (default 1000 entries in `xenstored`), never freed until the caller qube shuts down.

### Preconditions under Qubes OS defaults & unverified assumptions
- **Preconditions under defaults:** A trusted qube invokes `qrexec-client-vm` targeting an untrusted qube or DispVM (common under default `90-default.policy`: `@anyvm -> @dispvm allow` for `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.GetImageRGBA`, or `ask`-approved `qubes.Filecopy` to an untrusted qube), and the target fails/refuses to connect to the data vchan within 120 seconds.
- **Assumptions not yet verified:** XenStore quota exhaustion requires ~250-333 timed-out calls from the same long-lived caller qube (so quota DoS is gradual); the port-reuse race on a single timed-out call depends on the target receiving `MSG_EXEC_CMDLINE` and calling `xs_read(..., ".../event-channel")` before the caller overwrites the path via `libvchan_server_init()` (which is the natural order because `qrexec_execute_vm` notifies target before caller). Not verified on a live Xen/Qubes host (source review only).

### Decisive verification observation
- Run `qrexec-client-vm` from a caller qube to a target qube whose `qrexec-agent` is prevented from connecting to the data vchan port (e.g., paused or refusing to open the data vchan) and let the 120-second `connection_timeout` expire.
- **Expected defective behavior:** After `qrexec-client-vm` exits with `Data vchan connection failed` (exit 1), `xenstore-ls /local/domain/<caller_domid>/data/vchan/<target_domid>` still shows `<port>/ring-ref` and `<port>/event-channel` present. Running a second normal call from caller to target on the reused port causes the target's `libvchan_client_init_async_finish` to race on the stale entry and fail immediately.
- **Expected fixed behavior:** Adding `libvchan_close(data_vchan);` before `exit(1)` at `qrexec-agent-data.c:376` removes `/local/domain/<caller_domid>/data/vchan/<target_domid>/<port>` from XenStore on timeout, leaving no stale entries for subsequent calls.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New.** `QubesOS/qubes-core-qrexec#257` modifies lines 367-369 of `handle_data_client()` to retry `libvchan_server_init()` with 64 KiB buffers when allocation fails, and does not touch the timeout path at lines 373-377.

### Comparison against `r43`
- **Same vulnerable code in `r43`:** `r43/qubes-core-qrexec/agent/qrexec-agent-data.c:369-373` has the identical `exit(1)` without `libvchan_close(data_vchan)` on timeout.

### Cross-repo variant check
- `qubesidx.py similar -k 8 r44:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client`:
  - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_new_process_common` (202-321): also omits `libvchan_close(data_vchan)` before `exit(1)` on timeout (234) and handshake error (238), but it is a vchan **client** (does not create XenStore server entries, so no XenStore leak).
  - `qubes-core-qrexec/daemon/qrexec-client.c:main` (398-412): explicitly calls `libvchan_close(data_vchan)` on timeout — clean.
  - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:run_qrexec_to_dom0` (544-549): explicitly calls `libvchan_close(data_vchan)` on timeout — clean.
- `qubesidx.py query --tree r44 -k 8 "libvchan_server_init timeout exit without libvchan_close xenstore leak"`:
  - Checked `qubes-core-vchan-xen/vchan/io.c:libvchan_close` (409-436): confirmed `libvchan_close()` removes `ctrl->xs_path` (`xs_rm(xs, 0, ctrl->xs_path)` at line 421), and noted minor secondary detail that unlike `libvchan_wait()` (`io.c:393-396`), `libvchan_close()` does not prune an empty parent `data/vchan/<domain>` directory.
  - Checked `qubes-core-qubesdb/daemon/db-daemon.c:init_vchan` (707-752): closes previous `d->vchan` before re-initializing; does not exit on server wait timeout.

### Confidence
- **Confidence: `medium`.** The missing `libvchan_close(data_vchan)` and resulting XenStore leak on timeout are 100% certain from source (and directly contrast with `daemon/qrexec-client.c:409`). Confidence is rated `medium` rather than `high` for security impact because XenStore quota exhaustion requires many (~250+) timed-out calls from the caller qube, and the port-reuse failure race primarily manifests as a persistent reliability/DoS break across repeated calls to the same domain pair.
