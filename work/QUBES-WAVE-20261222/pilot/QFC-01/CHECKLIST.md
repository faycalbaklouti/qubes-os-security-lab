# Bug-Class Audit Checklist - QC-01

Target chunk: `calib/QC-01/daemon/qrexec-daemon.c:571-1239` (18 functions, 669 lines, `qubes-core-qrexec`, blind calibration isolation).
Outside-chunk helpers in the same file (`calib/QC-01/daemon/qrexec-daemon.c:1-570`) were read only to trace callers, definitions, and input validation.

## a. C memory & integer safety
- **Off-by-one length check / zero-length allocation / heap buffer underflow & OOB traversal (LEAD QC-01-01):**
  - `calib/QC-01/daemon/qrexec-daemon.c:926` (`sanitize_message_from_agent`): checks `untrusted_header->len < sizeof(struct trigger_service_params3)` instead of `<=`. A guest sending `MSG_TRIGGER_SERVICE3` with `hdr.len == sizeof(struct trigger_service_params3)` passes validation.
  - `calib/QC-01/daemon/qrexec-daemon.c:990-1008` (`handle_message_from_agent`): computes `service_name_len = 0`, calls `malloc(0)` (non-NULL minimum heap chunk on glibc), `libvchan_recv(..., 0)` returns `0 == (int)0`, line `1005` writes `untrusted_service_name[service_name_len - 1] = 0` (unsigned `size_t` underflow to `SIZE_MAX`, writing NUL 1 byte before the heap allocation inside glibc `mchunk_size` metadata), and line `1008` passes the uninitialized, non-NUL-terminated 0-byte buffer to `sanitize_name()`, which reads and overwrites heap memory with `'_'` until a NUL byte is found and forwards the resulting string to `handle_execute_service()`.
- **Upper-bound integer math on `MSG_TRIGGER_SERVICE3`:**
  - `calib/QC-01/daemon/qrexec-daemon.c:930-934`: after line 926 guarantees `len >= sizeof(struct trigger_service_params3)`, subtraction `untrusted_header->len - sizeof(struct trigger_service_params3) > MAX_SERVICE_NAME_LEN` cannot underflow (unsigned `size_t` promotion). Cast `(int)service_name_len` at line `999` is safe assuming `MAX_SERVICE_NAME_LEN <= INT_MAX` (typically 65536).
- **Fixed-size array NUL termination:**
  - `calib/QC-01/daemon/qrexec-daemon.c:748,975-977,1003-1004`: `ENSURE_NULL_TERMINATED(x)` writes `x[sizeof(x)-1] = 0` on fixed `char[]` struct members (`service_name`, `target_domain`, `request_id.ident`). Safe.
- **Port bounds check:**
  - `calib/QC-01/daemon/qrexec-daemon.c:893-898` (`handle_connection_terminated`): checks `untrusted_params.connect_port < VCHAN_BASE_DATA_PORT || untrusted_params.connect_port >= VCHAN_BASE_DATA_PORT+MAX_CLIENTS` before `release_vchan_port()` indexes `used_vchan_ports[port-VCHAN_BASE_DATA_PORT]` and `vchan_port_notify_client[port-VCHAN_BASE_DATA_PORT]`. Safe for both signed and unsigned `connect_port`.
- **Format strings:**
  - Checked all `LOG`, `PERROR`, `asprintf`, `snprintf`, `fprintf` calls (`605, 615, 637, 642, 672, 677, 695, 784, 815, 838, 865, 871, 895, 911, 916, 922, 927, 932, 938, 943, 1114, 1134-1142, 1214, 1216`). All use constant format strings; untrusted/external strings always go through `%s`.
  - Minor type mismatch: `%d` used for likely `uint32_t` `hdr.type`/`hdr.len`/`info.version`/`connect_port` (`606, 615, 895`) - log formatting only, not a security defect.
- **Uninitialized padding leaked across domains:**
  - `calib/QC-01/daemon/qrexec-daemon.c:665-680` (`send_service_refused`): `struct msg_header` (`type`, `len`) has no padding; `params` (`struct service_params`) was populated by `libvchan_recv` from the same guest's own `request_id`. No dom0 stack/heap bytes leaked here. (Heap bytes ARE leaked via `LEAD QC-01-01` into dom0's policy daemon/logs.)
- **Use-after-free / double-free:**
  - Checked `command` (`784, 797`), `untrusted_service_name`/`service_name` (`991, 1010-1011, 1018`), `vchan` (`1066-1067, 1110-1112, 1235-1236`), `socket_dir`/`policy_program` (`1159, 1162`). No UAF or double-free found.
- **Partial read/write on vchan/sockets:**
  - `libvchan_recv` (`889, 957, 970, 995, 998`) and `libvchan_send` (`671, 676`) check exact return counts and exit on short I/O.
  - `read_all` (`574, 600, 610`) handles local client full reads.
  - `connect_daemon_socket` (`796, 803`): `send()` and `recv()` on `policy.sock` do not loop on partial transfers or `EINTR`, and `send()` does not verify `result == command_size` (non-security reliability issue; `free(command)` at `797` also precedes `PERROR` at `799`).
