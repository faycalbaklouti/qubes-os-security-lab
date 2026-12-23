# Bug-Class Sweep Checklist: Chunk Q43-D-0014

Target: `qubes-core-qrexec/agent/qrexec-agent.c:885-1145` (tree `r43`, 261 lines, 5 functions: `handle_trigger_client_io`, `handle_trigger_io`, `handle_terminated_fork_client`, `usage`, `main`; plus `longopts` at lines 990-996).

## a. C Memory & Integer Safety
- **`handle_trigger_client_io` (`qrexec-agent.c:886-932`)**:
  - Header length validation (`896-900`): `client->hdr.type != MSG_TRIGGER_SERVICE4 || client->hdr.len <= sizeof(*client->params) || client->hdr.len > sizeof(*client->params) + MAX_SERVICE_NAME_LEN`. `sizeof(struct trigger_service_params4) == 160` (`64 + 64 + 32`, all `char` arrays, zero padding), `MAX_SERVICE_NAME_LEN == 65000`, so `161 <= hdr.len <= 65160` with no integer overflow or zero-byte allocation.
  - Allocation & incremental read (`904-913`): `malloc(client->hdr.len)` is NULL-checked; `read_trigger_client` (`864-884`) bounds offset by `*received < size` and handles partial reads, `EINTR`, `EAGAIN`/`EWOULDBLOCK`, EOF, and errors cleanly.
  - `snprintf` (`915-918`): `sizeof(client->params->request_id) == 32`, `"SOCKET%d"` maxes at 17 chars + NUL (`18 <= 32`); `res < 0 || res >= 32` checked with `abort()`. Note: trailing bytes in `request_id.ident` after the NUL are not zeroed (`memset` absent), so a raw local client can leave non-NUL trailing bytes that dom0 `qrexec-daemon.c:1417` (`validate_request_id`) cleanly refuses with `MSG_SERVICE_REFUSED`; no memory corruption or `qrexec-agent` memory leak (bytes originate from the client itself).
  - Uninitialized struct padding across vchan (`919-922`): `struct msg_header` (`uint32_t type, len`) and `struct trigger_service_params4` (char arrays only) have zero padding bytes and are fully populated before sending.
  - Free / UAF / double-free (`924-931`): `free(client->params)` followed by `*client = (struct trigger_client) { .fd = -1 };` resets `params = NULL`, `hdr_received = 0`, `params_received = 0`. On error, `close_trigger_client` (`836-841`) safely closes `fd`, calls `free(client->params)`, and resets to `{ .fd = -1 }`.
- **`handle_trigger_io` (`qrexec-agent.c:934-977`)**:
  - Slot scan & eviction (`947-966`): `MAX_FDS = 256 >= 1`; oldest-timestamp comparison on `CLOCK_MONOTONIC` (`tv_sec`, `tv_nsec`) is sound; `close_trigger_client(slot)` frees `params` and closes old `fd`.
  - Designated initializer (`973-976`): zeroes `hdr`, `hdr_received`, `params`, `params_received`.
- **`handle_terminated_fork_client` (`qrexec-agent.c:979-988`)**:
  - `id` guaranteed `0 <= id < MAX_FDS` by `main` (`1104-1114`). Fixed 2-byte stack buffer `buf[2]` read safely (`981-983`). Format `%zd` matches `ssize_t` (`985`; minor non-security quirk: `PERROR` logs stale `errno` when `ret > 0`).
  - `release_connection` -> `terminate_connection` (`771-791`) sends a 16-byte initialized `struct { msg_header; exec_params; }` with zero padding and sets `connection_info[id].pid = 0`.
- **`usage` (`qrexec-agent.c:998-1010`)**:
  - Literal format strings with `%s` for `argv0` and compile-time paths; no format-string or memory bugs.
- **`main` (`qrexec-agent.c:1012-1145`)**:
  - `fds[2 * MAX_FDS + 2]` (`1055`): exact upper bound for `fds[0]` (`ctrl_vchan`), `fds[1]` (`trigger_fd`), up to `MAX_FDS` `connection_info` entries, and up to `MAX_FDS` `trigger_clients` entries.
  - `fds_checked` bounds checks & assertions (`1106-1132`): `connection_info` and `trigger_clients` entries at indices `> i` are not mutated between `fds[]` population (`1072-1080`) and dispatch (`1104-1130`), preserving `fds_checked == nfds`.
  - Non-security CLI quirks (`1025, 1028`): `strdup(optarg)` return values are unchecked for `NULL`, and `-s ""` does not set `fork_server_path = NULL` contrary to `usage()` line 1007; only trusted root/systemd passes argv (`qubes-qrexec-agent.service` passes no options).

