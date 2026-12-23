# Bug-Class Sweep Checklist: Q43-D-0018

- **Chunk:** `Q43-D-0018` (`tree r43`, class `R43D`)
- **Scope:** `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1696` (817 lines, 14 functions)
- **Comparison:** `r44` (`qubes-core-qrexec/daemon/qrexec-daemon.c:880-1689`); only parameter cleanup removing redundant `remote_domain_id`/`remote_domain_name` params from `handle_execute_service` and `handle_execute_service_child` differs.

## (a) C Memory & Integer Safety

- **Checked:**
  - `parse_policy_response` (`qrexec-daemon.c:881-997`):
    - Checked `result_bytes < 1` guard (`897`) against `qubes_read_all_to_malloc()` (`libqrexec/ioall.c:102-199`): `ioall.c:125` zeroes `*len = 0` before any failure return of `NULL`, so `result_bytes < 1` catches `NULL` safely before `strlen(response)` (`903`) or `response[result_bytes - 1]` (`908`).
    - Checked `target_uuid=` offset `current_response + 12` (`936`): `sizeof("target_uuid=") - 1 == 12`, exact match.
    - Checked `strdup()` return checks (`925, 931, 937, 954, 960, 969`): all call `abort()` on `NULL`.
    - **Minor defense-in-depth defect:** line `893` initializes `*user = *target_uuid = *target = *requested_target = *service_name = NULL;` but omits `*policy_source = NULL;`. Caller `handle_execute_service_child` (`1201`) initializes `policy_source = NULL`, so the first call is safe, but if a first call parses `policy_source=` before failing `RESPONSE_MALFORMED`, a fallback call at line `1161` inherits the non-NULL pointer.
    - Memory leaks of `result` and `strdup`'d strings on `bad_response` occur only inside short-lived forked `handle_execute_service_child` processes.
  - `send_request_to_daemon` (`qrexec-daemon.c:1002-1038`):
    - `asprintf` return checked `< 0` (`1022`); total formatted length bounded by ~65.3 KiB (fits safely in `int`); partial-send loop checks `bytes_sent > command_size - i` (`1029`) and `bytes_sent < 0` (`1031`).
  - `connect_daemon_socket` (`qrexec-daemon.c:1052-1164`):
    - `qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes)` (`1088, 1147`): caps responses at 4095 bytes; `size_t result_bytes` is initialized by `qubes_read_all_to_malloc`.
    - `remote_domain_id_str[10]` (`1126-1128`): dead buffer formatted with `snprintf` and never passed to `execl`.
  - `handle_execute_service_child` (`qrexec-daemon.c:1182-1279`):
    - `asprintf` returns checked (`1251, 1269`); `(size_t)service_length + 1` passed to `qrexec_execute_vm` (`1273`), which checks `service_length < 2 || service_length > MAX_QREXEC_CMD_LEN (65535)` (`qrexec-daemon-common.c:114`).
  - `handle_connection_terminated` (`qrexec-daemon.c:1321-1340`):
    - `connect_port` (`uint32_t`) checked unsigned against `[VCHAN_BASE_DATA_PORT (513), VCHAN_BASE_DATA_PORT + MAX_CLIENTS (769))` (`1329-1330`), guaranteeing `port - VCHAN_BASE_DATA_PORT` in `[0, 255]`. Minor `%d` format on `uint32_t` in log (`1331`).
  - `sanitize_message_from_agent` (`qrexec-daemon.c:1342-1399`) & `handle_message_from_agent` (`qrexec-daemon.c:1452-1596`):
    - Checked QSB-089 underflow fix: `len <= sizeof(struct trigger_service_params3)` (`1358`) and `len <= sizeof(struct trigger_service_params4)` (`1374`) strictly require `len >= sizeof + 1`, so `hdr.len - sizeof(*untrusted_params3/4) - 1` (`1511, 1557`) cannot underflow; upper bound `<= MAX_SERVICE_NAME_LEN (65000)` prevents overflow.
    - Checked `ENSURE_NULL_TERMINATED` (`1434, 1477-1478, 1514, 1559-1560`): all targets are fixed `char[]` struct arrays (never pointers), so `sizeof(x) - 1` writes the final byte of the array.
    - Checked embedded-NUL & terminator validation (`1518-1526, 1565-1573`): verifies `service_name[service_name_len] == 0` and `strlen == service_name_len`.
    - Checked `malloc`/`free` paths on `untrusted_params3` and `untrusted_params4` (`1503-1541, 1548-1589`): freed on recv error, validation error (`fail3`/`fail4`), and normal return.
    - Checked `validate_request_id` (`1401-1432`): scans all 32 bytes, rejects missing NUL and any non-NUL trailing byte; minor signed `char` promoted to `%u` in error log (`1418, 1426`).
    - Checked `send_service_refused` (`795-810`, called from `1294, 1482, 1486, 1539, 1586`): sends 8-byte `msg_header` (2x `uint32_t`, no padding) and 32-byte `service_params` (all received from guest), no uninitialized dom0 stack leak.
