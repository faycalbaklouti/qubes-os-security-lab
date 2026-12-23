# Bug-Class Sweep Checklist: Q43-D-0016 (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-583`)

Tree: `r43` (compared against `r44`)  
Scope: all 16 functions and file-scope definitions in `qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-583`.

## a. C memory & integer safety

- **Buffer bounds & NUL termination**:
  - `negotiate_connection_params` (`:18-52`): `hdr.len = sizeof(params) + cmdline_size`. Callers bound `cmdline_size` (`qrexec_execute_vm:114` checks `2 <= service_length <= MAX_QREXEC_CMD_LEN`; `run_qrexec_to_dom0:515` passes `sizeof(*svc_params) == 32`; `qrexec-client.c:375` passes `strlen(remote_cmdline) + 1` from dom0 argv). Note an 8-byte slack where `qrexec_execute_vm:114` accepts `service_length` up to `65535` while `qrexec-daemon.c:571` rejects `hdr.len > 65535` (`sizeof(struct exec_params) + service_length`); `qrexec-daemon.c:571` rejects oversized packets cleanly with `terminate_client(fd)`. No overflow or corruption.
  - `target_refers_to_dom0` (`:54-66`): switches on `target[0]`; safe on empty string `""` (hits `default: return false` without reading `target + 1`). All callers guarantee non-NULL (`qrexec-daemon.c:969`, `qrexec-client.c:146,260`).
  - `qrexec_execute_vm` (`:138-186`): `qubesd_call2` (`libqrexec/ioall.c:309`) enforces `*out_len >= 2`, `strlen(buf) < *out_len`, and appends a NUL byte at `buf[*out_len]`, so `memcmp(buf, "0", 2)`, `memcmp(buf, "2", 2)`, and `strlen(buf + 2)` are always in bounds. Line `:144` rejects embedded NULs (`strlen(buf + 2) != resp_len - 2`). Line `:149` checks `resp_len == sizeof("uuid:00000000-0000-0000-0000-000000000000") + 1` (`43 == 2 + 41`). Line `:175` checks `resp_len >= 24` before `memcmp(buf, "2\0QubesVMNotHaltedError", 24)`.
  - `connect_unix_socket_by_id` (`:230-237`): `char id_str[11]` fits `UINT_MAX` (`4294967295` + NUL = 11) and aborts on truncation.
  - `connect_unix_socket` (`:244-275`): checks `snprintf` return `< 0` (abort) and `>= (int)sizeof(remote.sun_path)` (108 bytes, closes `s` and returns `-1`); computes exact `socklen_t` `len = (size_t)res + 1 + offsetof(struct sockaddr_un, sun_path)`.
- **Integer signedness / truncation**:
  - `handle_agent_handshake` (`:339-345`): `info.version` (`uint32_t`) is compared against `QREXEC_PROTOCOL_VERSION` (`4`, promoted to `uint32_t`), so `info.version < 4U` is unsigned and guarantees `data_protocol_version` is in `{0, 1, 2, 3, 4}`; values `< QREXEC_DATA_MIN_VERSION` (`2`) are rejected. No negative-version bypass.
  - `handle_daemon_handshake` (`:89`) logs `uint32_t info.version` with `%d` (trusted dom0 peer only; benign).
- **Uninitialized memory / padding across domains**:
  - `send_service_connect` (`:277-299`): `hdr` (2x `uint32_t`) and `exec_params` (2x `uint32_t`) have no padding and all fields assigned; `strncpy(srv_params.ident, conn_ident, sizeof(srv_params.ident) - 1)` zero-pads all 31 bytes and `:289` sets byte 31 to `'\0'`. No uninitialized stack bytes reach the guest.
  - `handle_agent_handshake` (`:348-358`), `handle_failed_exec` (`:434-443`), `select_loop` (`:466`): all outgoing structs are fully initialized with no padding.