## b. Shared Memory & Double-Fetch
- `ctrl_vchan` (`qrexec-agent.c:409, 919-922, 1056, 1069, 1083, 1135, 1142`) is shared with dom0 (`qrexec-daemon`), which is more trusted than the guest under the Qubes OS threat model.
- No peer-qube shared memory (`data_vchan`) is mapped or read in lines 885-1145 (`data_vchan` is handled in `qrexec-agent-data.c`).
- Local trigger requests are read into private heap memory (`client->params`) before validation and forwarding.

## c. Path, Filename & Filesystem Safety
- `agent_trigger_path` defaults to `QREXEC_AGENT_TRIGGER_PATH` (`/var/run/qubes/qrexec-agent`) and is unlinked on clean `SIGTERM` exit (`1144`).
- `fork_server_path` defaults to `QREXEC_FORK_SERVER_SOCKET` (`/var/run/qubes/qrexec-server.%s.sock`); `-a`/`-s` overrides are root CLI only (`1024-1032`).
- No attacker-controlled paths, symlinks, or temp files are handled in lines 885-1145.

## d. Protocol Framing & Escaping
- `handle_trigger_client_io` (`896-900, 915-922`) validates `MSG_TRIGGER_SERVICE4` and length bounds, overwrites `request_id.ident` with `"SOCKET%d"`, and forwards to dom0 (`qrexec-daemon.c:1372-1591`), which treats all `ctrl_vchan` input as untrusted and validates `hdr`, `source_domain`, `target_domain`, `request_id`, and `service_name`.
- Known protocol ring-size mismatch (duplicate of `QubesOS/qubes-issues#11377`): `handle_trigger_client_io` permits `hdr.len` up to `65160` bytes and chunks via `write_vchan_all`, whereas `ctrl_vchan` has 4096-byte rings (`409`) and `qrexec-daemon.c:1551` calls `libvchan_recv` which returns `-1` for `hdr.len > 4096` (intra-VM self-DoS of the calling qube's `qrexec-daemon`).
- No escaping/shell/XML/regex/desktop-file generation in this chunk.

## e. Command & Option Injection (Shell/C/Python)
- `main` (`1020-1037`) parses trusted root CLI options with `getopt_long(argc, argv, "ha:s:S", longopts, NULL)`.
- No `system()`, `popen()`, shell execution, or untrusted environment-variable handling in lines 885-1145. (`-s` format string passed later to `asprintf` in `try_fork_server:480` is root CLI only.)

## f. Policy, Authorization & State Machine
- `trigger_clients[MAX_FDS]` transitions (`handle_trigger_io:947-976`, `handle_trigger_client_io:889-931`, `expire_trigger_clients:843-860`): clean slot lifecycle; `client->fd` is removed from `trigger_clients[]` before dom0 can reply `MSG_SERVICE_CONNECT` (placing it in `connection_info[]`) or `MSG_SERVICE_REFUSED` (closing it). (Stale `SOCKET<fd>` reuse after an agent restart is a known `qrexec-daemon.c:599-615,1620-1625` issue documented in tracker advisory `25-LOW`.)
- `SIGCHLD` blocking (`1040-1053, 1064-1065, 1083-1086`): `SIGCHLD` is blocked throughout the main loop and unblocked atomically inside `ppoll_vchan` (`selectmask` empty), preventing lost wakeups and `child_exited = 0` races in `reap_children`. (`terminate_requested` at line 88 is `static int` rather than `volatile sig_atomic_t`, minor C11 strictness issue only.)
- **FD inheritance note (non-security / intra-VM)**: `handle_trigger_io:936` accepts `client_fd` via `do_accept` (`unix-server.c:63`) without `FD_CLOEXEC`. Executed RPC services call `fix_fds()` (`libqrexec/exec.c:236`, `close_range(3, ~0U, 0)`), so no service binary inherits `client_fd`. The non-exec forked I/O proxy child (`handle_new_process_common`) and `wait_for_session_maybe` (`qubes.WaitForSession`, running as `root` inside the VM) inherit open sockets briefly, which can delay EOF on a locally refused trigger socket while an unrelated non-fork-server process runs; no cross-boundary privilege or confidentiality impact.
- **Bidirectional control-vchan ordering/deadlock (LEAD Q43-D-0014-01)**: See Section h and `FINDINGS.md`.

## g. Network & Firewall
- Not applicable; chunk deals only with local `AF_UNIX` sockets (`/var/run/qubes/qrexec-agent` and `qrexec-fork-server`) and Xen `ctrl_vchan`.

## h. Error Paths & Resource Exhaustion
- **LEAD Q43-D-0014-01 (`qrexec-agent.c:1069-1136` + `919-922`, `987`)**: `main()` checks `libvchan_buffer_space(ctrl_vchan) > (int)sizeof(struct msg_header)` (8 bytes) only once at line 1069, then invokes up to 256 `handle_terminated_fork_client()` calls (16-byte blocking `libvchan_send` each) and up to 256 `handle_trigger_client_io()` calls (8-byte blocking `libvchan_send` + up to 65160-byte blocking `write_vchan_all` each) without re-checking available ring space, and **before** draining incoming dom0 messages at lines 1135-1136 (`reap_children()` at line 1065 also performs blocking `libvchan_send` before draining `ctrl_vchan`). Coupled with `qrexec-daemon.c:1775-1808` (which also checks `libvchan_buffer_space(vchan) > 8` once before looping blocking `libvchan_send` across clients), simultaneous `> 4096`-byte bursts in both directions permanently deadlock `qrexec-agent` and `qrexec-daemon` for the victim qube. Rated `low` confidence under Qubes OS defaults because `allocate_vchan_port` (`qrexec-daemon.c:506`) caps a single peer qube to 128 ports (`2048 B < 4096 B` of `MSG_CONNECTION_TERMINATED`), requiring concurrent victim outgoing traffic or two opposite-parity peers plus victim outgoing traffic in the same race window.
- **`do_accept` error exit (`qrexec-agent.c:936-938`, `libqrexec/unix-server.c:64-67`)**: `do_accept()` calls `exit(1)` on `accept()` failure (`EMFILE`/`ENFILE`/etc.), making `if (client_fd < 0) return;` dead code. Only reachable by local processes inside the same qube (`trigger_fd`); intra-VM robustness bug only.
- **`trigger_clients` DoS protection (`947-966`, `1067`)**: Bounded to `MAX_FDS = 256` (~16.6 MB worst-case heap), 5-second timeout (`expire_trigger_clients`), and oldest-slot eviction on saturation.
- **Idle wakeup (`1060`)**: Fixed 1-second `ppoll` timeout is a known performance issue (`QubesOS/qubes-core-qrexec#259`), not a security defect.

## i. Historical QSB & Duplicate Check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (2018): qube-name sanitization / policy bypass (`qrexec-daemon.c`, `qrexec-agent.c`) — unrelated to lines 885-1145.
  - `QSB-087` (2022) / `QSB-089` (2023): log sanitization and `qrexec-daemon` service request memory corruption — unrelated to lines 885-1145.
  - `QubesOS/qubes-issues#11377` / `ADV:25-LOW`: `> 4 KiB` service argument causes `qrexec-daemon` `libvchan_recv` failure/exit — overlaps `handle_trigger_client_io:898-899, 919-922` (not re-reported as a new lead).
  - `ADV:25-LOW` (`QubesOS/qubes-issues#11331`, `#11399`, `qrexec-daemon#256`): `qrexec-daemon` pending-slot leak, log overread, and stale policy handler after agent restart — `qrexec-daemon.c`, not in this chunk.
  - `QubesOS/qubes-core-qrexec#259`: idle 1-second wakeup at `qrexec-agent.c:1060` — performance PR, not security.
  - `08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch` (in tracker PR queue): switches `libvchan_recv`/`libvchan_send` to blocking `read_vchan_all`/`write_vchan_all`, which does **not** fix the bidirectional `ctrl_vchan` deadlock in `LEAD Q43-D-0014-01` (and would make simultaneous `> 4 KiB` sends in both directions deadlock directly).
- Checked `r44` (`trees/r44/qubes-core-qrexec/agent/qrexec-agent.c:887-1147`): identical line-for-line to `r43` lines 885-1145.