- **Found:** No memory corruption or integer overflow/underflow in lines 880-1696; single-shot `libvchan_recv`/`libvchan_send` vs `MAX_SERVICE_NAME_LEN` mismatch feeds **LEAD Q43-D-0018-02**, and `4096`-byte response cap feeds **LEAD Q43-D-0018-03**.

## (b) Shared Memory & Double-Fetch

- **Checked:**
  - `handle_message_from_agent` (`1458, 1472, 1506, 1552`) and `handle_connection_terminated` (`1325`): copy all data out of the Xen vchan grant ring via `libvchan_recv` into private dom0 stack (`untrusted_hdr`, `untrusted_params`) or private heap (`untrusted_params3`, `untrusted_params4`) buffers before validation (`sanitize_message_from_agent`, `validate_request_id`, `validate_service_name`), eliminating guest shared-ring double-fetch TOCTOU in `qrexec-daemon.c`.
  - `handle_agent_restart` (`1648`): calls `libvchan_client_init(remote_domain_id, VCHAN_BASE_PORT)` which maps whatever grant ring order (`read_order`/`write_order`) the untrusted guest advertises in XenStore, with **no validation of the ring size**.
- **Found:** Lack of control vchan ring-size validation in `handle_agent_restart:1648` (and `init:395,404`) lets a compromised guest enlarge its control ring (e.g., to 64 KiB) and send >4 KiB `MSG_TRIGGER_SERVICE3/4` messages that pass `handle_message_from_agent` and permanently crash a victim qube's stock 4096-byte-ring `qrexec-daemon` (**LEAD Q43-D-0018-02**).

## (c) Path, Filename & Filesystem Safety

