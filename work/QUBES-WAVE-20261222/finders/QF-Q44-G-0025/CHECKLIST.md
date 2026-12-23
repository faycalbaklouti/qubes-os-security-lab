# Bug-Class Audit Checklist: Q44-G-0025

Target chunk: `qubes-core-qrexec/agent/qrexec-agent.c:887-1147` (`r44`, 261 lines, 5 functions: `handle_trigger_client_io`, `handle_trigger_io`, `handle_terminated_fork_client`, `usage`, `main`; plus static `longopts[]` at lines 992-998).

## a. C memory & integer safety
- **Checked:**
  - `handle_trigger_client_io` (`agent/qrexec-agent.c:888-934`): incremental reads via `read_trigger_client` (`:892`, `:910`), header length bounds (`client->hdr.len <= sizeof(*client->params)` and `client->hdr.len > sizeof(*client->params) + MAX_SERVICE_NAME_LEN`, `:898-905`), `malloc(client->hdr.len)` (`:906-908`), `snprintf` into `client->params->request_id.ident` (`:917-920`), `free(client->params)` and struct reset (`:926-930`), error cleanup via `close_trigger_client` (`:933`).
  - `handle_trigger_io` (`agent/qrexec-agent.c:936-979`): `trigger_clients[MAX_FDS]` indexing (`:950-965`), oldest-slot eviction (`:959-967`), compound-literal initialization (`:975-978`).
  - `handle_terminated_fork_client` (`agent/qrexec-agent.c:981-990`): `read(connection_info[id].fd, buf, sizeof(buf))` (`:985`, 2-byte stack buffer, never treated as string).
  - `usage` (`agent/qrexec-agent.c:1000-1012`): `fprintf` format strings (`:1002-1010`, all string literals).
  - `main` (`agent/qrexec-agent.c:1014-1147`): `struct pollfd fds[2 * MAX_FDS + 2]` sizing (`:1057`), `nfds` increment bounds (`:1063`, `:1074-1082`: max `2 + MAX_FDS + MAX_FDS = 2 * MAX_FDS + 2`), `fds_checked` bounds checks and assertions (`:1094-1134`), `strdup(optarg)` (`:1027`, `:1030`).
- **Found:**
  - No buffer overflow, integer overflow/truncation, format-string bug, UAF, or double-free inside the chunk.
  - Minor non-security observations:
    - `handle_trigger_client_io` (`:917-918`) overwrites `client->params->request_id.ident` with `snprintf(..., "SOCKET%d", client->fd)` without first zeroing the 32-byte `ident` array. A malformed local client placing non-NUL bytes after the formatted length causes dom0 `qrexec-daemon.c:1414` (`validate_request_id`) to refuse the request (`MSG_SERVICE_REFUSED`), closing only that client's own socket.
    - `main` (`:1027`, `:1030`) does not check `strdup(optarg)` for `NULL` (trusted local CLI args at startup; OOM only).
    - `handle_terminated_fork_client` (`:986-987`) logs via `PERROR(...)` even when `ret > 0`, which may print a stale `errno` alongside `%zd`.

## b. Shared memory & double-fetch
- **Checked:**
  - `ctrl_vchan` shared Xen grant ring interactions in `handle_trigger_client_io` (`:921-924`: `libvchan_send`, `write_vchan_all`) and `main` (`:1058`, `:1071`, `:1085`, `:1137-1138`: `libvchan_fd_for_select`, `libvchan_buffer_space`, `ppoll_vchan`, `libvchan_data_ready`, `handle_server_cmd`).
  - `libvchan_buffer_space()` and `libvchan_send()`/`libvchan_write()` in `qubes-core-vchan-xen/vchan/io.c:223-274,454-458`.
- **Found:**
  - The `ctrl_vchan` peer for `qrexec-agent` is dom0 (`qrexec-daemon`, domain 0), which is higher-trust than any non-dom0 qube; guest-side double-fetch against dom0 shared memory does not apply in the untrusted-attacker direction.
  - However, `main` (`:1071`) checks `libvchan_buffer_space(ctrl_vchan) > (int)sizeof(struct msg_header)` once (TOCTOU / insufficient threshold for a multi-message batch of 16-byte to 65,168-byte blocking writes) and calls `reap_children()` (`:1067`) without checking ring space at all, enabling bidirectional ring deadlock (recorded as `LEAD Q44-G-0025-01`).

