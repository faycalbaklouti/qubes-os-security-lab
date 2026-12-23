# Security Audit Findings — Chunk Q44-G-0024 (`qubes-core-qrexec/agent/qrexec-agent.c:1-886`)

## LEAD Q44-G-0024-01 | qubes-core-qrexec/agent/qrexec-agent.c:704 | Unchecked handle_new_process() -1 return permanently leaks connection_info slot and dom0 vchan port

- **Trust boundary & call chain**:
  - Boundary: `cross-qube RPC` (compromised peer qube -> victim AppVM/NetVM/ProxyVM/VaultVM `qrexec-agent` and victim's dom0 `qrexec-daemon`).
  - Call chain: peer qube `qrexec-client-vm` -> peer `qrexec-daemon` -> `qrexec-policy-exec` -> victim dom0 `qrexec-daemon.c:634` (`allocate_vchan_port`) -> victim `ctrl_vchan` `MSG_EXEC_CMDLINE` / `MSG_JUST_EXEC` -> `agent/qrexec-agent.c:1138` (`main`) -> `agent/qrexec-agent.c:748` (`handle_server_cmd`) -> `agent/qrexec-agent.c:650` (`handle_server_exec_request_init`) -> `agent/qrexec-agent.c:704` (`handle_server_exec_request_do`) -> `agent/qrexec-agent-data.c:335-343` (`handle_new_process` `fork()` returns `-1`) -> `agent/qrexec-agent.c:708` (`register_vchan_connection(-1, -1, ...)`).

- **Attacker control, vulnerable code, and defect**:
  - A compromised peer qube permitted by policy to call a qrexec service on a victim qube controls the concurrency and rate of incoming `MSG_EXEC_CMDLINE`/`MSG_JUST_EXEC` requests (forcing `handle_new_process()` whenever the service uses `skip-service-descriptor=true`, `exit-on-client-eof=true`, `exit-on-service-eof=true`, `nogui:`, or when no fork server is running in the victim VM).
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent.c:703-709`):
    ```c
    /* No fork server case */
    child_agent = handle_new_process(type,
            params->connect_domain, params->connect_port,
            cmd, cmdline);

    register_vchan_connection(child_agent, -1,
            params->connect_domain, params->connect_port);
    ```
  - Companion return path (`qubes-core-qrexec/agent/qrexec-agent-data.c:338-343`):
    ```c
    switch (pid=fork()){
        case -1:
            PERROR("fork");
            return -1;
    ```
  - Companion slot allocation (`qubes-core-qrexec/agent/qrexec-agent.c:527-542`):
    ```c
    for (i = 0; i < MAX_FDS; i++) {
        if (connection_info[i].pid == 0) {
            connection_info[i].pid = pid;
            connection_info[i].fd = fd;
            connection_info[i].connect_domain = domain;
            connection_info[i].connect_port = port;
            return;
        }
    }
    ```
  - When `fork()` fails in `handle_new_process()`, `child_agent` is `-1`. `handle_server_exec_request_do()` does not check `child_agent < 0` and registers `{ pid = -1, fd = -1, connect_domain, connect_port }` into `connection_info[i]`. Because `pid` is non-zero, `register_vchan_connection()` treats slot `i` as occupied forever; because `fd == -1`, `main()` (`qrexec-agent.c:1084`) never polls it; and because `waitpid()` only returns `pid > 0`, `reap_children()` (`qrexec-agent.c:813, 830`) can never match `find_connection(-1)`. As a result, every single failed `fork()` (1) permanently leaks one of the `MAX_FDS = 256` slots in `qrexec-agent`'s `connection_info[]` and (2) never sends `MSG_CONNECTION_TERMINATED` to dom0 `qrexec-daemon`, permanently leaking that port in `used_vchan_ports[256]` (`daemon/qrexec-daemon.c:511, 553`), where `release_vchan_port()` is only reachable via `MSG_CONNECTION_TERMINATED`. After transient PID/cgroup/memory pressure causes 256 `fork()` failures (or fewer combined with active connections), qrexec communication to/from the victim VM — including dom0 `qvm-run` and admin RPCs — is permanently wedged until the victim VM is restarted.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a peer qube allowed by policy to call a service on the victim VM that takes the `handle_new_process()` path, plus transient `fork()` failure (`EAGAIN`/`ENOMEM`) in the victim's `qubes-qrexec-agent.service`.
  - Under Qubes OS defaults, `qubes.UpdatesProxy` (`qubes-core-agent-linux/qubes-rpc/qubes.UpdatesProxy.config`: `skip-service-descriptor=true`, allowed from TemplateVMs to `sys-net`/`sys-whonix`) and `qubes.ConnectTCP` (`skip-service-descriptor=true`) both set `cmd->send_service_descriptor = false`, so `qrexec_cmd_use_fork_server()` (`libqrexec/exec.c:477`) returns `false` and forces `handle_new_process()`. `systemd/qubes-qrexec-agent.service` does not set `TasksMax=infinity`, so systemd applies `DefaultTasksMax` (15% of system limit, often a few hundred tasks in 400 MB service VMs).
  - Unverified assumption: exact `TasksMax` value in a default Fedora/Debian `sys-net`/`sys-whonix` VM and whether a single peer's 128 concurrent `qubes.UpdatesProxy` processes (each spawning handler/proxy tasks) suffice to hit `TasksMax` without additional memory/process load in the victim VM.

- **Decisive verification observation**:
  - In a test harness or victim VM with `qubes-qrexec-agent.service` constrained (e.g., low `TasksMax` or injected `fork()` failure returning `-1`), trigger a `MSG_EXEC_CMDLINE` request with `skip-service-descriptor=true` (or no fork server) that fails `fork()`, then lift the `fork()` constraint and observe: (1) `qrexec-agent` never sends `MSG_CONNECTION_TERMINATED` for the allocated `(connect_domain, connect_port)`, (2) the slot in `connection_info[]` remains `{pid = -1, fd = -1}` permanently, and (3) dom0 `qrexec-daemon`'s `used_vchan_ports[]` count monotonically increases by 1 per failed `fork()` until `allocate_vchan_port()` fails with `"Failed to allocate new vchan port, too many clients?"` even with zero active connections. After fixing (`if (child_agent < 0) { terminate_connection(params->connect_domain, params->connect_port); return; }`), no slot or dom0 port is leaked.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW** (no prior QSB, advisory, issue, or PR mentions `handle_new_process()` `-1` return or permanent `connection_info` / `used_vchan_ports` leaks).

- **r43 tree comparison**:
  - Identical vulnerable code exists in `trees/r43/qubes-core-qrexec/agent/qrexec-agent.c` (`diff -u` confirmed lines 703-709 and 527-542 are unchanged except for the extra `cmdline` logging argument added in r44).

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar -k 8 r44:qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_do` and `qubesidx.py query --tree r44 -k 10 "register connection slot leak vchan port fork failure -1"`.
  - Checked hits:
    - `qubes-core-qrexec/agent/qrexec-fork-server.c:89` (`handle_single_command` -> `handle_new_process`): discards return PID and relies on closing `fd` when child exits; if `fork()` fails in `qrexec-fork-server`, `main()` closes `fd` immediately at line 150, so `qrexec-agent` sees EOF and properly calls `release_connection()` -> `terminate_connection()`! Only the direct `qrexec-agent` path has the leak.
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:479, 549, 1317` (`allocate_vchan_port`, `release_vchan_port`, `handle_connection_terminated`): confirms `used_vchan_ports[]` has no timeout or alternate release path outside `MSG_CONNECTION_TERMINATED`.
    - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:226` (`connect_vchan`) and `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1090, 1117`: single-connection vchan clients without a `connection_info` table.

- **Confidence**: `high` — the unchecked `-1` return from `handle_new_process()`, its storage as non-zero `pid = -1` with `fd = -1` in `connection_info[]`, the impossibility of `main()` or `reap_children()` ever freeing that slot, and the resulting permanent `used_vchan_ports[]` leak in dom0 `qrexec-daemon` are all directly proven from source.

---

## LEAD Q44-G-0024-02 | qubes-core-qrexec/agent/qrexec-agent.c:527 | connection_info[MAX_FDS] exhaustion leaks socket FDs and dom0 qrexec-daemon vchan ports

- **Trust boundary & call chain**:
  - Boundary: `cross-qube RPC` (compromised peer qube(s) -> victim VM `qrexec-agent` and victim's dom0 `qrexec-daemon`).
  - Call chain: peer qube(s) -> dom0 `qrexec-daemon` (`allocate_vchan_port` at `daemon/qrexec-daemon.c:634`) -> victim `ctrl_vchan` -> `agent/qrexec-agent.c:748` (`handle_server_cmd`) -> `agent/qrexec-agent.c:650` (`handle_server_exec_request_init`) -> `agent/qrexec-agent.c:685, 697, 708` (`handle_server_exec_request_do`) -> `agent/qrexec-agent.c:527` (`register_vchan_connection`).

- **Attacker control, vulnerable code, and defect**:
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent.c:527-542`):
    ```c
    static void register_vchan_connection(pid_t pid, int fd, int domain, int port)
    {
        int i;

        for (i = 0; i < MAX_FDS; i++) {
            if (connection_info[i].pid == 0) {
                connection_info[i].pid = pid;
                connection_info[i].fd = fd;
                connection_info[i].connect_domain = domain;
                connection_info[i].connect_port = port;
                return;
            }
        }

        LOG(ERROR, "No free slot for child %d (connection to %d:%d)", pid, domain, port);
    }
    ```
  - `qrexec-agent` uses a single fixed-size table `connection_info[MAX_FDS]` (`MAX_FDS = 256`) to track BOTH:
    1. All inbound connections to victim VM `T` (allocated from `qrexec-daemon(T)`'s `used_vchan_ports[256]`: up to 128 odd ports from peers with `domid > T`, 128 even ports from peers with `domid < T`, and all 256 from dom0), AND
    2. All outbound connections from victim VM `T` (`MSG_SERVICE_CONNECT`, where the remote VM's `qrexec-daemon` allocated the port, NOT `qrexec-daemon(T)`), AND
    3. Any permanently leaked `{pid = -1, fd = -1}` slots from LEAD Q44-G-0024-01.
  - Consequently, `qrexec-daemon(T)` can validly dispatch a new inbound request (or `MSG_SERVICE_CONNECT`) when all 256 slots of `connection_info[]` in `qrexec-agent(T)` are already occupied (e.g., whenever `active_inbound + active_outbound + leaked_slots > 256`).
  - When `register_vchan_connection()` finds no free slot, it only logs an error and returns `void`:
    1. If `fd >= 0` (`child_socket` from `try_fork_server` at line 697 or `client_fd` from `MSG_SERVICE_CONNECT` at line 685), `fd` is **never closed** and never polled — a permanent file-descriptor leak in `qrexec-agent`.
    2. For all three caller paths (`MSG_SERVICE_CONNECT`, fork server, direct `handle_new_process`), the connection is never tracked, so `release_connection()` -> `terminate_connection()` (`MSG_CONNECTION_TERMINATED`) is **never sent** to dom0 `qrexec-daemon(T)` when the connection ends, permanently leaking that port in `used_vchan_ports[]` in dom0 `qrexec-daemon(T)`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires total concurrent inbound + outbound (+ leaked) qrexec connections on victim VM `T` to exceed 256. A single peer qube `S` can hold at most 128 concurrent inbound ports on `T` (`allocate_vchan_port` uses `step = 2` for `connect_domain != 0`), so overflowing 256 requires either: (a) two peer qubes (`domid(S1) < domid(T) < domid(S2)`) holding 256 inbound connections while `T` has >= 1 outbound connection, (b) one peer qube while `T` has > 128 outbound/dom0 connections or leaked slots from LEAD-01, or (c) a peer calling an allowed service on `T` that itself initiates outbound qrexec connections (amplifying 1 inbound call into >= 2 `connection_info` slots per call).
  - Unverified assumption: which default Qubes OS service configurations allow `T` to exceed 256 total inbound+outbound connections without hitting LEAD-01 first.

- **Decisive verification observation**:
  - Hold `K >= 1` outbound `MSG_SERVICE_CONNECT` connections open on victim VM `T`, then open `256` inbound qrexec connections to `T` (e.g., 128 from `S1 < T` and 128 from `S2 > T`, or 128 from `S` + `129 - K` from dom0); observe `"No free slot for child ..."` in `qrexec-agent`, an open leaked Unix socket FD in `/proc/$(pidof qrexec-agent)/fd` after all connections close (for fork-server or `MSG_SERVICE_CONNECT`), and `K` ports permanently stuck in `used_vchan_ports[]` in dom0 `qrexec-daemon(T)`.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **NEW** (no prior report covers `register_vchan_connection` slot overflow leaking FDs and dom0 `used_vchan_ports`).

- **r43 tree comparison**:
  - Identical vulnerable code exists in `trees/r43/qubes-core-qrexec/agent/qrexec-agent.c:527-542`.

- **Cross-repo variant check**:
  - Ran `qubesidx.py similar -k 8 r44:qubes-core-qrexec/agent/qrexec-agent.c:register_vchan_connection`.
  - Checked hits:
    - `qubes-core-qrexec/daemon/qrexec-daemon.c:479` (`allocate_vchan_port`): properly returns `0` when all `MAX_CLIENTS` slots are used, and caller (`qrexec-daemon.c:635`) aborts the request cleanly.
    - `qubes-core-qrexec/agent/qrexec-agent.c:775` (`find_connection`): bounded lookup; only returns `-1` for unregistered children, which silently skips `release_connection()` for the overflowed child.

- **Confidence**: `medium` — the FD leak and permanent dom0 `used_vchan_ports` leak on `connection_info[256]` overflow are directly confirmed in source, with `medium` confidence on real-world exploitability alone because reaching >256 simultaneous connections without LEAD-01 requires two peer qubes (`S1 < T < S2`) plus outbound activity, or a service that fans out outbound qrexec calls.

---

## LEAD Q44-G-0024-03 | qubes-core-qrexec/agent/qrexec-agent.c:606 | Single-shot libvchan_recv on 4096-byte ctrl_vchan ring exits qrexec-agent on >4 KB exec requests

- **Trust boundary & call chain**:
  - Boundary: `cross-qube RPC` (compromised peer qube -> victim VM `qrexec-agent`, and `guest -> dom0` via companion `qrexec-daemon.c`).
  - Call chain: peer qube triggers an allowed wildcard-argument service (`qubes.Service+<4500-byte-arg>`) -> dom0 `qrexec-daemon` forwards `MSG_EXEC_CMDLINE`/`MSG_JUST_EXEC` (`hdr->len > 4096`, up to `MAX_SERVICE_NAME_LEN = 65000`) -> victim `agent/qrexec-agent.c:1138` (`main`) -> `agent/qrexec-agent.c:748` (`handle_server_cmd`) -> `agent/qrexec-agent.c:606` (`handle_server_exec_request_init`) -> `qubes-core-vchan-xen/vchan/io.c:302` (`libvchan_recv`) -> `libxenvchan_recv` returns `-1` -> `handle_vchan_error("read exec params")` -> `exit(1)`.

- **Attacker control, vulnerable code, and defect**:
  - `init()` (`qubes-core-qrexec/agent/qrexec-agent.c:411`) creates `ctrl_vchan` with 4096-byte rings:
    ```c
    ctrl_vchan = libvchan_server_init(0, VCHAN_BASE_PORT, 4096, 4096);
    ```
  - `handle_server_exec_request_init()` (`qubes-core-qrexec/agent/qrexec-agent.c:600-608`) reads the entire `exec_params` payload (up to `MAX_QREXEC_CMD_LEN = 65535` / `MAX_SERVICE_NAME_LEN = 65000`) in one `libvchan_recv()` call instead of chunked `read_vchan_all()`:
    ```c
    if (hdr->len <= sizeof(*params) || hdr->len > (uint32_t)INT_MAX)
        handle_vchan_error("buffer size validation");
    size_t buf_len = hdr->len - sizeof(*params);
    params = malloc(hdr->len);
    if (params == NULL)
        handle_vchan_error("buffer alloc");
    if (libvchan_recv(ctrl_vchan, params, hdr->len) != (int)hdr->len)
        handle_vchan_error("read exec params");
    ```
  - In `qubes-core-vchan-xen/vchan/io.c:308-317`, `libvchan_recv()` only waits for `size` bytes when `size <= (1U << xenvchan->read.order)` (`4096`), and `libxenvchan_recv()` rejects any single read larger than the ring buffer with `-1`. `qrexec-agent` then calls `handle_vchan_error("read exec params")` and terminates (`exit(1)`), breaking all qrexec connectivity for the victim VM until `qrexec-agent` is restarted (note: `qubes-qrexec-agent.service` has no `Restart=`).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - In the unmodified `r44` tree, `qrexec-daemon.c:1501, 1546` (on the source VM's daemon) and `qrexec-daemon.c:681` (on the victim VM's daemon) also use single-shot `libvchan_recv`/`libvchan_send`, so on a peer-qube-initiated call with a >4 KB argument, the source VM's `qrexec-daemon` exits first before forwarding; if `qrexec-daemon` is fixed to use `read_vchan_all`/`write_vchan_all` (or dom0 sends a >4 KB `qvm-run` / `MSG_EXEC_CMDLINE` via chunked send), `qrexec-agent.c:606` still terminates the victim VM's `qrexec-agent`.
  - Under Qubes OS defaults, `qubes.UpdatesProxy * @type:TemplateVM @default allow` permits arbitrary service arguments up to `MAX_SERVICE_NAME_LEN` (`65000`).

- **Decisive verification observation**:
  - Send a `MSG_EXEC_CMDLINE` with `hdr->len = 4500` over the 4096-byte `ctrl_vchan` ring (via chunked `write_vchan_all` from daemon side); observe `libvchan_recv` returning `-1` and `qrexec-agent` logging `Error while vchan read exec params, exiting` and exiting with status `1`. After replacing `libvchan_recv` with `read_vchan_all`, the 4500-byte message is received cleanly.

- **Duplicate check**:
  - **ALREADY REPORTED / KNOWN**: recorded in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md:197` and `/srv/lanes/qubeswave/ref/tracker/audit/phase1/qrexec.md:142` (referencing `daemon/qrexec-daemon.c:681, 1501, 1546` and `agent/qrexec-agent.c:411, 606`), and still unfixed in `trees/r44`.

- **r43 tree comparison**:
  - Identical vulnerable code exists in `trees/r43/qubes-core-qrexec/agent/qrexec-agent.c:411, 606`.

- **Cross-repo variant check**:
  - Checked `qubesidx.py similar` hits and `daemon/qrexec-daemon.c`:
    - `daemon/qrexec-daemon.c:681` (`libvchan_send` for `MSG_EXEC_CMDLINE`/`MSG_JUST_EXEC` payload) — same bug on daemon send side.
    - `daemon/qrexec-daemon.c:1501, 1546` (`libvchan_recv` for `MSG_TRIGGER_SERVICE3`/`4`) — same bug on daemon receive side (whereas `agent/qrexec-agent.c:921` already properly uses `write_vchan_all`!).

- **Confidence**: `high` — directly confirmed by `agent/qrexec-agent.c:411, 606` and `qubes-core-vchan-xen/vchan/io.c:308-317`, though already tracked in `ref/tracker` (and currently masked for peer->victim calls by the sibling bug in `qrexec-daemon.c:1546, 681`).
