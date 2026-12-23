# Chunk Q44-G-0031 Bug-Class Audit Checklist

Chunk: `Q44-G-0031` (`r44`, class `G`, 810 lines, 14 functions)
File: `qubes-core-qrexec/daemon/qrexec-daemon.c:880-1689`

## a. C memory & integer safety
- **Checked**:
  - `parse_policy_response` (`qrexec-daemon.c:881-997`): verified `result_bytes < 1` guard (896) protects `strlen(response)` (900) and `result_bytes - 1` (908) when `qubes_read_all_to_malloc` (`libqrexec/ioall.c:102-197`) returns `NULL` with `*len = 0`. Verified `sizeof("target_uuid=") - 1 == 12` matches `+ 12` (938). Verified all `strdup()` NULL checks call `abort()`.
  - `send_request_to_daemon` (`qrexec-daemon.c:1002-1038`): verified `asprintf` `< 0` check (1022), total request size <= ~65.3 KiB << `INT_MAX`, `send()` loop checks `bytes_sent > command_size - i` and `< 0` with `MSG_NOSIGNAL` (1026-1035), and `free(command)` (1037).
  - `connect_daemon_socket` (`qrexec-daemon.c:1052-1164`): verified `qubes_read_all_to_malloc(daemon_socket, 64, 4096, &result_bytes)` (1088, 1148), `remote_domain_id_str[10]` (1123, formatted and unused), and `waitpid` loop (1150-1155, fails closed with `ECHILD` if signaled).
  - `handle_execute_service_child` (`qrexec-daemon.c:1182-1277`): verified `asprintf` return checks (1250, 1267) and `(size_t)service_length + 1` bounds (checked against `MAX_QREXEC_CMD_LEN` in `qrexec-daemon-common.c:114`).
  - `handle_connection_terminated` (`qrexec-daemon.c:1317-1336`): verified unsigned `uint32_t connect_port` bounds check `[VCHAN_BASE_DATA_PORT, VCHAN_BASE_DATA_PORT + MAX_CLIENTS)` (1325-1330) before array indexing in `release_vchan_port` (549-558).
  - `sanitize_message_from_agent` (`qrexec-daemon.c:1338-1395`): verified `len <= sizeof(struct trigger_service_params3/4)` precedes `len - sizeof(...) > MAX_SERVICE_NAME_LEN` (1356-1360, 1372-1376), preventing unsigned underflow. Exact length checks for v2 (1346) and `MSG_CONNECTION_TERMINATED` (1382).
  - `validate_request_id` (`qrexec-daemon.c:1397-1428`): verified 32-byte loop bound, mandatory NUL terminator, and non-NUL trailing byte rejection (no uninitialized/padding leaks). Minor cosmetic `%u` printing of signed `char` at 1413, 1421.
  - `handle_message_from_agent` (`qrexec-daemon.c:1448-1589`): verified `malloc(hdr.len)` matches `libvchan_recv(..., hdr.len)` (1498-1505, 1543-1550) with `hdr.len <= 65160` fitting in `int`; verified `service_name_len = hdr.len - sizeof(...) - 1` cannot underflow; verified trailing NUL check precedes `strlen()` and rejects embedded NULs (1513-1521, 1559-1567); verified `free()` on all paths; verified all 5 `ENSURE_NULL_TERMINATED` uses target fixed `char[N]` arrays.
  - `usage` (`qrexec-daemon.c:1676-1689`): constant format strings, `%s` for `argv0`.
- **Findings**:
  - Minor defense-in-depth bug in `parse_policy_response` (893): `*policy_source` omitted from `NULL` initialization (not guest-triggerable because trusted `qrexec-policy-daemon` only appends `policy_source=` at the end of valid `allow` replies).
  - **LEAD Q44-G-0031-03**: `connect_daemon_socket` (1088, 1148) hardcodes `max_bytes = 4096` in `qubes_read_all_to_malloc`, smaller than valid RemoteVM `service=` policy responses (up to 65000+ bytes), causing `ENOBUFS` -> `RESPONSE_MALFORMED` -> fallback to `qrexec-policy-exec` without `requested_source_domain`.
  - **LEAD Q44-G-0031-02**: `handle_execute_service_child` (1261-1275) forwards >4096-byte `cmd` (accepted up to 65000 bytes by `sanitize_message_from_agent` when caller widens its control vchan ring) into `qrexec_execute_vm()`, causing single-shot `libvchan_send()` in the target qube's `qrexec-daemon` (681) to return `-1` and exit on the target's stock 4 KiB control ring.

