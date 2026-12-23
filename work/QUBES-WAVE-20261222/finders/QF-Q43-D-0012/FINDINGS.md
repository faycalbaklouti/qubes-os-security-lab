# Findings: Q43-D-0012 (`qubes-core-qrexec/agent/qrexec-agent-data.c:1-416`)

## LEAD Q43-D-0012-01 | qubes-core-qrexec/agent/qrexec-agent-data.c:91 | Unbounded blocking libvchan_send/libvchan_recv in handle_handshake bypasses 120s connection timeout

- **Trust boundary and call chain:**
  - `cross-qube RPC` (`compromised peer qube -> victim qube` and `victim's dom0 qrexec-daemon`).
  - Incoming RPC service path (`peer -> victim`): peer triggers an allowed service via dom0 -> victim's dom0 `qrexec-daemon` allocates a port in `used_vchan_ports[MAX_CLIENTS]` (`daemon/qrexec-daemon.c:479-515`) -> victim `agent/qrexec-agent.c:handle_server_exec_request_do:702` (or `agent/qrexec-fork-server.c:handle_single_command:100`) -> `agent/qrexec-agent-data.c:handle_new_process:337` -> `handle_new_process_common:225-238` -> `qubes_wait_for_vchan_connection_with_timeout(..., 120)` (`:230`) -> `handle_handshake(data_vchan)` (`:235`) -> blocking `libvchan_send()` / `libvchan_recv()` (`:102, 107, 113, 122`).
  - Outgoing RPC client path (`victim -> peer`): victim `agent/qrexec-client-vm.c:main:337,341` -> `agent/qrexec-agent-data.c:handle_data_client:363-377` -> `qubes_wait_for_vchan_connection_with_timeout(..., 120)` (`:369`) -> `handle_handshake(data_vchan)` (`:374`).

