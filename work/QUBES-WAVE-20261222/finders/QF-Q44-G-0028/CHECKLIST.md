# Whole-Chunk Bug-Class Checklist — Q44-G-0028

Chunk: `Q44-G-0028` (`r44`, class `G`, 591 lines, 16 functions)
File: `qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-591`

## (a) C Memory & Integer Safety
- **Checked:**
  - `negotiate_connection_params` (`qrexec-daemon-common.c:18-52`): `hdr.len = sizeof(params) + cmdline_size` (`line 24`) checked against caller bounds (`service_length <= MAX_QREXEC_CMD_LEN` = 65535 at `line 114`, `sizeof(struct service_params)` = 32 at `line 521`, dom0 argv at `qrexec-client.c:375`) and daemon bound (`qrexec-daemon.c:574`); `hdr` (8 B) and `params` (8 B) have no padding and all fields are initialized before `write_all`. `read_all` checks (`lines 36, 45`) and `hdr.len != sizeof(params)` check (`line 41`) prevent over-reads.
  - `target_refers_to_dom0` (`qrexec-daemon-common.c:54-66`): empty string hits `default` without reading `target + 1`; callers guarantee non-NULL (`qrexec-daemon.c:983`, `qrexec-client.c:152,258`).
  - `handle_daemon_handshake` (`qrexec-daemon-common.c:68-107`): fixed-size `msg_header` (8 B) and `peer_info` (4 B), no padding, `read_all`/`write_all` checked (`lines 74, 82, 98, 102`), `hdr.type` and `hdr.len` checked (`line 78`).
  - `qrexec_execute_vm` (`qrexec-daemon-common.c:109-228`): `service_length` checked in `[2, MAX_QREXEC_CMD_LEN]` (`line 114`); `qubesd_call2`/`qubesd_call` responses guaranteed `>= 2` bytes and NUL-terminated at `buf[*out_len]` by `libqrexec/ioall.c:135,326`, so `memcmp(buf, "0", 2)` / `memcmp(buf, "2", 2)` (`lines 142, 161, 174, 176`), `strlen(buf + 2)` (`line 143`), `resp_len >= 24 && memcmp(...)` (`line 175`), and exact UUID length check (`resp_len != 43` at `line 148`) are all in-bounds. `buf` from `CreateDisposable` is overwritten at `line 171` without freeing so `target = buf + 2` remains live (no use-after-free; short-lived process exits on return).
  - `connect_unix_socket_by_id` (`qrexec-daemon-common.c:230-237`): `char id_str[11]` holds `UINT_MAX` (10 digits) + NUL; `snprintf` checked for `< 0` and truncation (`lines 233-235`).
  - `connect_unix_socket` (`qrexec-daemon-common.c:244-275`): `snprintf` checked against `sizeof(remote.sun_path)` (108 B) at `lines 255-263`; exact `sockaddr_un` length `(size_t)res + 1 + offsetof(struct sockaddr_un, sun_path)` (`line 264`).
  - `send_service_connect` (`qrexec-daemon-common.c:277-299`): `strncpy(srv_params.ident, conn_ident, 31)` zero-pads remaining bytes and `srv_params.ident[31] = '\0'` (`lines 289-290`), preventing uninitialized stack leaks and OOB reads.
  - `handle_agent_handshake` (`qrexec-daemon-common.c:317-364`): untrusted guest `hdr.type`/`hdr.len` validated (`line 330`) before reading `peer_info`; `uint32_t info.version < QREXEC_PROTOCOL_VERSION` (`line 339`) promotes `4` to `uint32_t`, safely clamping values `>= 4` (including `>= 0x80000000U`) to `4` and rejecting `< 2` (`line 341`). No padding bytes in `hdr` or `info` sent over vchan.
  - `handle_failed_exec` (`qrexec-daemon-common.c:432-467`): `hdr[2]` fully initialized with no padding (`lines 439-447`); constant printf format strings (`lines 461, 465`).
  - `select_loop` (`qrexec-daemon-common.c:469-497`): `struct process_io_request req = { 0 }` (`line 472`).
  - `handshake_and_go` (`qrexec-daemon-common.c:566-591`): **DEFECT FOUND (`LEAD Q44-G-0028-01`)** at `line 579`: unconditional NULL pointer dereference `cmd->cmdline` when `params->prepare_ret != 0` and `cmd == NULL`.
