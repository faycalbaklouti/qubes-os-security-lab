# Bug-Class Audit Checklist — Chunk Q44-G-0024 (`qubes-core-qrexec/agent/qrexec-agent.c:1-886`)

## a. C memory & integer safety
- **Buffer bounds & NUL termination**:
  - `pam_conv_callback` (`agent/qrexec-agent.c:105-130`): checks `assert(num_msg >= 0)` and `#if INT_MAX > SIZE_MAX assert(num_msg <= (int)SIZE_MAX)`, checks `calloc` return for `NULL`, uses safe `"%s"` in `fprintf(stderr, "%s", msg[i]->msg)` (line 122). Clean.
  - `do_exec` (`agent/qrexec-agent.c:154-363`): validates `getpwnam` fields (`pw_name`, `pw_dir`, `pw_passwd`), checks `strdup`/`malloc` OOM (lines 208-221), checks `(unsigned)snprintf(env_buf, sizeof(env_buf), ...) >= sizeof(env_buf)` for all 5 `pam_putenv` calls (lines 251-276; negative returns convert to large unsigned values and trigger `goto error`). Clean.
  - `my_sd_notify` (`agent/qrexec-agent.c:371-405`): caller guards `getenv("NOTIFY_SOCKET") != NULL` (`init:427`); `strncpy` zero-fills `addr.sun_path` up to `sizeof(addr.sun_path)-1` and line 378 forces NUL terminator. Clean.
  - `try_fork_server` (`agent/qrexec-agent.c:464-524`): checks `cmdline_len > MAX_QREXEC_CMD_LEN` (line 474), `strchr(cmdline, ':')` (line 476), `asprintf < 0` (line 479), `strncpy` with NUL terminator on `remote.sun_path` (lines 484-487), `assert(cmdline_len <= INT_MAX)` and `assert(cmdline_len > username_len)` before `info.cmdline_len = (int)(cmdline_len - (username_len + 1))` (lines 505-508). Clean.
  - `handle_server_exec_request_init` (`agent/qrexec-agent.c:596-655`): checks `hdr->len <= sizeof(*params) || hdr->len > (uint32_t)INT_MAX` (line 600), preventing `buf_len = hdr->len - sizeof(*params)` underflow (`buf_len >= 1`) and signed int overflow on `(int)hdr->len`; explicitly NUL-terminates `params->cmdline[buf_len - 1] = 0` (line 608). Clean on buffer bounds; **LEAD** on single-shot `libvchan_recv` over 4096-byte ring (line 606, see `h` and `FINDINGS.md`).
  - `handle_service_refused` (`agent/qrexec-agent.c:716-733`): checks `hdr->len != sizeof(params)` (line 721). **Latent non-security bug (already in tracker phase 1)**: `params.ident` is not explicitly NUL-terminated before `sscanf`/`LOG`, and `if (sscanf(params.ident, "SOCKET%d", &socket_fd))` (line 729) treats `EOF` (`-1`) as truthy, closing uninitialized `socket_fd`. Not cross-boundary reachable because `params.ident` comes only from trusted dom0 `qrexec-daemon` echoing the agent's own validated `SOCKET%d`.
  - `terminate_connection` (`agent/qrexec-agent.c:790-806`): designated initializer zero-initializes all fields (and any padding) of `struct { msg_header; exec_params; } data` before `libvchan_send`, preventing stack memory disclosure to dom0. Clean.
  - `read_trigger_client` (`agent/qrexec-agent.c:866-886`): bounds `read()` to `size - *received` while `*received < size`, properly handles `0` (EOF), `EINTR`, `EAGAIN`/`EWOULDBLOCK`, and other errors. Clean.
- **Partial read/write on vchan/sockets**:
  - `handle_server_exec_request_init:606` calls `libvchan_recv(ctrl_vchan, params, hdr->len)` instead of `read_vchan_all()` on the 4096-byte ring created at `init:411`. Any message `> 4096` bytes causes `libxenvchan_recv` to return `-1` and `qrexec-agent` to exit (**LEAD Q44-G-0024-03**).
  - `try_fork_server:509-516` uses `write_all()`. Clean.
  - `handle_server_exec_request_do:674` writes 8-byte `sizeof(*params)` to fresh `O_NONBLOCK` Unix socket `client_fd` (always fits atomically in kernel socket buffer). Clean.