## c. Path, filename & filesystem safety
- **Checked:**
  - `main` (`:1026-1034`, `:1146`): `agent_trigger_path` (default `QREXEC_AGENT_TRIGGER_PATH` = `/var/run/qubes/qrexec-agent`), `fork_server_path` (default `QREXEC_FORK_SERVER_SOCKET` = `/var/run/qubes/qrexec-server.%s.sock`), and `unlink(agent_trigger_path)` on clean shutdown (`:1146`).
  - `handle_trigger_io` (`:938`) -> `do_accept(trigger_fd)` (`libqrexec/unix-server.c:63-74`).
- **Found:**
  - No path traversal or untrusted filesystem input in this chunk; socket paths are compile-time defaults or trusted root systemd/init CLI options.
  - Minor doc/code discrepancy: `usage` (`:1009`) states `(set empty to disable, use %s as username)` for `--fork-server-socket`, whereas `main` (`:1030`) assigns `strdup("")` (non-NULL) instead of `NULL`; `try_fork_server` (`:475`) tests `if (!fork_server_path)` and then fails safely at `connect()` with `ENOENT`, falling back to `handle_new_process`.

## d. Protocol framing & escaping
- **Checked:**
  - `handle_trigger_client_io` (`:891-924`): `MSG_TRIGGER_SERVICE4` header framing (`struct msg_header`, 8 bytes) and payload (`struct trigger_service_params4` + `service_name[]`, 161..65160 bytes) forwarded to `ctrl_vchan` via `libvchan_send` + `write_vchan_all`.
  - Cross-checked against `daemon/qrexec-daemon.c:1368-1383,1539-1583`.