- **Findings:** 1 lead (`Q44-G-0028-01` at `qrexec-daemon-common.c:579`, NULL pointer dereference).

## (b) Shared Memory & Double-Fetch
- **Checked:**
  - `handle_agent_handshake` (`qrexec-daemon-common.c:317-364`) reads `hdr` and `info` into stack-local structs via `read_vchan_all` (`libqrexec/txrx-vchan.c:66` -> `libvchan_read`, which copies from the Xen vchan ring once into local stack memory before validation at `lines 330, 339-341`).
  - `handle_failed_exec` (`lines 462-463`) and `select_loop` (`line 495`) interact with `data_vchan` only through `libvchan_send`, `send_exit_code`, and `qrexec_process_io`.
  - No direct Xen grant mapping, shared ring pointer dereference, or QubesDB/XenStore TOCTOU reads occur in this file.
- **Findings:** None.

## (c) Path, Filename & Filesystem Safety
- **Checked:**
  - `connect_unix_socket` (`qrexec-daemon-common.c:255-270`) constructs `%s/qrexec.%s` under `socket_dir` (`/var/run/qubes`, dom0-owned). All callers pass trusted or validated `domname`: ASCII digits (`connect_unix_socket_by_id:233`), dom0 CLI `-d` (`qrexec-client.c:367`), policy-validated VM name/UUID (`qrexec-daemon.c:1261`), or `qubesd` `CreateDisposable` output (`qrexec-daemon-common.c:158`). Untrusted guests cannot inject `/` or `..`.
  - `wait_for_session_maybe` (`qrexec-daemon-common.c:385`) calls `load_service_config_v2(cmd)` (`libqrexec/exec.c:478` -> `find_file`), and `prepare_local_fds` (`line 427`) calls `execute_parsed_qubes_rpc_command` (`find_qrexec_service`). For guest->dom0 requests (`qrexec-daemon.c:1244`), `requested_service_name` is sanitized to `[a-zA-Z0-9_.-+]` by `sanitize_name` (`qrexec-daemon.c:861,1442`) with no `/` allowed, preventing directory traversal.
- **Findings:** None.

## (d) Protocol Framing & Escaping
- **Checked:**
  - Control Unix socket framing (`negotiate_connection_params:23-49`, `handle_daemon_handshake:74-105`, `send_service_connect:283-297`): exact `struct msg_header` lengths and types checked; `MSG_SERVICE_CONNECT` always sends fixed 32-byte zero-padded `struct service_params`.
  - Data vchan framing (`handle_agent_handshake:325-361`, `handle_failed_exec:439-466`): exact `MSG_HELLO` header and 4-byte `peer_info` enforced; `handle_failed_exec` sends empty `MSG_DATA_STDERR` + `MSG_DATA_STDOUT` followed by `MSG_DATA_EXIT_CODE` when `is_service` is true.
  - Logging (`qrexec-daemon-common.c:461, 465, 533-535`): guest-derived service names and arguments are restricted to `[a-zA-Z0-9_.-+]` by `qrexec-daemon.c:861` (no CR/LF/ANSI control-character log injection; QSB-087 class checked).
  - Note: in `qrexec_execute_vm` (`line 114`), `service_length` in `65528..65535` yields `hdr.len > MAX_QREXEC_CMD_LEN` in `negotiate_connection_params`, which `qrexec-daemon.c:574` fails closed on.
- **Findings:** None.