- **UAF / double-free / NULL dereference**:
  - `qrexec_execute_vm` (`:158,171,184`): `target = buf + 2` points into the `CreateDisposable` allocation, and `:171` overwrites `buf` with the `admin.vm.Start` allocation, freeing only the second `buf` at `:184`. Thus `target` remains valid through `:185` and `:225` (small ~45-byte heap leak in a short-lived process, NOT a UAF or double-free).
  - `handshake_and_go` (`:571`) / `handle_failed_exec` (`:432`): unlike `r44` (`r44:579`, which dereferences `cmd->cmdline` even when `cmd == NULL`), `r43` does not dereference `cmd` on the failure path.
- **Partial read/write**:
  - AF_UNIX calls (`negotiate_connection_params`, `handle_daemon_handshake`, `send_service_connect`) use `read_all`/`write_all` (`libqrexec/ioall.c:56-98`), looping to completion and retrying `EINTR`.
  - Vchan handshake (`handle_agent_handshake:326,334,352,356`) uses `read_vchan_all`/`write_vchan_all` (`libqrexec/txrx-vchan.c:52-76`); vchan is initialized in blocking mode (`vchan/init.c:60,219`), where `libxenvchan_read`/`libxenvchan_write` return `> 0` or `-1`, never `0`.
- **Result**: Clean (no memory corruption or cross-domain memory disclosure).

## b. Shared memory & double-fetch

- `handle_agent_handshake` (`:317-364`) and `handle_failed_exec` (`:432-461`) read/write over Xen vchan rings shared with an untrusted guest. Incoming `hdr` and `info` are copied into private stack locals via `read_vchan_all` before validation (no double-fetch in this file; ring geometry is copied once into private state in `libxenvchan`).
- `run_qrexec_to_dom0` (`:533-542`) connects as a vchan client (`libvchan_client_init_async`) to a guest-owned XenStore path `/local/domain/<domid>/data/vchan/0/<port>/event-channel`. A guest can write a malformed `event-channel` entry there to force `libvchan_client_init_async_finish` (`vchan/init.c:190-217`) to fail immediately (`< 1 ms`), which triggers **LEAD Q43-D-0016-01** (`run_qrexec_to_dom0:538-541` exiting without killing/reaping `local_pid`).
- **Result**: No double-fetch in this file; guest-controlled XenStore vchan setup is an instant trigger for **LEAD Q43-D-0016-01**.

## c. Path, filename & filesystem safety

- `connect_unix_socket` (`:254-263`) formats `%s/qrexec.%s` (`socket_dir` defaults to `/var/run/qubes`). Every caller supplies a dom0-trusted or policy-validated identifier (`domid` formatted as `%u`, `qrexec-policy-daemon` domain name/UUID looked up in `system_info["domains"]`, `qubesd` `CreateDisposable` output, or dom0 CLI `-d`). No untrusted guest string reaches `domname` unvalidated; no `..` or `/` path traversal.
- `wait_for_session_maybe` (`:386,398`) and `prepare_local_fds` (`:427`) delegate file lookup to `libqrexec/exec.c` (`find_file`, `load_service_config_v2`, `exec_wait_for_session`), after `qrexec-daemon.c` has sanitized service names to `[a-zA-Z0-9_.+-]` (no `/`).
- **Result**: Clean.

## d. Protocol framing & escaping

- Binary framing (`msg_header`, `exec_params`, `peer_info`, `service_params`) is checked for exact sizes in `negotiate_connection_params:40-41`, `handle_daemon_handshake:78`, and `handle_agent_handshake:330`.
- `qrexec_execute_vm:144` checks for embedded NUL bytes in `qubesd` `CreateDisposable` responses before using `buf + 2` as `target`.
- No text protocol escaping, XML, desktop-file, regex, or glob generation occurs in this file.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)