- **Found:**
  - `handle_trigger_client_io` (`:921-924`) chunks payloads up to `65160` bytes over the 4096-byte `ctrl_vchan` via `write_vchan_all`, whereas dom0 `qrexec-daemon.c:1545` reads with a single `libvchan_recv(vchan, untrusted_params4, hdr.len)` which fails for `len > 4096` and exits the calling qube's own `qrexec-daemon`. This is already reported as `QubesOS/qubes-issues#11377` / `QubesOS/qubes-core-qrexec#261` and does not cross a security boundary (only affects the calling qube's own daemon).
  - No escaping or delimiter injection in this chunk (`source_domain`, `target_domain`, and `service_name` are sanitized by dom0 `qrexec-daemon.c:1554-1571`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `main` (`:1022-1039`): `getopt_long(argc, argv, "ha:s:S", longopts, NULL)`.
  - No `system()`, `popen()`, `exec*()`, or environment manipulation in chunk lines `887-1147`.
- **Found:**
  - Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - `trigger_clients[]` lifecycle across `handle_trigger_io` (`:949-978`), `handle_trigger_client_io` (`:891-933`), `expire_trigger_clients` (`:845-862`), `handle_server_exec_request_do` (`:665-688`), and `handle_service_refused` (`:716-733`).
  - `connection_info[]` lifecycle across `main` (`:1075-1078`, `:1106-1118`), `handle_terminated_fork_client` (`:981-990`), and `release_connection` (`:784-788`).
  - Signal handling in `main` (`:1042-1055`, `:1061`, `:1066-1067`, `:1085-1091`).
- **Found:**
  - `fds[]` <-> `connection_info[]` / `trigger_clients[]` polling correspondence (`:1075-1134`) is preserved: no signal handler mutates either array, and loops at `:1106-1132` only clear the current slot `i` after consuming `fds[fds_checked++]`.
  - `SIGTERM` is not blocked outside `ppoll_vchan` (`:1052-1055`), so a `SIGTERM` arriving before `ppoll_vchan` waits up to the 1 s timeout (`:1062`) — already tracked in `QubesOS/qubes-core-qrexec#259` (performance/idle wakeups, non-security).
  - `main` (`:1061-1142`) never calls `libvchan_is_open(ctrl_vchan)` (unlike `qrexec-daemon.c:1786`), so a dom0 disconnect is only detected when a subsequent `libvchan_send`/`libvchan_recv` fails (non-security, dom0-controlled).

## g. Network & firewall
- **Checked:**
  - Chunk `Q44-G-0025` contains only local `AF_UNIX` socket handling (`trigger_fd`, `trigger_clients`, `connection_info`) and Xen `ctrl_vchan` polling; no IP/netfilter/nftables/routing/DNS code.
- **Found:**
  - Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked:**
  - `handle_trigger_io` (`:938-978`): `do_accept(trigger_fd)` error path (`:938-940`), `fcntl` error path (`:942-947`), `MAX_FDS` cap and oldest-slot eviction (`:949-968`), `clock_gettime` error path (`:970-974`).
  - `handle_trigger_client_io` (`:891-934`): partial read/EOF/error cleanup (`:894-915`, `:931-933`), blocking `libvchan_send`/`write_vchan_all` (`:921-924`).
  - `handle_terminated_fork_client` (`:981-990`): `read` error handling (`:985-987`), `close` + `release_connection` -> blocking `libvchan_send` (`:988-989`, `:785`, `:804`).
  - `main` (`:1066-1142`): order of outgoing blocking vchan writes (`:1067`, `:1116`, `:1130`) vs incoming vchan drain (`:1137-1138`), and `libvchan_buffer_space` pre-check (`:1071`).
- **Found:**
  - **LEAD (`LEAD Q44-G-0025-01`):** `main` (`:1066-1139`) performs unbounded batches of blocking `ctrl_vchan` writes (`reap_children` at `:1067` without any space check; `handle_terminated_fork_client` at `:1116` and `handle_trigger_client_io` at `:1130` gated only by a single `libvchan_buffer_space(ctrl_vchan) > sizeof(struct msg_header)` = `> 8` byte check at `:1071`) **before** draining incoming `ctrl_vchan` commands at `:1137`. Paired with `qrexec-daemon.c:1768-1803` (same `> 8` byte gate followed by an unbounded batch of blocking `libvchan_send` calls over all ready clients without draining `vchan`), concurrent bidirectional traffic exceeding both 4 KiB control rings causes a permanent AB-BA deadlock wedging qrexec for the victim qube.
  - Non-security reliability / hardening notes (no cross-boundary trigger):
    - `handle_trigger_io` (`:938-940`) checks `if (client_fd < 0) return;`, which is dead code because `do_accept()` (`libqrexec/unix-server.c:63-74`) calls `exit(1)` on any `accept()` failure; remote peers cannot exhaust `qrexec-agent`'s `RLIMIT_NOFILE` because `connection_info` / `used_vchan_ports` are capped at `MAX_FDS = 256` (`<= 768` total FDs even with local trigger sockets).
    - `handle_trigger_io` (`:938-947`) does not set `FD_CLOEXEC` on `client_fd` (and `handle_new_process` in `agent/qrexec-agent-data.c:340`, outside this chunk, forks without closing inherited FDs). `do_fork_exec()` and `handle_just_exec()` call `fix_fds()` (`close_range(3, ~0U, 0)`), so RPC service binaries do not inherit `client_fd`, though `exec_wait_for_session()` (`:575`, outside this chunk) and long-lived `handle_new_process_common` helper processes (`qrexec-agent-data.c:340`, outside this chunk) do inherit open trigger sockets until they exit.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-038` (`qrexec-agent.c` qube name validation / policy bypass) — unrelated to lines `887-1147`; fixed via `qrexec-daemon` / policy engine.
  - `QSB-087` (log injection in qrexec) — fixed in `qrexec-daemon` / `sanitize_name`; lines `887-1147` log no untrusted strings.
  - `QSB-089` (memory corruption in `qrexec-daemon` service request handling) — daemon-side parsing, unrelated to lines `887-1147`.
  - `QubesOS/qubes-issues#11377` / `QubesOS/qubes-core-qrexec#261` (closed) — >4 KiB `MSG_TRIGGER_SERVICE4` causes calling qube's `qrexec-daemon` to exit on single-call `libvchan_recv`; already reported, distinct from `LEAD Q44-G-0025-01` (bidirectional AB-BA deadlock).
  - `QubesOS/qubes-core-qrexec#259` (open) — 1-second idle `ppoll` timeout in `qrexec-agent.c:1062` and `SIGTERM` blocking; performance fix, distinct from `LEAD Q44-G-0025-01`.
  - `QubesOS/qubes-issues#11399` / `QubesOS/qubes-core-qrexec#256` (open) — `qrexec-daemon.c` killed policy child slot leak and off-by-one log read; daemon-side, unrelated.
  - `ref/tracker/audit/phase1/qrexec.md` — reviewed; did not flag the bidirectional `ctrl_vchan` AB-BA deadlock in `qrexec-agent.c:main()` + `qrexec-daemon.c:main()`.
  - `r43` vs `r44` delta: `qubes-core-qrexec/agent/qrexec-agent.c:885-1145` (`r43`) is byte-identical to `887-1147` (`r44`).