## b. Shared memory & double-fetch
- **Checked**:
  - `handle_message_from_agent` (`qrexec-daemon.c:1454-1587`) and `handle_connection_terminated` (`qrexec-daemon.c:1321-1335`): every guest message is copied out of Xen vchan grant rings via `libvchan_recv()` into private dom0 stack (`untrusted_hdr`, `untrusted_params`) or heap (`untrusted_params3`, `untrusted_params4`) memory before any validation or use.
- **Findings**: Clean; no guest-shared memory double-fetch or TOCTOU in this chunk.

## c. Path, filename & filesystem safety
- **Checked**:
  - `connect_daemon_socket` (`qrexec-daemon.c:1066-1070`): hardcoded dom0 path `QREXEC_SOCKET_PATH` (`/run/qubes/policy.sock`).
  - `validate_service_name` (`qrexec-daemon.c:1432-1445`): calls `sanitize_name(untrusted_service_name, "+")` (861-879), replacing `/` with `_`. Checked `.` and `..` in `libqrexec/exec.c:find_file` (356-451) and `find_qrexec_service` (776-929): `/etc/qubes-rpc/..` resolves to directory `/etc`; `execve` fails closed (`EACCES`), `qubes_toml_config_parse` fails closed (`EISDIR`), and no default policy matches `.` or `..`.
  - `handle_agent_restart` (`qrexec-daemon.c:1598, 1662`): `unlink_qrexec_socket` and `create_qrexec_socket` operate inside `socket_dir` using trusted dom0 `xid`, `remote_domain_name`, and `remote_domain_uuid`.
- **Findings**: Clean; no path traversal, symlink race, or unsafe file creation.

## d. Protocol framing & escaping
- **Checked**:
  - `send_request_to_daemon` (`qrexec-daemon.c:1010-1021`): constructs newline-delimited `key=value` request for `/run/qubes/policy.sock`. All guest fields (`requested_source_domain`, `target_domain`, `service_name`) are restricted by `sanitize_name` to `[A-Za-z0-9_.-]` plus `@:` or `+`, preventing `\n`, `\r`, `=`, NUL, or whitespace injection.
  - `parse_policy_response` (`qrexec-daemon.c:900-983`): rejects embedded NULs, duplicate keys, lines lacking `=`, and non-allow/deny responses.
  - `handle_execute_service_child` (`qrexec-daemon.c:1244-1267`): constructs space-delimited `QUBESRPC` strings; none of `target_service_name`, `source_domain`, `target_domain` (`requested_target` validated by `VMToken`), or `user` can contain spaces, so `strtok_r(..., " ")` in `exec_qubes_rpc2` (`libqrexec/exec.c:115-132`) always parses exact token counts.
- **Findings**: Clean for injection/escaping; response framing cap (`4096`) in `connect_daemon_socket` is covered under LEAD Q44-G-0031-03.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `connect_daemon_socket` (`qrexec-daemon.c:1129-1135`): passes `"--"` before untrusted `target_domain` and `requested_service_name` to `execl(policy_program, "qrexec-policy-exec", "--", ...)`, preventing flag injection.
  - `do_exec` (`qrexec-daemon.c:1167-1180`): traced `register_exec_func(&do_exec)` (1251) -> `run_qrexec_to_dom0` (`qrexec-daemon-common.c:528-539`) -> `execute_parsed_qubes_rpc_command` (`libqrexec/exec.c:677-703`) -> `do_fork_exec` (249-300) -> `exec_qubes_rpc2` (63-220). Because `cmd` always starts with literal `"QUBESRPC "`, `prog` is always non-NULL and `exec_qubes_rpc2` never returns; `execl("/bin/bash", "bash", "-c", cmd, NULL)` at 1176 is unreachable from `qrexec-daemon`.
- **Findings**: Clean; no shell, command, option, or environment injection.

## f. Policy, authorization & state machine
- **Checked**:
  - `connect_daemon_socket` (`qrexec-daemon.c:1052-1164`): examined primary `policy.sock` path and `qrexec-policy-exec` fallback path against `qrexec_policy_daemon.py`, `qrexec_policy_exec.py`, and `qrexec/policy/parser.py`.
  - `handle_execute_service` (`qrexec-daemon.c:1279-1314`): verified `SIGCHLD` is blocked across `fork()` and `policy_pending` assignment (`main` line 1748).
  - `handle_agent_restart` (`qrexec-daemon.c:1594-1664`): examined cleanup of `clients[]`, `used_vchan_ports[]`, `policy_pending[]`, signal handlers, and protocol version renegotiation (`handle_agent_hello`).
  - `handle_connection_terminated` (`qrexec-daemon.c:1317-1336`): verified interaction with `release_vchan_port()` and `run_qrexec_to_dom0()`.
