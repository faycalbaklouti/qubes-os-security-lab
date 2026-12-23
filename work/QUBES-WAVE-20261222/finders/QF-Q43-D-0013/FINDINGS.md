# Security Audit Findings: Q43-D-0013

Chunk: `qubes-core-qrexec/agent/qrexec-agent.c:1-884` (`r43`).

## LEAD Q43-D-0013-01 | qubes-core-qrexec/agent/qrexec-agent.c:606 | Unchunked libvchan_recv on 4096-byte ctrl_vchan lets a peer qube permanently terminate a target qube's qrexec-agent

- **Trust boundary & call chain:**
  - Boundary: `compromised peer qube -> target AppVM / ServiceVM (sys-net, sys-whonix, VaultVM, DispVM, GuiVM)` (`cross-qube RPC`, plus `guest -> dom0` against target's dom0 `qrexec-daemon`).
  - Call chain:
    1. Attacker qube `A` restarts its own control vchan server on port `VCHAN_BASE_PORT` (`512`) with ring order `16` (64 KiB, accepted in `[10, 20]` by Xen `libxenvchan_client_init` -> `init_gnt_cli`); `A`'s dom0 `qrexec-daemon` reconnects via `handle_agent_restart` (`daemon/qrexec-daemon.c:1647` -> `libvchan_client_init` -> `qubes-core-vchan-xen/vchan/init.c:235`).
    2. `A` sends `MSG_TRIGGER_SERVICE4` with a `4100..4500`-byte service argument targeting victim qube `B`; `A`'s `qrexec-daemon` reads it successfully at `handle_message_from_agent` (`daemon/qrexec-daemon.c:1552`) because `A`'s ring is 64 KiB, passes policy evaluation (`qrexec_policy_daemon.py:89` asyncio 64 KiB line limit; `qrexec/policy/parser.py:136` `validate_service_and_argument` has no length cap), and forwards `MSG_EXEC_CMDLINE` via `handle_execute_service_child` (`daemon/qrexec-daemon.c:1265`) -> `qrexec_execute_vm` (`daemon/qrexec-daemon-common.c:195`) to `B`'s dom0 `qrexec-daemon`.
    3. `B`'s dom0 `qrexec-daemon` (`handle_cmdline_body_from_client`, `daemon/qrexec-daemon.c:668-683`) writes the 8-byte `hdr` (with `hdr->len > 4096`) and payload to `B`'s standard 4096-byte `ctrl_vchan`.
    4. Victim qube `B`'s `qrexec-agent` runs `main` (`agent/qrexec-agent.c:1136`) -> `handle_server_cmd` (`agent/qrexec-agent.c:748`) -> `handle_server_exec_request_init` (`agent/qrexec-agent.c:606`) -> `handle_vchan_error` (`agent/qrexec-agent.c:365`) -> `exit(1)`.

- **Attacker control, vulnerable code, and failure mode:**
  - The compromised peer qube controls (a) its own `ctrl_vchan` Xen vchan server ring order (up to `2^20 = 1 MiB`) and (b) the service argument `+arg` (up to `MAX_SERVICE_NAME_LEN = 65000` bytes) for any service allowed by a wildcard `*` argument rule.
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent.c:411` and `596-608`):
    ```c
    /* init(), line 411 */
    ctrl_vchan = libvchan_server_init(0, VCHAN_BASE_PORT, 4096, 4096);

    /* handle_server_exec_request_init(), lines 596-608 */
    static void handle_server_exec_request_init(struct msg_header *hdr)
    {
        struct qrexec_parsed_command *cmd;
        struct exec_params *params;
        if (hdr->len <= sizeof(*params) || hdr->len > (uint32_t)INT_MAX)
            handle_vchan_error("buffer size validation");
        size_t buf_len = hdr->len - sizeof(*params);
        params = malloc(hdr->len);
        if (params == NULL)
            handle_vchan_error("buffer alloc");
        if (libvchan_recv(ctrl_vchan, params, hdr->len) != (int)hdr->len)
            handle_vchan_error("read exec params");
        params->cmdline[buf_len - 1] = 0;
    ```
  - On `libvchan-xen`, `libvchan_recv` -> `libxenvchan_recv` fails immediately with `-1` whenever `size > rd_ring_size(ctrl)` (`4096` bytes).
  - For `hdr->len` in `[4097, 4096 + 8 + strlen(default_user)]` (e.g., `4097..4108` with `default_user = "user"`) under `use_default_user = 1` (the default for policy rules without `user=`), `B`'s `qrexec-daemon` splits the send into 3 `libvchan_send()` calls each `<= 4096` bytes (`daemon/qrexec-daemon.c:672-679`), while `B`'s `qrexec-agent` attempts a single `libvchan_recv(..., hdr->len > 4096)` at `qrexec-agent.c:606`, immediately fails, and calls `exit(1)`. For `hdr->len > 4108` (e.g., 4500 bytes), `B`'s `qrexec-daemon` sends the 8-byte header first (`668`) and then fails `libvchan_send` -> `exit(1)`, killing BOTH `B`'s dom0 `qrexec-daemon` and `B`'s `qrexec-agent`.
  - Because `systemd/qubes-qrexec-agent.service` has no `Restart=` directive, `qrexec-agent` in target qube `B` does not restart, permanently breaking all qrexec functionality (`qvm-run`, `qvm-shutdown`, `qvm-copy`, backups, updates, RPC services) for `B` until `B` is killed and restarted.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Attacker controls a qube `A` that has an `allow` (or user-approved `ask`) policy rule with wildcard argument `*` targeting victim qube `B`. Under default `qubes-core-admin/qubes-rpc-policy/90-default.policy`, this holds with zero user interaction for:
    - any compromised `TemplateVM` targeting `sys-net` (`qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net`);
    - any compromised `@tag:whonix-updatevm` targeting `sys-whonix` (`qubes.UpdatesProxy * @tag:whonix-updatevm @default allow target=sys-whonix`);
    - any compromised qube with a standard wildcard allow rule (e.g., split-gpg2 `qubes.Gpg2 *` targeting `vault`), or any `@anyvm` rule approved by the user (`qubes.Filecopy *`, `qubes.OpenURL *`, `qubes.OpenInVM *`, `qubes.StartApp *`).
  - Assumption not yet runtime-tested here (source review only): live Xen `libxenvchan_client_init` reconnection of `A`'s `qrexec-daemon` to `A`'s enlarged 64 KiB server ring (verified in source via `daemon/qrexec-daemon.c:1647`, `qubes-core-vchan-xen/vchan/init.c:235`, and `EXP-U21` / `XF44-0246` `init_gnt_cli` ring order check `[10, 20]`), and exact behavior on stock R4.3.2 when `hdr->len = 4100` vs `4500`.

- **Decisive verification observation:**
  - On stock Qubes OS 4.3.2 (unmodified dom0 and target qube `B` with 4096-byte `ctrl_vchan`), reconnect attacker qube `A`'s `ctrl_vchan` with 64 KiB rings, send a policy-allowed cross-qube RPC to `B` with a ~4,100-byte and a ~4,500-byte `+arg`, and check (1) `A`'s dom0 `qrexec-daemon` stays alive and delivers the request through policy, (2) `B`'s `qrexec-agent` logs `Error while vchan read exec params, exiting` and exits (and for 4,500 bytes, `B`'s dom0 `qrexec-daemon` logs `Error while vchan send buf, exiting` and exits), and (3) subsequent `qvm-run -p B true` from dom0 fails permanently until `B` is restarted. After switching `agent/qrexec-agent.c:606` to `read_vchan_all()` (and the four daemon sites to `read_vchan_all()`/`write_vchan_all()`, or rejecting/capping requests cleanly without killing target daemons/agents), `B`'s `qrexec-agent` and `qrexec-daemon` stay up and `qvm-run -p B true` succeeds.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Partially reported / new security escalation.** `QubesOS/qubes-issues#11377` and closed `QubesOS/qubes-core-qrexec#261` already identified the unchunked `libvchan_recv` call at `agent/qrexec-agent.c:606` (and the four `daemon/qrexec-daemon.c` calls), but classified the bug as `[bug:low]` caller self-DoS only and withdrew `#261` on the assumption that on stock R4.3 "the caller's daemon exits instead, and the target is never reached." The compromised-caller enlarged-server-ring path showing **cross-qube persistent DoS against victim qubes (`sys-net`, `sys-whonix`, `vault`, etc.) on unmodified stock R4.3 and R4.4** is **new** and not recorded in `history.tsv` or `ref/tracker/`.

- **`r44` parity:**
  - **Present identically in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:606` still calls `libvchan_recv(ctrl_vchan, params, hdr->len)` (and `r44` `daemon/qrexec-daemon.c:677,681,1501,1546` still use unchunked `libvchan_send`/`libvchan_recv`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r43:qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_init:596`:
    - `daemon/qrexec-daemon.c:handle_cmdline_body_from_client` (`560-690`): **same variant** — lines `677` and `681` use unchunked `libvchan_send` for variable-length cmdlines up to 65535 bytes.
    - `daemon/qrexec-daemon.c:handle_message_from_agent` (`1452-1596`): **same variant** — lines `1506` and `1552` use unchunked `libvchan_recv` for `MSG_TRIGGER_SERVICE3`/`4` up to `160 + 65000` bytes.
    - `agent/qrexec-agent.c:handle_service_refused` (`714-731`) and `handle_server_cmd` (`733-758`): fixed 32-byte and 8-byte reads, clean for ring size.
    - `agent/qrexec-fork-server.c:handle_single_command` (`69-105`): uses `read_all()` over Unix stream socket, clean.
  - `qubesidx.py query --tree all -k 10 "libvchan_recv variable length payload exceeds ring buffer"` plus grep of all `libvchan_recv` sites in `r43`:
    - `qubes-gui-daemon/gui-common/txrx-vchan.c:read_data` (`94-108`) & `xside.c:discard_vchan_data` (`1240-1245`): loops with `libvchan_read()`, clean.
    - `qubes-core-qubesdb/daemon/db-cmds.c:248,673`: `QDB_MAX_DATA` is bounded to `3072` bytes (`include/qubesdb.h:93`) against the 4096-byte ring (`db-daemon.c:729`), clean.
    - `qubes-core-qrexec/libqrexec/remote.c:64` & `agent/qrexec-agent-data.c:113,123`: fixed 8-byte header / 4-byte `peer_info` reads, clean.

- **Confidence:** `high` — every step of the cross-qube chain is verified directly in the `r43` and `r44` source trees (`qrexec-agent.c:411,606`, `qrexec-daemon.c:668-683,1265,1552,1647`, `qubes-core-vchan-xen/vchan/init.c:235`, `parser.py:136`, `90-default.policy`, `qubes-qrexec-agent.service`), and the target-side fatal exit on `> 4 KiB` delivery was already observed live during `#261-v3`'s mixed-version test.

---

## LEAD Q43-D-0013-02 | qubes-core-qrexec/agent/qrexec-agent.c:706 | Unchecked handle_new_process failure registers (pid=-1, fd=-1), permanently leaking agent slots and dom0 qrexec-daemon vchan ports

- **Trust boundary & call chain:**
  - Boundary: `compromised peer qube -> target AppVM / ServiceVM (e.g., headless 400 MiB sys-net / sys-whonix / vault) & target's dom0 qrexec-daemon` (`cross-qube RPC`).
  - Call chain:
    1. Attacker qube `A` opens concurrent allowed cross-qube RPC connections to target qube `B` (for services not using `qrexec-fork-server`, or any service in a headless ServiceVM like `sys-net`/`sys-whonix`/`vault` where no fork server runs).
    2. `B`'s `qrexec-agent` receives `MSG_EXEC_CMDLINE` / `MSG_JUST_EXEC`: `main` (`1136`) -> `handle_server_cmd` (`748`) -> `handle_server_exec_request_init` (`650`) -> `handle_server_exec_request_do` (`701-707`) -> `handle_new_process` (`qrexec-agent-data.c:295`) -> `register_vchan_connection` (`agent/qrexec-agent.c:527`).

- **Attacker control, vulnerable code, and failure mode:**
  - The attacker controls the concurrency and duration of allowed cross-qube RPC calls to `B` (up to 128 concurrent connections per peer qube via `allocate_vchan_port`, each spawning `child_agent`, `do_exec` PAM parent, and the service child, ~3 processes per connection). Under memory or `RLIMIT_NPROC`/`pids.max` pressure in a small ServiceVM (e.g., default 400 MiB `sys-net` or `sys-whonix`), `fork()` in `handle_new_process()` (`qrexec-agent-data.c:297`) returns `-1`.
  - Vulnerable code (`qubes-core-qrexec/agent/qrexec-agent.c:700-708`):
    ```c
    /* No fork server case */
    child_agent = handle_new_process(type,
            params->connect_domain, params->connect_port,
            cmd);

    register_vchan_connection(child_agent, -1,
            params->connect_domain, params->connect_port);
    return;
    ```
  - Because `child_agent < 0` is never checked, `register_vchan_connection(-1, -1, domain, port)` writes `{ .pid = -1, .fd = -1, .connect_domain = domain, .connect_port = port }` into `connection_info[i]`.
  - This zombie entry can **never** be cleaned up:
    - `main()` (`1074,1106`) skips it because `connection_info[i].fd == -1`;
    - `reap_children()` (`811,828`) loops `while ((pid = waitpid(-1, &status, WNOHANG)) > 0)`, so `find_connection(pid)` never matches `pid == -1`;
    - `register_vchan_connection()` (`532`) checks `connection_info[i].pid == 0`, so slot `i` is never reused.
  - Consequently, `release_connection()` / `terminate_connection()` is never called and `MSG_CONNECTION_TERMINATED` is never sent to `B`'s dom0 `qrexec-daemon`. Both the `connection_info[i]` slot in `B`'s `qrexec-agent` AND the `used_vchan_ports[port - 513]` slot in `B`'s dom0 `qrexec-daemon` (`daemon/qrexec-daemon.c:510,552`) remain leaked **permanently** even after the attacker closes all connections and memory pressure subsides. Repeated triggers permanently exhaust `B`'s dom0 `used_vchan_ports` (blocking future qrexec calls to `B`, including from dom0), and for DispVM targets leave `qrexec_execute_vm`'s `wait_connection_fd` poll (`daemon/qrexec-daemon-common.c:218`) hung indefinitely.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Attacker qube `A` must have a policy-allowed service on target `B` that reaches `handle_new_process` (true by default for any service on headless `sys-net`/`sys-whonix`, e.g., `qubes.UpdatesProxy` from a `TemplateVM` / `@tag:whonix-updatevm`, or any service with `nogui:` / `exit-on-*-eof` / `skip-service-descriptor` / non-running fork server), AND `fork()` in `B`'s `qrexec-agent` must fail (e.g., via concurrent RPC burst exhausting memory or PIDs in a low-RAM service qube).
  - Unverified assumption: whether 128 concurrent `qubes.UpdatesProxy` connections alone exhaust RAM/PIDs in a default 400 MiB `sys-net` without additional local memory usage (depends on service process memory footprint and systemd `TasksMax`).

- **Decisive verification observation:**
  - Trigger `fork()` failure in `handle_new_process()` (e.g., via `TasksMax` / `RLIMIT_NPROC` or memory pressure in a throwaway target qube receiving concurrent RPCs) and observe: (1) `qrexec-agent` logs `fork: Resource temporarily unavailable` (or `Cannot allocate memory`), (2) `qrexec-agent` does NOT send `MSG_CONNECTION_TERMINATED` for the allocated `connect_port`, (3) `connection_info[]` retains a permanent `{pid=-1, fd=-1}` slot, and (4) after all live connections close, `B`'s dom0 `qrexec-daemon` still reports the leaked port as used and eventually logs `Failed to allocate new vchan port, too many clients?` (`daemon/qrexec-daemon.c:636`). With `if (child_agent < 0) { terminate_connection(...); return; }`, the port and slot are freed immediately.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **New.** No mention in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **`r44` parity:**
  - **Present identically in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:704-709` still passes `child_agent` from `handle_new_process(...)` directly to `register_vchan_connection(child_agent, -1, ...)` with no `< 0` check.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r43:qubes-core-qrexec/agent/qrexec-agent.c:handle_server_exec_request_do:655` and `qubesidx.py query --tree all -k 10 "connection_info slot full fork returns -1 leak port"`:
    - `daemon/qrexec-daemon.c:handle_execute_service` (`1281-1318`): checks `case -1:` on `fork()` and exits (`1301-1303`), does not store `-1` in `policy_pending[]`; clean for this pattern.
    - `agent/qrexec-fork-server.c:handle_single_command` (`69-105`): calls `handle_new_process` and immediately closes `fd` (`144`), so on `fork() == -1` EOF is delivered to `qrexec-agent` cleanly; clean.
    - `daemon/qrexec-daemon.c:handle_connection_terminated` (`1321-1340`): validates port bounds before `release_vchan_port`; clean.

- **Confidence:** `medium` — the permanent `{pid=-1, fd=-1}` slot and dom0 vchan port leak on `fork() == -1` is 100% certain in source on both `r43` and `r44`, while triggering `fork()` failure purely from an untrusted peer qube requires exhausting memory or PIDs in the target qube via allowed concurrent RPCs.

---

## LEAD Q43-D-0013-03 | qubes-core-qrexec/agent/qrexec-agent.c:541 | Silent connection_info[MAX_FDS] overflow leaks socket FDs and permanently leaks dom0 qrexec-daemon vchan ports

- **Trust boundary & call chain:**
  - Boundary: `compromised peer qube(s) -> target AppVM / ServiceVM & target's dom0 qrexec-daemon` (`cross-qube RPC`).
  - Call chain:
    1. Target qube `B` has `>= 256` simultaneous qrexec connections tracked in `connection_info[MAX_FDS]` (`MAX_FDS = 256`, `libqrexec/qrexec.h:31`) — combining incoming calls from peers (`B`'s `qrexec-daemon` allocates up to 128 even ports for peers with `domid < B` and 128 odd ports for peers with `domid > B`, totaling 256 in `allocate_vchan_port`, `daemon/qrexec-daemon.c:479-515`), dom0 calls, and `B`'s own outgoing `MSG_SERVICE_CONNECT` calls (whose ports are allocated by the remote daemons, not `B`'s daemon) plus any leaked slots from `LEAD Q43-D-0013-02`.
    2. On connection #257, `B`'s `qrexec-agent` runs `handle_server_cmd` (`748`) -> `handle_server_exec_request_init` (`650`) -> `handle_server_exec_request_do` (`683,695,706`) -> `register_vchan_connection` (`527-542`).

- **Attacker control, vulnerable code, and failure mode:**
  - Compromised peer qube(s) with allowed RPC services on `B` can keep incoming data vchans open indefinitely (holding up to 128 slots per parity, or 256 slots across two peers with `domid < B` and `domid > B`). Because `connection_info[256]` is shared across BOTH incoming connections (`B`'s daemon's 256 ports) AND outgoing `MSG_SERVICE_CONNECT` connections (allocated by other qubes' daemons), total concurrent connections in `B`'s `qrexec-agent` legitimately exceed `MAX_FDS = 256`.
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
  - When no slot is free:
    1. If `fd >= 0` (`try_fork_server` socket or `MSG_SERVICE_CONNECT` `client_fd`), `fd` is **leaked** (never polled in `main`, never closed), eventually hitting `qrexec-agent`'s `RLIMIT_NOFILE` fd limit (1024 by default).
    2. For all three call sites (`MSG_SERVICE_CONNECT`, `try_fork_server`, `handle_new_process`), `release_connection()` / `terminate_connection()` is **never called** when the connection finishes, so `MSG_CONNECTION_TERMINATED` is never sent to `B`'s dom0 `qrexec-daemon`.
    3. `B`'s dom0 `qrexec-daemon` never runs `release_vchan_port()` (`daemon/qrexec-daemon.c:549`), permanently marking that port used in `used_vchan_ports[256]` until `B`'s `qrexec-agent` restarts (and permanently hanging any `vchan_port_notify_client` / DispVM `wait_connection_fd` waiter).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reaching `> 256` active slots in `connection_info[256]` requires either: (a) two compromised peer qubes with `domid < B` and `domid > B` both permitted to call `B` (e.g., two compromised TemplateVMs calling `qubes.UpdatesProxy` on `sys-net`, or two AppVMs calling `vault`) plus `>= 1` outgoing `MSG_SERVICE_CONNECT` or dom0 call on `B`, OR (b) one peer qube holding 128 incoming slots while `B` has `>= 129` outgoing/dom0 connections or leaked `{pid=-1, fd=-1}` slots from `LEAD Q43-D-0013-02`.
  - Unverified assumption: exact `RLIMIT_NOFILE` of `qubes-qrexec-agent.service` in live Qubes 4.3.2 templates (systemd default soft limit 1024).

- **Decisive verification observation:**
  - Establish 256 active connections tracked in `B`'s `qrexec-agent` (e.g., 255 incoming connections from two peer qubes of opposite domid parity plus 1 outgoing `qrexec-client-vm` connection), then open connection #257 to `B` and close it; verify (1) `B`'s `qrexec-agent` logs `No free slot for child ...`, (2) if fork-server or `MSG_SERVICE_CONNECT` was used, the socket FD remains open in `/proc/<pid>/fd`, and (3) `B`'s dom0 `qrexec-daemon` never receives `MSG_CONNECTION_TERMINATED` and keeps the vchan port permanently marked occupied in `used_vchan_ports[]` even after all 257 connections terminate.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **New.** Not reported in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **`r44` parity:**
  - **Present identically in `r44`**: `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:527-542` is byte-identical.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r43:qubes-core-qrexec/agent/qrexec-agent.c:register_vchan_connection:527` and `qubesidx.py query --tree r43 -k 10 "register connection slot full no free slot leak fd pid -1 fork failure MSG_CONNECTION_TERMINATED"`:
    - `daemon/qrexec-daemon.c:allocate_vchan_port` (`479-516`) & `handle_cmdline_body_from_client` (`634-637`): returns `0` on full table and terminates the client cleanly (`goto terminate`), no leak.
    - `daemon/qrexec-daemon.c:handle_execute_service` (`1293-1298`): checks `policy_pending_slot < 0` and sends `MSG_SERVICE_REFUSED` cleanly; clean.
    - `agent/qrexec-agent.c:handle_trigger_io` (`952-966`): evicts oldest incomplete `trigger_clients` entry on full table and calls `close_trigger_client`; clean.

- **Confidence:** `medium` — the FD leak and permanent dom0 `used_vchan_ports` leak on `connection_info[256]` overflow are certain in source on both `r43` and `r44`, though crossing 256 concurrent slots from outside requires either two peers of opposite domid parity or heavy concurrent outgoing/leaked slots in the target qube.