- `set_remote_domain` (`:309-314`) sets `QREXEC_REMOTE_DOMAIN` via `setenv()` from a dom0/policy-validated domain name.
- `wait_for_session_maybe` (`:398`) invokes `exec_wait_for_session(cmd->source_domain)` (`execl`, no shell; `qubes-rpc-dom0/qubes.WaitForSession` quotes `"$QREXEC_REMOTE_DOMAIN"`).
- `prepare_local_fds` (`:427`) delegates to `execute_parsed_qubes_rpc_command`. For `guest -> dom0`, `qrexec-daemon.c:1246` always constructs `"QUBESRPC %s%s %s %s %s"`, so `cmd->service_descriptor != NULL` and `do_exec` invokes `exec_qubes_rpc2()` directly (never `/bin/bash -c`).
- `qrexec_execute_vm` (`:138,171,225`) calls `qubesd` via structured `iovec` framing in `qubesd_call2()` without invoking a shell.
- **Result**: Clean.

## f. Policy, authorization & state machine

- `target_refers_to_dom0` (`:54-66`): covers `@adminvm`, `dom0`, and `uuid:00000000-0000-0000-0000-000000000000`, consistent with `qrexec-daemon.c:1236` and `qrexec-client.c:208,286`.
- `qrexec_execute_vm` (`:121-137`): rejects `@dispvm:` with `!autostart` or `just_exec`, forces `wait_connection_end = true`, and relies on `DispVM.start()` (`qubes-core-admin/qubes/vm/dispvm.py:989-1012`) to clean up disposables when `admin.vm.Start` fails and `admin.vm.Kill` (`:225`) once started.
- **Dom0-only functional bug**: `wait_for_session_maybe` (`:377-389`) checks `if (cmd->nogui) return true;` *before* calling `load_service_config_v2(cmd)` at `:386` (contrast `agent/qrexec-agent.c:620-629`). For dom0 `qrexec-client` invocations prefixed with `nogui:`, all rpc-config options (`skip-service-descriptor`, `exit-on-client-eof`, `exit-on-service-eof`, `force-user`) and config-error checks are skipped. Not guest-reachable because `qrexec-daemon.c:1246` hardcodes `"QUBESRPC "` with no `"nogui:"` prefix.
- **State-machine / concurrency-accounting bypass (LEAD Q43-D-0016-01)**: `run_qrexec_to_dom0:530` spawns the dom0 RPC service child before vchan connection/handshake, and `run_qrexec_to_dom0:536,541` plus `handshake_and_go:562-582` exit without reaping/terminating `local_pid`, breaking `qrexec-daemon`'s `policy_pending[MAX_CLIENTS]` concurrency bound.
- **Result**: 1 cross-boundary lead (**LEAD Q43-D-0016-01**) and 1 dom0-only functional bug (`wait_for_session_maybe:377`).

## g. Network & firewall

- Not applicable: `qrexec-daemon-common.c` contains no network interfaces, routing, DNS, or nftables/iptables rules.
- **Result**: Clean (N/A).

## h. Error paths & resource exhaustion