- **Out-of-chunk interaction noted while tracing callees:**
  - `handle_cmdline_message_from_client:588` passes `&hdr` without validating `hdr.len` to `handle_cmdline_body_from_client:483` (`int len = hdr->len-sizeof(params); char buf[len];`, trusted dom0 socket client).
  - `handle_cmdline_body_from_client:506` logs `policy_pending[i].params.ident` after the loop exits with `i > policy_pending_max` (an OOB read past `policy_pending[MAX_CLIENTS]` if `policy_pending_max == MAX_CLIENTS - 1`, which becomes reachable in combination with stale orphaned policy children from `LEAD QC-01-02`).

## b. Shared memory & double-fetch
- `calib/QC-01/daemon/qrexec-daemon.c:889,957,970,995,998`: all untrusted payloads from the Xen vchan grant ring are copied via `libvchan_recv()` into private dom0 stack/heap buffers (`untrusted_hdr`, `untrusted_params`, `untrusted_params3`, `untrusted_service_name`) before validation and sanitization; no double-fetch directly from shared guest memory occurs in this chunk.
- `calib/QC-01/daemon/qrexec-daemon.c:1202,1213,1226`: `libvchan_buffer_space`, `libvchan_is_open`, and `libvchan_data_ready` read ring state; guest-side manipulation of ring availability is handled by `libvchan` and only impacts scheduling/blocking (see `LEAD QC-01-03` for the unbounded `while (libvchan_data_ready(vchan))` loop).

## c. Path, filename & filesystem safety
- `calib/QC-01/daemon/qrexec-daemon.c:728-746` (`sanitize_name`): strips `/` and all control/non-ASCII bytes from `service_name`, `target_domain`, and `request_id.ident` (replaces with `_`). Note that `.` is allowed (required for Qubes service names like `qubes.Filecopy`), so literal `.` or `..` without `/` survives `sanitize_name` and relies on downstream validation in `qrexec-policy` / target `qrexec-agent`.
- `calib/QC-01/daemon/qrexec-daemon.c:766-769` (`connect_daemon_socket`): uses fixed constant `QREXEC_SOCKET_PATH` (`"/var/run/qubes/policy.sock"`).
- `calib/QC-01/daemon/qrexec-daemon.c:1062,1119` (`handle_agent_restart`): calls `unlink_qrexec_socket()` and `create_qrexec_socket(xid, remote_domain_name)` using dom0-supplied `socket_dir`, `xid`, and `remote_domain_name` (no guest-controlled path components).
- `calib/QC-01/daemon/qrexec-daemon.c:1158-1163` (`main`): `--socket-dir` and `--policy-program` come strictly from dom0 CLI arguments.

## d. Protocol framing & escaping
- `calib/QC-01/daemon/qrexec-daemon.c:784-790` (`connect_daemon_socket`): formats `domain_id`, `source`, `intended_target`, `service_and_arg`, and `process_ident` into newline-delimited `key=value\n` terminated by `\n\n`. All three guest-controlled strings are sanitized by `sanitize_name()` (`978-980, 1006-1008`), which disallows `\n`, `\r`, and `=`, preventing header/key injection into `policy.sock`.
- Embedded NUL bytes in guest fields terminate both `sanitize_name()` and downstream `%s`/`argv` consumers consistently (same prefix seen by policy evaluation and execution); `send_service_refused()` echoes raw 32-byte `request_id` only back to the originating guest.
- Checked `DEFAULT:` prefix collision (`handle_cmdline_body_from_client:545`): `sanitize_name` does not allow `:` in `request_id.ident` (`" "`) or `service_name` (`"+"`), so a guest cannot forge a `DEFAULT:` prefix via `ident` or `service_name`.
- `connect_daemon_socket:809-817`: checks exact `"result=allow\n"` / `"result=deny\n"` prefixes from trusted `qrexec-policy-daemon` and returns `-1` (fallback to `qrexec-policy-exec`, never silent allow) on anything else.

## e. Command & option injection (Shell/C/Python)
- `calib/QC-01/daemon/qrexec-daemon.c:873-879` (`handle_execute_service`): invokes `execl(policy_program, "qrexec-policy-exec", "--", remote_domain_id_str, remote_domain_name, target_domain, service_name, request_id->ident, NULL)`. Uses direct `execl` (no shell) and includes `"--"` option terminator so leading `-` in guest-controlled `target_domain`, `service_name`, or `request_id->ident` cannot be interpreted as flags.
- `handle_agent_restart:1109` calls `handle_agent_hello` -> `incompatible_protocol_error_message` (`189-209`, outside chunk), which runs `system(text)`. Inputs are dom0-trusted `domain_name` and integer `%d` `remote_version` (no guest string reaches `system()`).
- Environment variables: `QC-01` does not pass guest strings into environment variables.