## (e) Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `set_remote_domain` (`qrexec-daemon-common.c:309-314`): sets `QREXEC_REMOTE_DOMAIN` from trusted `src_domain_name` (`remote_domain_name` or policy-validated `policy_source`, or dom0 CLI `-c`) and aborts on `setenv` failure.
  - `wait_for_session_maybe` (`qrexec-daemon-common.c:392-403`): invokes `exec_wait_for_session(cmd->source_domain)` via direct `execl` (no shell); `source_domain` is policy/daemon-supplied.
  - `prepare_local_fds` (`qrexec-daemon-common.c:427`): calls `execute_parsed_qubes_rpc_command`. For guest->dom0 (`qrexec-daemon.c:1244`), `cmd` always begins with `"QUBESRPC "` so `cmd->service_descriptor != NULL` and `exec_qubes_rpc2(..., false)` executes via `execve` without a shell.
  - `run_qrexec_to_dom0` (`line 532`): `wait_for_session_maybe` skips `load_service_config_v2` if `cmd->nogui` is true (`line 377`), unlike `agent/qrexec-agent.c:621-631`; however, untrusted guests cannot inject `"nogui:"` because `qrexec-daemon.c:1244` always prefixes `"QUBESRPC "`, so this affects only dom0->dom0 `qrexec-client` invocations.
- **Findings:** None (non-security `nogui` config-skip discrepancy noted for dom0->dom0 only).

## (f) Policy, Authorization & State Machine
- **Checked:**
  - `target_refers_to_dom0` (`qrexec-daemon-common.c:54-66`): matches all three canonical dom0 identifiers (`@adminvm`, `dom0`, `uuid:00000000-0000-0000-0000-000000000000`), consistent with `qrexec/policy/parser.py` `is_dom0()`.
  - `qrexec_execute_vm` (`qrexec-daemon-common.c:120-226`): disposable VMs force `wait_connection_end = true` (`line 138`), disallow `!autostart` and `just_exec` (`lines 125-135`), verify `admin.vm.CreateDisposable` response (including UUID format when `use_uuid` is set), accept `QubesVMNotHaltedError` for preloaded disposables (`line 175`), rely on `DispVM.start()` cleanup (`qubes-core-admin/qubes/vm/dispvm.py:1215-1226`) if `admin.vm.Start` fails, and jump to `kill:` (`admin.vm.Kill`) on subsequent setup errors or EOF on `wait_connection_fd` (`lines 187, 198, 222-225`).
  - `prepare_local_fds` (`line 427`) and `select_loop` (`line 479`): keep `stderr_fd = -1` so dom0 service stderr is never leaked to untrusted guests.
  - `handshake_and_go` (`lines 576-584`): state transition on `params->prepare_ret != 0` with `cmd == NULL` crashes via NULL dereference (`LEAD Q44-G-0028-01`), which in `qrexec-daemon` leaves a `policy_pending` slot leaked (`qrexec-daemon.c:822`) and in `qrexec-client -k -l` skips `admin.vm.Kill` cleanup (`qrexec-client.c:425`).
- **Findings:** 1 lead (`Q44-G-0028-01`).

## (g) Network & Firewall
- **Checked:**
  - Not applicable: `qrexec-daemon-common.c` handles only local AF_UNIX sockets in dom0 (`/var/run/qubes/qrexec.*`, `/run/qubesd.sock` via `qubesd_call*`) and Xen vchan data channels (`libvchan_*`); no nftables/iptables, routing, DNS, or IP packet processing.
- **Findings:** None.