- **Cross-boundary DoS / unbounded dom0 process exhaustion (LEAD Q43-D-0016-01)**: `run_qrexec_to_dom0:530-555` and `handshake_and_go:558-583` spawn `local_pid` via `prepare_local_fds` before vchan connect/handshake and return `QREXEC_EXIT_PROBLEM` without killing or calling `waitpid(local_pid, ...)` when `libvchan_client_init_async`, `qubes_wait_for_vchan_connection_with_timeout`, `libvchan_is_open`, or `handle_agent_handshake` fails. An untrusted guest triggers immediate failure (`< 1 ms`) via either malformed XenStore `event-channel` or invalid `MSG_HELLO` / immediate vchan close, freeing its `policy_pending` and `used_vchan_ports` slots immediately while orphaning dom0 RPC children (`qubes.GetDate`, `qubes.SyncAppMenus`, `qubes.GetRandomizedTime`, etc.) beyond `MAX_CLIENTS = 256`.
- **`r43`-only reliability bug**: `wait_for_session_maybe:407` calls `waitpid(local_pid, &status, 0)` (where `local_pid == 0`) instead of `waitpid(pid, &status, 0)` (fixed in `r44`), and does not retry on `EINTR` despite `handle_execute_service_child` inheriting `qrexec-daemon`'s `SIGCHLD` handler without `SA_RESTART` (`qrexec-daemon.c:436-449`). Under Qubes OS 4.3 defaults, `/etc/qubes-rpc/qubes.WaitForSession` stays in the caller's process group and is the sole child, so `waitpid(0, ...)` still waits for it unless a custom `qubes.WaitForSession` changes process group.
- **Minor non-security leaks / error-path gaps (short-lived per-request processes)**:
  - `connect_unix_socket:272`: returns `-1` without `close(s)` when `handle_daemon_handshake(s) < 0`.
  - `connect_unix_socket:249`: creates socket without `SOCK_CLOEXEC`; inherited by dom0 `qubes.WaitForSession` (`:394-398`), closed in `do_fork_exec` via `fix_fds`.
  - `qrexec_execute_vm`: `buf` from `CreateDisposable` (`:138`) is leaked on error returns (`:146,151,155`) and when overwritten at `:171`; return value of `qubesd_call(..., "admin.vm.Kill", ...)` at `:225` is not freed; `s` is not closed before `goto kill;` at `:198`; `poll(fds, 1, -1)` at `:221` lacks `EINTR` retry and waits up to 120s for target agent timeout even when `connect_unix_socket_by_id` or `send_service_connect` failed (`rc == false`).
  - `run_qrexec_to_dom0`: `s`, `command`, and `stdin_buffer` are not freed/closed before returning (short-lived process exits immediately).
  - `handle_agent_handshake`: `read_vchan_all`/`write_vchan_all` have no handshake timeout; blocking an authorized call stays within `MAX_CLIENTS = 256` (similar to holding `qrexec_process_io` open).
- **Result**: 1 cross-boundary lead (**LEAD Q43-D-0016-01**), 1 `r43`-only reliability bug (`wait_for_session_maybe:407`), and minor short-lived cleanup gaps.

## i. Historical QSB & duplicate check

- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSBs (`QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-118`, `QSB-119`)**: none cover `run_qrexec_to_dom0` / `handshake_and_go` pre-handshake execution or unwaited `local_pid`.
  - **`ADV:16` / `ADV:31` / `h01-qrexec-c-result.json` (`L4`, `PR #256`)**: covers `qrexec-daemon.c` `policy_pending[256]` OOB read, signal-killed child slot leak, and the `r44`-only `cmd->cmdline` NULL dereference at `r44:qrexec-daemon-common.c:579`. Confirmed `r43` does NOT have the `cmd->cmdline` NULL dereference.
  - **`ADV:25` (`h01` `L2`)**: covers `qrexec-daemon.c:1620-1625` (`handle_agent_restart` clearing `policy_pending` without killing policy children on control-vchan reconnect). Distinct from **LEAD Q43-D-0016-01**, which is in `qrexec-daemon-common.c` and works without restarting `qrexec-agent`.
  - **`ADV:61`**: covers compromised `sys-net` (`clockvm`) stalling `qubes.GetDate` dom0 grant pages (`33` pages/call, `~31` calls to exhaust default `1024`-page `gntalloc` pool). Distinct from **LEAD Q43-D-0016-01**, which lets *any* ordinary AppVM bypass `qrexec-daemon`'s `MAX_CLIENTS = 256` cap for *any* default-allowed executable dom0 RPC service (and amplifies `qubes.GetDate` dom0/clockvm exhaustion from non-clockvm qubes as well).
  - **`QubesOS/qubes-core-qrexec#261` (`h01` `L1`)**: covers control-vchan `> 4096`-byte `libvchan_send` in `qrexec-daemon.c:681` and `qrexec-agent.c:606` (outside this chunk).
  - **`h01` `L10(e)`**: noted `qrexec_execute_vm:171-183` returning `false` on `admin.vm.Start` failure; independent check of `qubes-core-admin/qubes/vm/dispvm.py:989-1012` confirms `DispVM.start()` already cleans up the created disposable on startup failure.
- **Result**: **LEAD Q43-D-0016-01** is **new** (not previously reported or fixed in `r43` or `r44`).