## f. Policy, authorization & state machine
- **Orphaned policy children across agent restart bypass `MAX_CLIENTS` cap (LEAD QC-01-02):**
  - `calib/QC-01/daemon/qrexec-daemon.c:1084-1089` (`handle_agent_restart`): zeroes `policy_pending[i].pid = 0` and `policy_pending_max = -1` without sending `SIGTERM`/`SIGKILL` to active children or enforcing any restart rate limit or total active child cap.
  - Because `handle_agent_restart()` reconnects to the guest's vchan server (`1104-1120`), a guest can repeat `(send MAX_CLIENTS blocking policy calls -> close/reopen vchan)` indefinitely, spawning unbounded forked processes and `qrexec-policy-daemon` sockets / `ask` prompts / fallback `qrexec-policy-exec` Python processes in `dom0`.
  - Additionally, in `handle_execute_service:859-863`, the forked child inherits `SIGTERM -> sigterm_handler` (`SA_RESTART`) during `connect_daemon_socket()` instead of resetting `SIGTERM` to `SIG_DFL`, so even if `SIGTERM` were sent during `recv()`, the child would ignore it (or fall back to `qrexec-policy-exec` on `EINTR`).
- **Protocol version not updated on agent restart (functional bug, non-security):**
  - `calib/QC-01/daemon/qrexec-daemon.c:1109`: `if (handle_agent_hello(vchan, remote_domain_name) < 0)` discards the negotiated `actual_version` instead of assigning `protocol_version = handle_agent_hello(...)` (unlike `init():347`). Stale `protocol_version` does not expand attacker capability because the guest already chose the initial version at boot.
- **Client state machine (`571-645`, `1223-1232`):**
  - State transitions `CLIENT_INVALID -> CLIENT_HELLO -> CLIENT_CMDLINE -> CLIENT_RUNNING -> CLIENT_INVALID` are strictly ordered.
  - In `main():1223-1232`, `handle_new_client()` runs before `handle_message_from_agent()`, which runs before `handle_message_from_client(i)`; if `MSG_CONNECTION_TERMINATED` terminates a client in step 2, step 3 checks `clients[i].state != CLIENT_INVALID` and skips it safely.
- **Signal-killed policy child handling (functional bug, non-security):**
  - `calib/QC-01/daemon/qrexec-daemon.c:692` (`reap_children`): calls `status = WEXITSTATUS(status)` without checking `WIFEXITED(status)`. If a policy child is killed by a signal, `WEXITSTATUS(status)` is `0`, suppressing `send_service_refused()`. Fails closed (no service allowed); guest request simply hangs.

## g. Network & firewall
- Not applicable to `calib/QC-01/daemon/qrexec-daemon.c`: this daemon handles local Unix sockets and Xen vchan control/policy messages only; no IP/nftables/conntrack/DNS/firewall logic exists in this chunk.

## h. Error paths & resource exhaustion
- **Unbounded dom0 process / policy-daemon / prompt exhaustion via restart (LEAD QC-01-02):**
  - See `handle_agent_restart:1084-1089` above.
- **Unbounded agent receive loop starving dom0 event loop & `SIGTERM` (LEAD QC-01-03):**
  - `calib/QC-01/daemon/qrexec-daemon.c:1226-1227` (`main`): `while (libvchan_data_ready(vchan)) handle_message_from_agent();` has no per-iteration message limit and never checks `terminate_requested`. A guest flooding valid 16-byte `MSG_CONNECTION_TERMINATED` packets traps its `qrexec-daemon` at 100% dom0 CPU and starves `SIGTERM`, `reap_children()`, and local dom0 clients (`qvm-shutdown`/`qvm-run`) until `SIGKILL`.
- **FD leaks (minor dom0-local hygiene, non-security):**
  - `connect_daemon_socket:771-818`: `daemon_socket` is never closed before returning `-1`, leaking the open socket FD into `qrexec-policy-exec` on `execl()` fallback (`873`).
  - `handle_execute_service:856-857`: `for (i = 3; i < MAX_FDS; i++) close(i);` does not close FD `0`; in `--direct` mode (`init():314` closes FD `0` without reopening `/dev/null`), a `libvchan` FD can occupy FD `0` and be inherited by `qrexec-policy-exec`.
- **Vchan backpressure threshold & disconnect ordering (minor self-DoS / reliability only):**
  - `main:1202`: checks `libvchan_buffer_space(vchan) <= (int)sizeof(struct msg_header)` (8 bytes) instead of the full outgoing message size, so a guest that stops reading vchan can block `libvchan_send` in `handle_cmdline_body_from_client` or `send_service_refused` (affects only that guest's own `qrexec-daemon`).
  - `main:1198-1213`: `reap_children()` runs before `if (!libvchan_is_open(vchan))`; if a denied child exits just as the guest disconnects vchan, `send_service_refused()` calls `exit(1)` instead of allowing `handle_agent_restart()`.

## i. Historical QSB & duplicate check
- **Skipped under mandatory blind calibration isolation:** Per the session isolation rules for calibration chunk `QC-01`, `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/`, `/srv/lanes/qubeswave/trees/`, git history, and `qubesidx.py` were NOT accessed.