- **Checked:**
  - `connect_daemon_socket` (`1066-1071`): connects only to fixed constant `QREXEC_SOCKET_PATH` (`"/run/qubes/policy.sock"`).
  - `handle_execute_service_child` (`1236-1276`) & `do_exec` (`1167-1180`):
    - `target_service_name` is sanitized to `[a-zA-Z0-9_.+-]` (no `/` or NUL).
    - Checked `.` and `..` as `service_name` in `libqrexec/exec.c:find_file` (`370-445`) and `find_qrexec_service` (`892`): `euidaccess("/etc/qubes-rpc/..", X_OK)` returns `0` on a directory, but `execve` on a directory always fails with `EACCES` (and no default policy allows `.` or `..`).
    - `selected_target` passed to `qrexec_execute_vm` comes from dom0 policy response (`target` or `target_uuid`), not raw guest path.
  - `handle_agent_restart` (`1609, 1669`): unlinks and recreates `qrexec.<domid>` / `qrexec.<domname>` / `qrexec.uuid:<uuid>` inside `socket_dir` (`/var/run/qubes`, already `chdir`'d in `init`), using dom0-supplied `remote_domain_id`, `remote_domain_name`, `remote_domain_uuid`.
- **Found:** Clean.

## (d) Protocol Framing & Escaping

- **Checked:**
  - `send_request_to_daemon` (`1011-1021`): constructs newline-delimited `key=value` request (`source=`, optional `requested_source=`, `intended_target=`, `service_and_arg=`, terminated by `\n\n`). Verified `sanitize_name` (`861-879`) strips `\n`, `\r`, `=`, spaces, and all control bytes from `requested_source_domain`, `target_domain`, and `service_name` before reaching `send_request_to_daemon`. Verified `service_and_arg=` + `MAX_SERVICE_NAME_LEN` (`16 + 65000 + 1 = 65017`) stays under Python `asyncio.StreamReader` default 65536-byte line limit in `qrexec_policy_daemon.py:92`.
  - `parse_policy_response` (`881-997`): rejects embedded NULs (`903`), duplicate keys, missing `=` lines, and unexpected allow/deny field combinations; echoed guest fields (`requested_target`, `service`) contain no `\n` or `=`.
  - **Response truncation / framing mismatch (`connect_daemon_socket:1088, 1147`):** `qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes)` rejects any policy response `>= 4096` bytes as `NULL`/`0` -> `RESPONSE_MALFORMED`. For `RemoteVM` targets (`qrexec/policy/parser.py:849`), `service=<transport>+<target>+<service><arg>` can reach ~65 KB, and when `policy_source=` pushes the daemon response across the 4095-byte boundary, `connect_daemon_socket` falls back to `qrexec-policy-exec` (which omits `policy_source=` and fits in <= 4095 bytes).
  - **Control vchan framing mismatch (`sanitize_message_from_agent:1364,1379`, `handle_message_from_agent:1506,1552`, `handle_execute_service_child:1265-1276`):** `MAX_SERVICE_NAME_LEN` (`65000`) exceeds the 4096-byte control vchan ring created by honest `qrexec-agent` (`agent/qrexec-agent.c:411`), while both `libvchan_recv` and `libvchan_send` fail with `-1` when `size > (1U << ring.order)`.
- **Found:** **LEAD Q43-D-0018-02** (control vchan framing mismatch enabling cross-qube `qrexec-daemon` crash) and **LEAD Q43-D-0018-03** (4096-byte policy response truncation actively triggering `requested_source_domain`-dropping fallback).

## (e) Command & Option Injection (Shell/C/Python)

- **Checked:**
  - `connect_daemon_socket` (`1130-1135`): uses `execl(policy_program, "qrexec-policy-exec", "--", remote_domain_name, target_domain, requested_service_name, NULL)`. Leading `--` prevents `-`-prefixed `target_domain` or `requested_service_name` from being parsed as options (`--assume-yes-for-ask`, `--just-evaluate`, `--path`).
  - `do_exec` (`1167-1180`) & `handle_execute_service_child` (`1246-1260`): `cmd` always begins with `"QUBESRPC "`, so `parse_qubes_rpc_command` (`libqrexec/exec.c:568-629`) guarantees `cmd->service_descriptor != NULL` and `execute_parsed_qubes_rpc_command` (`libqrexec/exec.c:683`) never invokes `do_fork_exec(NULL, ...)`. Thus `/bin/bash -c` (`1177`) is unreachable from guest calls, and `exec_qubes_rpc2(..., false)` (`libqrexec/exec.c:130-163`) uses `execve()` directly with sanitized tokens and strips inherited `QREXEC_*` env vars (except `_SERVICE_PATH` and `_AGENT_PID`).
  - `validate_service_name` (`1436-1449`) & `validate_request_id` (`1401-1432`): reject shell metacharacters, `$` (QSB-038), spaces in service/domain names, and control bytes.
- **Found:** Clean.

## (f) Policy, Authorization & State Machine

- **Checked:**
  - `connect_daemon_socket` (`1080-1163`): when `qrexec-policy-daemon` is unreachable (`connect_result != 0`) OR returns `RESPONSE_MALFORMED` (including `>= 4096`-byte responses truncated by `qubes_read_all_to_malloc` at line `1088`), `connect_daemon_socket` falls back to `qrexec-policy-exec` (`1130-1135`), which **silently omits `requested_source_domain`**. Policy is then evaluated as `remote_domain_name` (the relay VM) instead of the `RemoteVM`.
  - `handle_execute_service_child` (`1223-1228`): when `policy_source` is `NULL`, unconditionally falls back to `source_domain = remote_domain_name` even when `requested_source_domain` was non-empty (failing open on both `connect_daemon_socket` fallback and `parser.py:792-804` dom0-target `policy_source` omission).
  - `handle_execute_service_child` (`1236`): checks `target_refers_to_dom0(target)` (`dom0`, `@adminvm`, `uuid:00000000-0000-0000-0000-000000000000`); non-dom0 targets use `target_uuid` when present.
  - `handle_agent_restart` (`1630-1635`): clears `policy_pending[i].pid = 0` and `policy_pending_max = -1` without killing running `handle_execute_service_child` processes. After reconnect, pre-restart children can both outlive the `MAX_CLIENTS` cap indefinitely and later deliver `MSG_SERVICE_CONNECT` matching a newly-reused `request_id` in the reset `policy_pending[]` table.
- **Found:** **LEAD Q43-D-0018-01** (`handle_agent_restart` state reset without killing pending children) and **LEAD Q43-D-0018-03** (`connect_daemon_socket` `requested_source_domain` drop + `handle_execute_service_child` fail-open).

## (g) Network & Firewall

- **Checked:** `qrexec-daemon.c` handles local Xen vchan and dom0 `AF_UNIX` IPC only; it does not configure network interfaces, nftables/iptables rules, conntrack, routing, or DNS. Checked bidirectional IPC boundaries instead: guest->dom0 (`vchan`), dom0->policy (`AF_UNIX` `/run/qubes/policy.sock`), and dom0->target-qube (`AF_UNIX` `/var/run/qubes/qrexec.*` -> target `vchan`).
- **Found:** No network/firewall rules in chunk; cross-boundary IPC asymmetry between caller and target control vchans documented under **LEAD Q43-D-0018-02**.

## (h) Error Paths & Resource Exhaustion

- **Checked:**
  - `handle_agent_restart` (`1630-1635`): zeroes `policy_pending[i].pid = 0` and resets `policy_pending_max = -1` without terminating live child processes, and reconnects at line `1648` with no rate limit. Because `handle_execute_service` (`1291`) relies solely on `policy_pending[]` to cap concurrent children at `MAX_CLIENTS (256)`, a compromised guest can repeatedly trigger 256 blocking requests (e.g., default `ask` services like `qubes.Filecopy`/`qubes.OpenURL`) and disconnect/reconnect its control vchan to spawn unbounded dom0 processes, exhaust shared `qrexec-policy-daemon` file descriptors (`EMFILE`, denying qrexec system-wide and triggering unbounded `qrexec-policy-exec` Python forks -> dom0 OOM), and flood `qrexec-policy-agent` with unbounded `set_keep_above` GTK dialogs (**LEAD Q43-D-0018-01**).
  - `handle_execute_service_child` (`1192-1199`): closes FDs >= 3 via `SYS_close_range` (fallback `3..255`), preventing FD leaks into children/RPC services.
  - `connect_daemon_socket` (`1148-1153`): `waitpid` loop loops on `!WIFEXITED(status)`, so a signal-killed `qrexec-policy-exec` triggers a second `waitpid` failing with `ECHILD` and exits `QREXEC_EXIT_PROBLEM` (fail-closed; already covered in `QubesOS/qubes-core-qrexec#256`).
  - `connect_daemon_socket` (`1161`): passes `daemon=true` instead of `false` to `parse_policy_response` on the `qrexec-policy-exec` fallback path (misleading error log only).
  - `handle_execute_service` (`1305-1308`): installs `atexit(null_exit)` and restores `SIGTERM` to `SIG_DFL`; inherits blocked `SIGCHLD` (from `main:1758`) and `SIG_IGN` `SIGPIPE` (from `init:444`), both handled safely by `libqrexec/process_io.c:141-144,299-301` (`ppoll` unblocks `SIGCHLD`) and `libqrexec/exec.c:279` (`do_fork_exec` restores `SIGPIPE`).
- **Found:** **LEAD Q43-D-0018-01** (unbounded dom0 process / `qrexec-policy-daemon` FD / GUI dialog exhaustion via `handle_agent_restart`).

## (i) Historical QSB & Duplicate Check

- **Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:**
  - **QSB-038 (2018)** (`$` shell parameter expansion in `sanitize_name` + shell exec in `do_exec`): verified fixed and complete in `r43` — `$` is excluded from `sanitize_name` (`861-879`), and `do_exec` (`1167-1180`) uses `exec_qubes_rpc2(..., false)` without shell for all guest RPC calls.
  - **QSB-087 (2022)** (unsanitized log injection): verified fixed in chunk — `validate_request_id` (`1401-1432`) logs only numeric byte values, `sanitize_name` strips control bytes from domains and service names before policy/logging.
  - **QSB-089 (2023)** (off-by-one `len < sizeof(trigger_service_params3)` allowing `service_name_len == 0` heap OOB write): verified fixed and complete in both `MSG_TRIGGER_SERVICE3` (`1358, 1511`) and `MSG_TRIGGER_SERVICE4` (`1374, 1557`), which strictly require `len > sizeof(...)` and verify NUL-termination at `service_name_len`.
  - **Tracker `ADV:25` / `h01 L2` (`h01-qrexec-c-result.json`)**: noted `handle_agent_restart()` clearing `policy_pending` without killing children ONLY for low-severity stale `SOCKET<fd>` ident-matching race; did NOT report the **LEAD Q43-D-0018-01** `MAX_CLIENTS=256` fork-cap bypass / shared `qrexec-policy-daemon` FD exhaustion (`EMFILE`) / dom0 OOM & `policy.Ask` flood.
  - **Tracker `QubesOS/qubes-core-qrexec#261` (`proofs/QubesOS__qubes-core-qrexec__261-v3`, closed unmerged)**: reported >4 KiB argument crashing the *calling* qube's own `qrexec-daemon`, and explicitly assumed (untested) that one qube cannot kill another qube's `qrexec-daemon` on stock Qubes 4.3.2. **LEAD Q43-D-0018-02** refutes that assumption via an attacker-enlarged 64 KiB control vchan ring (`handle_agent_restart:1648`).
  - **Tracker `ADV:41` (`S6-03`) & `ADV:20`**: `ADV:41` reported the daemon-down `connect_daemon_socket` fallback dropping `requested_source_domain` (not sent/merged upstream; still present in `r43` and `r44`), and `ADV:20` reported `parser.py` omitting `policy_source=` for dom0 targets. **LEAD Q43-D-0018-03** additionally identifies the **active healthy-daemon trigger** via the `4096`-byte `qubes_read_all_to_malloc` cap (`1088`) vs `policy_source=` length delta, and the fail-open fallback at `handle_execute_service_child:1223-1228`.
  - **Tracker `QubesOS/qubes-core-qrexec#256` / `QubesOS/qubes-issues#11331`**: covers `handle_cmdline_body_from_client:603-615` OOB read and `reap_children:822-823` signal-killed slot leak (outside chunk lines 880-1696) plus `connect_daemon_socket:1148-1153` `waitpid` `WIFSIGNALED` handling (already reported, not duplicated as a separate lead).