- **Attacker control, vulnerable code, and failure mode:**
  - The peer qube controls vchan ring state and whether/when `MSG_HELLO` bytes are written once the vchan connects.
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:91-125`, called from `:230-238` and `:369-377`):
    ```c
    int handle_handshake(libvchan_t *ctrl)
    {
        struct msg_header hdr;
        struct peer_info info;
        int actual_version;

        /* send own HELLO */
        hdr.type = MSG_HELLO;
        hdr.len = sizeof(info);
        info.version = QREXEC_PROTOCOL_VERSION;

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
    ```
  - Both callers explicitly enforce `connection_timeout = 120` during vchan connection setup (`:219, 230` and `:358, 369`), and `libvchan_server_init` / `libvchan_client_init_async_finish(..., true)` leave the vchan in blocking mode (`qubes-core-vchan-xen/vchan/init.c:60, 236`). Immediately after the timed connection succeeds, `handle_handshake()` performs blocking `libvchan_send()` and `libvchan_recv()` with no timeout (`ppoll` is never used).
  - If the peer lets the vchan connect and then withholds `MSG_HELLO` (or, as vchan server, presents a full ring header so `libvchan_send()` blocks), the victim's `handle_new_process` child or `qrexec-client-vm` blocks indefinitely, completely bypassing `connection_timeout = 120`.
  - On the incoming service path (`handle_new_process_common`), the child hangs before the requested service is even executed, pinning a `connection_info[MAX_FDS]` slot in victim `qrexec-agent` and a `used_vchan_ports` slot in victim's dom0 `qrexec-daemon` even if the service does not read stdin, finishes immediately, or is not installed on the victim (`QREXEC_EXIT_SERVICE_NOT_FOUND`). Because `daemon/qrexec-daemon.c:allocate_vchan_port:503-513` allocates ports by parity (`connect_domain > remote_domain_id ? 1 : 0`, `step = 2`), one compromised peer qube holding 128 stalled handshakes exhausts all 128 ports of its parity in the victim's dom0 `qrexec-daemon`, blocking all other same-parity qubes from initiating any qrexec call to the victim (and two opposite-parity compromised qubes exhaust all 256 slots, blocking dom0 calls to the victim as well).

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - For Path A (`peer -> victim`), qrexec policy must allow the compromised peer to invoke at least one service on the victim (default examples: TemplateVM -> `sys-net` or `sys-whonix` via `qubes.UpdatesProxy` in `90-default.policy:75,79`; or any user-configured `allow` rule such as `qubes.Gpg2` to `vault`). Note that for streaming services that read stdin until EOF (such as `qubes.UpdatesProxy`), an authorized peer can already hold ports open post-handshake by withholding stdin EOF; this bug specifically breaks `connection_timeout` before service launch, enabling indefinite pinning even on one-shot, non-stdin, or uninstalled services, and affecting `handle_data_client` callers expecting `connection_timeout` to bound connection establishment.
  - Runtime Xen `libxenvchan_recv` behavior when the peer domain remains alive without writing was verified from `qubes-core-vchan-xen/vchan/io.c:105-111` (wrapper around blocking `libxenvchan_recv`); no live Xen lab test was run in this source-only pass.

- **Decisive observation for verification:**
  - Establish a data vchan connection to `handle_new_process_common` (targeting a nonexistent or immediately-exiting service) or `handle_data_client`, complete vchan attach so `qubes_wait_for_vchan_connection_with_timeout()` returns `0`, then refrain from sending `MSG_HELLO`. Observe that the process remains blocked in `handle_handshake()` past the 120s `connection_timeout` (and holds its `qrexec-agent` `connection_info` slot and `qrexec-daemon` `used_vchan_ports` entry indefinitely); after adding a handshake deadline via `ppoll()`, observe that it aborts at the timeout and releases the slot and port.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** (not previously reported or fixed).

- **Other tree (`r44`) status:**
  - Present verbatim in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent-data.c:91-136` (called at `r44:236` and `r44:378`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_handshake` and `qubesidx.py query --tree r43 "libvchan_recv libvchan_send handshake MSG_HELLO without timeout blocking"`:
    - **Vulnerable sibling (higher impact, `guest -> dom0`):** `qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_agent_handshake:317-364` (score 0.9365 / 0.7407) — called by `handshake_and_go:566` right after `qubes_wait_for_vchan_connection_with_timeout` (`qrexec-client.c:406` 10s default, `run_qrexec_to_dom0:538` 5s timeout); uses blocking `read_vchan_all`/`write_vchan_all` with no timeout, allowing a compromised guest to bypass dom0's `qrexec-client -w` timeout (even on `MSG_JUST_EXEC` or `qubes.GetDate`/`qubes.WindowIconUpdater`).
    - **Vulnerable sibling (`guest -> dom0`):** `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_agent_hello:235-284` (score 0.9055 / 0.6703) — called in `init:411` right after `qubes_wait_for_vchan_connection_with_timeout(..., startup_timeout)` (`:396`); calls blocking `libvchan_recv`/`libvchan_send` with no timeout, allowing a compromised guest to stall `qrexec-daemon` startup past `startup_timeout`.
    - Checked and clean (dom0-local Unix sockets between trusted dom0 processes): `daemon/qrexec-daemon-common.c:handle_daemon_handshake:68-107`, `daemon/qrexec-daemon.c:handle_client_hello:717-745`, `send_client_hello:459-477`.

- **Confidence:** `medium` — the missing timeout on blocking `libvchan_send`/`libvchan_recv` is unambiguous in source, but for stdin-consuming services an already-authorized peer can hold connections open post-handshake anyway; the unique impact in `qrexec-agent-data.c` is pre-exec/non-stdin/uninstalled-service pinning and bypassing `connection_timeout`, while the strongest `guest -> dom0` impact resides in the daemon siblings noted above.

---

## LEAD Q43-D-0012-02 | qubes-core-qrexec/agent/qrexec-agent-data.c:319 | handle_new_process child retains parent qrexec-agent FDs, allowing peer RPCs to hang refused qrexec-client-vm calls

- **Trust boundary and call chain:**
  - `cross-qube RPC` (`compromised peer qube -> victim qube`, e.g., compromised TemplateVM -> `sys-net`/`sys-whonix`, or peer AppVM -> headless `vault`/`sys-usb`/AppVM).
  - Victim `agent/qrexec-agent.c:handle_trigger_io:946` accepts `client_fd` from a local `qrexec-client-vm` -> `handle_trigger_client_io:927-935` forwards `MSG_TRIGGER_SERVICE4` (`SOCKET<client_fd>`) to dom0 and intentionally keeps `client_fd` open awaiting `MSG_SERVICE_CONNECT` or `MSG_SERVICE_REFUSED`.
  - While `client_fd` is open (for example during policy evaluation or an `ask` prompt in dom0, or while in `trigger_clients[]`), an incoming `MSG_EXEC_CMDLINE` that bypasses `qrexec-fork-server` enters `agent/qrexec-agent.c:handle_server_exec_request_do:702` -> `agent/qrexec-agent-data.c:handle_new_process:319-341` -> `fork()` (`:326`) -> `handle_new_process_common:202-316`.
  - When dom0 subsequently denies the local call (`MSG_SERVICE_REFUSED`), `agent/qrexec-agent.c:handle_service_refused:725` calls `close(socket_fd)` (without `shutdown()`), or `close_trigger_client:839` calls `close(client->fd)` on `TRIGGER_CLIENT_TIMEOUT`.

- **Attacker control, vulnerable code, and failure mode:**
  - A compromised peer qube permitted to invoke any non-fork-server RPC service on the victim controls when `handle_new_process()` forks inside `qrexec-agent` and how long that forked child stays alive (either by keeping the RPC stream open or stalling `handle_handshake()`).
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:319-341`):
    ```c
    /* Returns PID of data processing process */
    pid_t handle_new_process(int type, int connect_domain, int connect_port,
                             struct qrexec_parsed_command *cmd)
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
                                              cmd, 0);

        exit(exit_code);
    }
    ```
  - When called from `qrexec-agent` (`!qrexec_is_fork_server`, declared in `agent/qrexec-agent.h:41` and never checked), `handle_new_process()` forks the long-lived data-handling child without closing any inherited FDs `>= 3` (`close_range(3, ~0U, 0)` is only called by `fix_fds()` in grandchildren spawned by `do_fork_exec`/`handle_just_exec`/`open_logger`, never in the `handle_new_process` child itself, and socket services like `qubes.UpdatesProxy` never spawn a service grandchild at all).
  - Consequently, the `handle_new_process` child retains open duplicates of `qrexec-agent`'s `trigger_fd`, `ctrl_vchan` (evtchn/gntshr FDs), `connection_info[i].fd`, `trigger_clients[i].fd`, and every in-flight `qrexec-client-vm` `client_fd` open at fork time.
  - Because `handle_service_refused()` (`qrexec-agent.c:725`) and `close_trigger_client()` (`qrexec-agent.c:839`) only call `close()` and never `shutdown()`, Linux does not deliver EOF to `qrexec-client-vm` while the unrelated `handle_new_process` child holds a duplicate FD to the same Unix socket file description. The victim's `qrexec-client-vm` (`qrexec-client-vm.c:286`: `read(trigger_fd, &exec_params, sizeof(exec_params))`) hangs indefinitely instead of exiting with `QREXEC_EXIT_REQUEST_REFUSED` (126), wedging any caller in the victim qube until the peer qube's RPC exits (which a malicious peer can hold open indefinitely). In addition, if `qrexec-agent` restarts, surviving `handle_new_process` children keep the old `ctrl_vchan` FDs and `trigger_fd` alive.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Reachable under default Qubes OS 4.3.2 whenever a peer qube invokes an allowed service that bypasses `qrexec-fork-server`:
    - `qubes.UpdatesProxy` (`@type:TemplateVM -> sys-net` / `sys-whonix`, default `allow` in `90-default.policy:75,79`) ships `skip-service-descriptor=true` and `exit-on-service-eof=true` (`qubes-core-agent-linux/qubes-rpc/qubes.UpdatesProxy.config`), causing `qrexec_cmd_use_fork_server()` (`libqrexec/exec.c:480`) to return `false` so every call forks inside `qrexec-agent`.
    - `qubes.ConnectTCP` (`qubes.ConnectTCP.config`), `qubes.USB` (`force-user='root'`), `nogui:` calls, and all services in headless/minimal qubes without `qrexec-fork-server` likewise fork inside `qrexec-agent`.
  - Requires timing overlap: the victim's `qrexec-client-vm` trigger socket must be open in `qrexec-agent` when the peer initiates the `MSG_EXEC_CMDLINE` (a wide window of seconds to minutes whenever an `ask` policy dialog is displayed, or easily hit by a peer polling/initiating connections).
  - Note: in `qrexec-fork-server` (`qrexec_is_fork_server == true`), the forked child intentionally retains the accepted `fd` from `qrexec-agent` so `qrexec-agent` sees EOF on child exit (`qrexec-fork-server.c:100,154`); only `!qrexec_is_fork_server` (`qrexec-agent`) should close all FDs `>= 3` (and `qrexec-fork-server` only needs to avoid leaking its listening socket `s`).

- **Decisive observation for verification:**
  - Against `qrexec-agent` (using the existing socket test harness `qrexec/tests/socket/agent.py`), open a `qrexec-client-vm` trigger request (so `qrexec-agent` holds `client_fd` awaiting dom0's reply), then send an incoming `MSG_EXEC_CMDLINE` with `nogui:` (or a socket service with `skip-service-descriptor=true`) and keep its data vchan open. Send `MSG_SERVICE_REFUSED` for the pending `SOCKET<client_fd>` from dom0. Before a fix, `qrexec-client-vm`'s `read(trigger_fd, ...)` blocks with no EOF (and `/proc/<child_pid>/fd` shows the inherited socket FD) until the unrelated data child exits; after closing FDs `>= 3` in the child when `!qrexec_is_fork_server`, `qrexec-client-vm` receives EOF immediately and exits with code 126.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** (not previously reported; `QubesOS/qubes-core-qrexec#259` only touches `SIGTERM` unblocking in `handle_new_process`, not FD cleanup).

- **Other tree (`r44`) status:**
  - Present verbatim in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent-data.c:324-345`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_new_process` and `qubesidx.py query --tree r43 "fork child inherits parent socket file descriptors close_range qrexec-agent"`:
    - `qubes-core-qrexec/libqrexec/exec.c:do_fork_exec:249-300` and `fix_fds:222-247` (score 0.6904 / 0.7548): clean — calls `fix_fds()` (`close_range(3, ~0U, 0)`) in the child before `exec_func`.
    - `qubes-core-qrexec/agent/qrexec-fork-server.c:main:107-157` (score 0.6857 / 0.7455): minor sibling — child inherits listening socket `s` (opened with `SOCK_CLOEXEC` by `get_server_socket`, which does not close on `fork()` without `exec()`), while `fd` is intentionally inherited so `qrexec-agent` sees EOF on child exit.
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:handle_execute_service:1281-1315` (checked for parity): child calls `exec` (`qrexec-policy-exec`) or `run_qrexec_to_dom0`/`qrexec_execute_vm` — worth noting `handle_execute_service` forks inside `qrexec-daemon` without closing `clients[fd]` before `run_qrexec_to_dom0` / `qrexec_execute_vm` (same pattern in `qrexec-daemon.c`, outside this chunk).

- **Confidence:** `high` — the FD inheritance across `fork()`, absence of `close_range()` in the `handle_new_process` child, absence of `shutdown()` in `handle_service_refused()` / `close_trigger_client()`, and default bypass of `qrexec-fork-server` by `qubes.UpdatesProxy` are all directly verified in the source code.

---

## LEAD Q43-D-0012-03 | qubes-core-qrexec/agent/qrexec-agent-data.c:369 | handle_data_client exits on vchan connect timeout without libvchan_close, leaking XenStore nodes and stale port keys

- **Trust boundary and call chain:**
  - `cross-qube RPC` (`compromised target peer qube -> victim calling qube`, e.g., when a victim qube invokes `qrexec-client-vm` targeting an untrusted DispVM, AppVM, NetVM, or USBVM via `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.Filecopy`, `qubes.GetImageRGBA`, `qubes.StartApp`, or other services).
  - Victim `agent/qrexec-client-vm.c:main:337,341` -> `agent/qrexec-agent-data.c:handle_data_client:344-377` -> `libvchan_server_init(connect_domain, connect_port, buffer_size, buffer_size)` (`:363-364`, which sets `ctrl->xs_path = "data/vchan/<peer>/<port>"` and creates `/local/domain/<victim>/data/vchan/<peer>/<port>/{ring-ref,event-channel}` in `qubes-core-vchan-xen/vchan/init.c:55-58`) -> `qubes_wait_for_vchan_connection_with_timeout(data_vchan, libvchan_fd_for_select(data_vchan), true, connection_timeout)` (`:369-372`).

- **Attacker control, vulnerable code, and failure mode:**
  - A compromised target peer qube controls whether it ever connects to the vchan server created by the calling victim qube (and controls whether its compromised `qrexec-agent` sends `MSG_CONNECTION_TERMINATED` to its dom0 `qrexec-daemon`, which allocates `connect_port` via `daemon/qrexec-daemon-common.c:190` -> `allocate_vchan_port`).
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent-data.c:363-377`):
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
  - When the peer does not connect within `connection_timeout` (120s), `qubes_wait_for_vchan_connection_with_timeout()` (`libqrexec/vchan_timeout.c:41-48`) returns `-1` without calling `libvchan_wait()` (which only runs when `POLLIN` fires at `:55`). `handle_data_client()` then calls `exit(1)` directly at `:372` **without calling `libvchan_close(data_vchan)`** (in contrast to `daemon/qrexec-client.c:409` and `daemon/qrexec-daemon-common.c:541`, which both call `libvchan_close(data_vchan)` on timeout).
  - Because `libvchan_close()` (`qubes-core-vchan-xen/vchan/io.c:224-235`) is the sole path that executes `xs_rm(xs, 0, ctrl->xs_path)` when no client ever connected, exiting without it permanently leaves `/local/domain/<victim>/data/vchan/<peer>/<port>`, `.../ring-ref`, and `.../event-channel` in XenStore until the victim qube shuts down:
    1. **XenStore quota leak:** Each distinct timed-out port permanently leaks 3 XenStore nodes in the victim qube's XenStore tree (plus the parent `data/vchan/<peer>` directory). A compromised peer withholding `MSG_CONNECTION_TERMINATED` forces its `qrexec-daemon` to hand out up to 128 distinct parity ports, permanently leaking up to 384 XenStore entries per compromised peer against Xen's default 1000-entry per-domain `xenstored` quota (hitting quota causes future vchan/qrexec operations in the victim qube to fail with `Data vchan connection failed`).
    2. **Stale-key race breaking future calls on port reuse:** Once a timed-out port is released and reused for a later call between the same two qubes, the stale `ring-ref` and `event-channel` keys still exist in XenStore. If the target's `libvchan_client_init_async_finish()` (`qubes-core-vchan-xen/vchan/init.c:208-235`) reads `/local/domain/<victim>/data/vchan/<peer>/<port>/event-channel` before the victim's new `qrexec-client-vm` calls `libvchan_server_init()` to overwrite it, the target sees the stale non-empty entry immediately, closes `ctrl->xs`, attempts `libxenvchan_client_init()` with the dead grant ref/event channel, and fails immediately — causing the new healthy call to time out for another 120s and re-leak the same stale XenStore entry.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Reachable under default Qubes OS 4.3.2 whenever a victim qube initiates `qrexec-client-vm` calls to a peer qube that ignores or delays vchan connection past 120s (e.g., `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.Filecopy`, `qubes.GetImageRGBA`, or any repeated service call). Exhausting the full 1000-entry XenStore quota in a single victim requires multiple compromised peers (e.g., 3 peers x 128 ports = 1152 entries) or other XenStore usage in the victim, while the stale-key port-reuse breakage occurs after a single timeout.
  - Default `xenstored` per-domain entry quota (1000) is the standard Xen default; exact runtime quota value on Qubes 4.3.2 was not queried live in this source-only audit.

- **Decisive observation for verification:**
  - Trigger a `qrexec-client-vm` call from a victim qube to a peer qube on a live Xen vchan where the peer accepts `MSG_EXEC_CMDLINE` (or ignores it) without connecting to the data vchan, and wait for the 120s timeout (`Data vchan connection failed`, exit 1). Inspect `xenstore-ls /local/domain/<victim>/data/vchan/<peer>` immediately after `qrexec-client-vm` exits: before a fix, `<port>/ring-ref` and `<port>/event-channel` remain present in XenStore (and a subsequent call reusing `<port>` where the target races ahead of `libvchan_server_init` fails immediately); after adding `libvchan_close(data_vchan)` before `exit(1)` on lines 372 and 376, the `<port>` XenStore node is removed cleanly on timeout.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **new** for `agent/qrexec-agent-data.c`. An equivalent fix was applied years earlier to `daemon/qrexec-client.c:409` (`debian/changelog:1016`: `qrexec-client: close vchan before exiting`) and `daemon/qrexec-daemon-common.c:541`, but was never applied to `agent/qrexec-agent-data.c:handle_data_client`. (`QubesOS/qubes-core-qrexec#257` only touched `--buffer-size` fallback at line 366.)

- **Other tree (`r44`) status:**
  - Present verbatim in `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent-data.c:367-381`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/agent/qrexec-agent-data.c:handle_data_client` and `qubesidx.py query --tree r43 "qubes_wait_for_vchan_connection_with_timeout exit without libvchan_close server"`, plus grep of all `libvchan_server_init` and `qubes_wait_for_vchan_connection_with_timeout` callers across `r43`:
    - `qubes-core-qrexec/daemon/qrexec-client.c:398-411`: clean — explicitly calls `libvchan_close(data_vchan)` on timeout (`:409`).
    - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:538-542`: clean — explicitly calls `libvchan_close(data_vchan)` on timeout (`:541`).
    - `qubes-core-qrexec/agent/qrexec-agent-data.c:handle_new_process_common:230-238`: omits `libvchan_close(data_vchan)` on error, but is a vchan client (no server XenStore nodes created).
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:395-413`: omits `libvchan_close(vchan)` on timeout (`:401`), but is a vchan client (no server XenStore nodes created).
    - `qubes-core-qrexec/agent/qrexec-agent.c:411-415`: `ctrl_vchan` server (`handle_handshake` fails -> `exit(1)` without `libvchan_close`, leaving `data/vchan/0/512` if dom0 handshake fails, though dom0 is trusted and `qrexec-agent` only reconnects to port 512 on restart).
    - `qubes-core-qubesdb/daemon/db-daemon.c:729`: persistent server loop calling `libvchan_wait`, not a timed-out one-shot exit.

- **Confidence:** `high` — directly verified across `agent/qrexec-agent-data.c:363-373`, `libqrexec/vchan_timeout.c:41-56`, `qubes-core-vchan-xen/vchan/init.c:55,208-235`, and `qubes-core-vchan-xen/vchan/io.c:218-235`, and confirmed by the existing fix in `daemon/qrexec-client.c:409`.