## b. Shared memory & double-fetch
- `ctrl_vchan` (Xen vchan grant ring initialized at `init:411`) communicates strictly with dom0 (`domain 0`), which is higher-trust than the VM running `qrexec-agent`.
- `params` is copied out of the vchan ring into heap memory (`malloc(hdr->len)` at line 603) before parsing or use; no double-fetch across guest/untrusted shared memory. Clean.

## c. Path, filename & filesystem safety
- `init:416-418`: `umask(0); trigger_fd = get_server_socket(agent_trigger_path); umask(old_umask);` creates `/var/run/qubes/qrexec-agent` world-accessible by design for local `qrexec-client-vm` (intra-VM). Clean under Qubes threat model.
- `wake_meminfo_writer:441`: opens root-owned `/var/run/meminfo-writer.pid` with `"re"` (`O_CLOEXEC`), checks `1 < pid <= 0xffff` before `kill(pid, SIGUSR1)`. Clean.
- `try_fork_server:478`: formats `QREXEC_FORK_SERVER_SOCKET` (`"/var/run/qubes/qrexec-server.%s.sock"`) with `username` (`cmd->username`), which originates from dom0 policy/command or local `/etc/qubes/rpc-config`, never from a peer qube. Clean.
- `do_exec:307`: `chdir(pw->pw_dir)` occurs after `setgid`/`setuid` privilege drop. Clean.

## d. Protocol framing & escaping
- `handle_server_cmd:738-759`: validates exact `sizeof(s_hdr)` read and allows only `MSG_EXEC_CMDLINE`, `MSG_JUST_EXEC`, `MSG_SERVICE_CONNECT`, `MSG_SERVICE_REFUSED`. Clean.
- `handle_server_exec_request_init:612-629`: delegates `params->cmdline` parsing to `parse_qubes_rpc_command(..., true)` and service config loading to `load_service_config_v2(cmd)` (which enforces `NAME_MAX`, `MAX_SERVICE_NAME_LEN`, and config constraints).
- `do_exec:187-189, 312-315`: when `prog != NULL` (all `QUBESRPC` peer-qube calls), calls `exec_qubes_rpc2(prog, cmd, env, ...)` rather than invoking `/bin/sh -c` directly on untrusted arguments; `exec_qubes_rpc2` sanitizes `QREXEC_*` environment variables and uses positional `argv` with literal shell wrapper when `use_shell=true`. Clean.

## e. Command & option injection (Shell/C/Python)
- `do_exec:192, 317, 356`: shell execution (`execl("/bin/sh", "sh", "-c", cmd, NULL)`, `execle(pw->pw_shell, arg0, "-c", cmd, NULL, env)`, `#else execl("/bin/su", ...)`) is reached only when `prog == NULL` (non-`QUBESRPC` dom0 `qvm-run` commands, trusted dom0 input). Peer qubes can only invoke `QUBESRPC` services (`prog != NULL`).
- `wait_for_session_maybe:575`: passes `cmd->source_domain` (dom0-authenticated VM name) via `QREXEC_REMOTE_DOMAIN` env var in `exec_wait_for_session` (`libqrexec/exec.c:931`) and writes `cmd->username + "\n"` to stdin pipe. Clean.
- `fix_fds` (`libqrexec/exec.c:222`, called before `do_exec` in both `handle_just_exec` and `do_fork_exec`) closes all FDs `>= 3` via `SYS_close_range` (fallback `3..255`), preventing `ctrl_vchan` / socket FD leaks into unprivileged service children. Clean.