## (h) Error Paths & Resource Exhaustion
- **Checked:**
  - `handshake_and_go:579` (`LEAD Q44-G-0028-01`): NULL dereference kills the forked `qrexec-daemon` child with SIGSEGV; because `qrexec-daemon.c:822` ignores `!WIFEXITED(status)`, each trigger leaks one of the VM's 256 `policy_pending` slots (and never sends `MSG_SERVICE_REFUSED`).
  - `handle_agent_handshake` (`lines 326, 334, 352, 356`): `read_vchan_all`/`write_vchan_all` have no timeout after `qubes_wait_for_vchan_connection_with_timeout`, so a guest that accepts the data vchan and withholds `MSG_HELLO` stalls that child indefinitely; bounded to the guest's own `MAX_CLIENTS` (256) slots (same as holding an allowed service open in `qrexec_process_io`) and does not affect other qubes.
  - `qrexec_execute_vm` (`lines 144, 149, 153, 171, 198, 224`): minor heap buffer leaks (`buf`, `qubesd_call` return for `admin.vm.Kill`) and unclosed `s` on `negotiate_connection_params` failure; benign because all callers exit immediately after return. `poll(fds, 1, -1)` (`line 221`) does not retry `EINTR`, though `handle_execute_service_child` resets `SIGTERM` to `SIG_DFL` and has no live children at that point.
  - `connect_unix_socket` (`line 272-273`): leaks FD `s` on `handle_daemon_handshake(s) < 0` (trusted dom0 peer, short-lived callers).
  - `wait_for_session_maybe` (`line 407`): `waitpid(pid, &status, 0)` does not retry `EINTR` (fixed from `r43` bug `waitpid(local_pid, ...)`).
  - `run_qrexec_to_dom0` (`lines 514-563`): does not close `s` or free `command`/`stdin_buffer` before returning (callers exit immediately).
- **Findings:** 1 lead (`Q44-G-0028-01`); minor non-security resource leaks in short-lived processes noted above.

## (i) Historical QSB & Duplicate Check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-qrexec`, `qrexec-daemon-common`, `qrexec-daemon`, `qrexec-client`, `handshake_and_go`, `handle_failed_exec`, and `QSB-*`.
  - Historical QSBs checked for completeness/regressions in this file:
    - `QSB-038` (qube name handling / policy bypass): `target_refers_to_dom0`, `connect_unix_socket`, and `qrexec_execute_vm` use canonical policy-normalized names/UUIDs; no regression.
    - `QSB-087` (log injection): `cmdline_for_logging` (`lines 461, 465`) and `command->service_name`/`arg` (`line 534`) come from `sanitize_name` (`[a-zA-Z0-9_.-+]`) for guest requests; no regression.
    - `QSB-089` (memory corruption in service request handling): fixed-size protocol reads and bounds checks intact in `qrexec-daemon-common.c`.
  - Prior tracker / submission check:
    - `LEAD Q44-G-0028-01` (`handshake_and_go:579` `cmd->cmdline` NULL dereference) was previously identified on the `run_qrexec_to_dom0` path in tracker advisories `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`line 85`) and `ADV:31-MEDIUM-dom0-pacat-vchan-proxy-qrexec-pciback-scsiback-and-libxl-qmp` (`lines 54, 89, 126`, ID `QREXEC-02`), and fixed in tracker patch `patches/verified/userspace-c/11331a-qubes-core-qrexec-daemon-safety-main.patch` (plus `patches/qubes-core-qrexec.patch`). Per `ADV:31` line 126, the NULL dereference fix was **not submitted upstream** because `r43` (4.3.2) is unaffected, so it remains **unfixed in `r44` (`main`)**.
    - Additionally, the second unconditional caller path (`qrexec-client.c:383-423` passing `cmd = NULL` to `handshake_and_go(&params, NULL)` for `qrexec-client -l`) was not documented in `ADV:16`/`ADV:31`, though the same `cmd ? cmd->cmdline : ...` guard addresses both paths.
- **Findings:** 1 lead (`Q44-G-0028-01`), tracked internally in `ADV:16`/`ADV:31` (unsubmitted upstream, unfixed in `r44`), plus a newly noted unconditional `qrexec-client -l` trigger path.