- **Findings**:
  - **LEAD Q44-G-0031-03**: `connect_daemon_socket` (1129-1135) drops `requested_source_domain` on fallback to `qrexec-policy-exec`, evaluating relayed RemoteVM calls as the relay VM (`remote_domain_name`) and spoofing `QREXEC_REMOTE_DOMAIN` to targets.
  - **LEAD Q44-G-0031-01**: `handle_agent_restart` (1621-1625) clears `policy_pending[i].pid = 0` without killing running policy children, breaking the `MAX_CLIENTS` (256) concurrency invariant and allowing stale children to survive reconnect and collide with reused `request_id`s.

## g. Network & firewall
- **Checked**: Confirmed `qrexec-daemon.c:880-1689` contains no netfilter/nftables/interface/routing/DNS/proxy code; all I/O is Xen vchan and local dom0 `AF_UNIX` sockets.
- **Findings**: Clean (not applicable to this chunk).

## h. Error paths & resource exhaustion
- **Checked**:
  - `handle_agent_restart` (`qrexec-daemon.c:1594-1664`) + `qrexec_policy_daemon.py` + `qrexec/server.py` + `qrexec_policy_agent.py` + `handle_connection_terminated` (`qrexec-daemon.c:1317-1336`).
  - `handle_execute_service_child` (`qrexec-daemon.c:1182-1277`) FD closure (`SYS_close_range` + `MAX_FDS` fallback at 1189-1196) and cross-qube `qrexec_execute_vm` forwarding (1261-1275).
  - `handle_message_from_agent` (`qrexec-daemon.c:1495-1584`) heap frees on error paths.
  - `connect_daemon_socket` (`qrexec-daemon.c:1080-1163`) socket closure and `qrexec-policy-exec` fallback amplification.
- **Findings**:
  - **LEAD Q44-G-0031-01**: Unbounded dom0 process, shared `qrexec-policy-daemon` FD (`EMFILE` breaking qrexec system-wide for all qubes), `policy.Ask` GTK window, fallback Python `qrexec-policy-exec`, and (with `handle_connection_terminated`) dom0 RPC handler exhaustion by any untrusted guest cycling control vchan reconnects on port 512.
  - **LEAD Q44-G-0031-02**: Cross-qube persistent DoS killing a victim qube's `qrexec-daemon` in dom0 via >4096-byte `service_name` sent from a compromised caller with a widened (>4 KiB) control vchan server ring.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - **QSB-038 (2018)** (`qrexec-daemon.c` name validation): verified `sanitize_name`, `validate_service_name`, and `validate_request_id` remain intact.
  - **QSB-087 (2022)** (log injection): verified `validate_request_id` allowlist and `sanitize_name` prevent log/control-byte injection in this chunk.
  - **QSB-089 (2023)** (service request memory corruption): verified `sanitize_message_from_agent` and `handle_message_from_agent` have no integer underflow or OOB read/write.
  - **ADV:25 / `qubes-issues#11377` / closed `qubes-core-qrexec#261`**: tracked only caller self-DoS on >4 KiB argument and assumed stock dom0 prevents killing another qube's `qrexec-daemon`. **LEAD Q44-G-0031-02** shows a compromised caller can kill a victim qube's `qrexec-daemon` on stock dom0 by widening its own control vchan server ring.
  - **ADV:25 (`handle_agent_restart`)**: mentioned `policy_pending` reset without killing children only as a benign `SOCKET<fd>` ident collision. **LEAD Q44-G-0031-01** documents the default-config cross-boundary dom0/policy-daemon DoS and headless `handle_connection_terminated` amplifier.
  - **S6-03 (`patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qrexec-main.patch`)**: previously reported `connect_daemon_socket` dropping `requested_source_domain` on fallback (still unfixed in `r44` and `r43`) without an attacker trigger. **LEAD Q44-G-0031-03** adds two attacker-triggerable fallback mechanisms (the 4096-byte response cap overflow on RemoteVM `service=` echo and Lead 01 policy-daemon FD exhaustion).
  - **Out-of-chunk items noted in `qrexec-daemon.c` for completeness (not in `880-1689`)**: `handle_cmdline_body_from_client` OOB log read (610-612, `#11331`) and `reap_children` signaled-child slot leak (821-823, `#11399`, open `PR#256`).