## f. Policy, authorization & state machine
- `handle_server_exec_request_init:630-647`: `"nogui:"` overrides `wait_for_session`; queued requests are stored in `requests_waiting_for_session[MAX_FDS]` and replayed/freed in `reap_children:814-827` when `wait_for_session_pid` exits. No UAF or double-free.
- `handle_server_exec_request_do:703-709` + `register_vchan_connection:527-542`: **STATE MACHINE DEFECTS (LEADS Q44-G-0024-01 and Q44-G-0024-02)**:
  1. `handle_new_process()` returns `-1` on `fork()` failure (`qrexec-agent-data.c:340`), but `handle_server_exec_request_do:704-709` registers `pid = -1, fd = -1` into `connection_info[]`. Because `pid != 0` marks the slot occupied, `fd == -1` skips `ppoll` (`main:1084`), and `waitpid` only returns `pid > 0` (`reap_children:813, 830`), the slot is permanently leaked and `MSG_CONNECTION_TERMINATED` is never sent to dom0 `qrexec-daemon` (permanently leaking a slot in `used_vchan_ports[256]`).
  2. `connection_info[MAX_FDS]` (`256` slots) is shared across inbound connections (up to 256 ports in dom0 `qrexec-daemon`'s `used_vchan_ports[]`), outbound `MSG_SERVICE_CONNECT` connections (allocated by remote daemons), and permanently leaked slots from (1). When full, `register_vchan_connection:541` only logs and returns, leaking any open `fd` (`child_socket` or `client_fd`) permanently and never sending `MSG_CONNECTION_TERMINATED` to dom0 `qrexec-daemon` (permanently leaking `used_vchan_ports[port]` in dom0).

## g. Network & firewall
- Not applicable: `qrexec-agent.c` handles Xen vchan and local AF_UNIX sockets only, with no IP/nftables/conntrack/routing rules.

## h. Error paths & resource exhaustion
- **LEAD Q44-G-0024-01** (`handle_server_exec_request_do:704-709`): failed `fork()` in `handle_new_process()` (`-1`) permanently bricks a `connection_info[256]` slot and leaks a dom0 `qrexec-daemon` vchan port. Under defaults, `qubes.UpdatesProxy` and `qubes.ConnectTCP` set `skip-service-descriptor=true`, forcing the direct `handle_new_process()` (`fork()`) path inside `qubes-qrexec-agent.service` (which has no `TasksMax=infinity`).
- **LEAD Q44-G-0024-02** (`register_vchan_connection:527-542`): overflowing `connection_info[256]` permanently leaks socket FDs in `qrexec-agent` and `used_vchan_ports[]` entries in dom0 `qrexec-daemon`.
- **LEAD Q44-G-0024-03** (`handle_server_exec_request_init:606` + `init:411`): single-shot `libvchan_recv` on 4096-byte `ctrl_vchan` ring exits `qrexec-agent` on any `> 4096`-byte exec message.
- Minor non-security error-path leak: `wait_for_session_maybe:579-581` does not close `stdin_pipe[0]` and `stdin_pipe[1]` if `fork()` fails; `close_trigger_client` / `expire_trigger_clients` properly bound and reclaim local trigger sockets after 5 seconds.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-038** (`qubes-core-qrexec` qube name validation): unrelated to `qrexec-agent.c` connection tracking; `parse_qubes_rpc_command` validates descriptors.
  - **QSB-087** (unsanitized log output): `handle_server_exec_request_init:614, 622` logs dom0-validated `params->cmdline` / `service_name+arg` (already sanitized by `qrexec-daemon.c` before forwarding).
  - **LEAD Q44-G-0024-01** (`handle_server_exec_request_do:704-709` `child_agent == -1` permanent slot + dom0 port leak): **NEW** (no match in `history.tsv` or `ref/tracker/`).
  - **LEAD Q44-G-0024-02** (`register_vchan_connection:527-542` full-table FD + dom0 vchan port leak): **NEW** (no match in `history.tsv` or `ref/tracker/`).
  - **LEAD Q44-G-0024-03** (`handle_server_exec_request_init:606` single-shot `libvchan_recv` > 4096 bytes): **KNOWN / ALREADY TRACKED** in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md:197` and `ref/tracker/audit/phase1/qrexec.md:142` (companion to `qrexec-daemon.c:681, 1501, 1546`).
  - `handle_service_refused:729` `sscanf` `EOF` latent bug: **KNOWN** in `ref/tracker/audit/phase1/qrexec.md:108` (Finding 8), non-security across trust boundaries.
