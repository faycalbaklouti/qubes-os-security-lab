# Bug-Class Sweep Checklist: Q44-G-0030

Target chunk: `qubes-core-qrexec/daemon/qrexec-daemon.c:1-879` (tree `r44`, 879 lines, 23 functions).
Comparison tree `r43`: lines 1-879 of `qubes-core-qrexec/daemon/qrexec-daemon.c` are byte-for-byte identical between `r43` and `r44` (diff starts at line 1180 outside this chunk).

## a. C Memory & Integer Safety
- **Checked:**
  - `xasprintf` (`qrexec-daemon.c:153-163`): `__attribute__((format(printf, 1, 2)))`, checks `vasprintf` return `< 0` and calls `abort()`; only called with literal format strings and dom0 CLI args (`172, 194, 198`).
  - `unlink_qrexec_socket` (`qrexec-daemon.c:165-180`): passes `remote_domain_name` and `remote_domain_uuid` to `xasprintf`. Verified `main()` enforces `remote_domain_uuid != NULL` (`1735-1738`), so `%s` never receives NULL.
  - `create_qrexec_socket` (`qrexec-daemon.c:188-208`): guards `p[i] == NULL` (`196`). Minor ~16-byte heap leak of `socket_address` (`194`) on init/reconnect (dom0-local only, no security impact).
  - `incompatible_protocol_error_message` (`qrexec-daemon.c:212-233`): fixed `char text[1024]` populated via `snprintf(text, sizeof(text), ...)` (`220`); `domain_name` is capped at 31 bytes by `qubes.vm.validate_name` (`qubes/vm/__init__.py:50`), so truncation cannot occur under Qubes defaults.
  - `handle_agent_hello` (`qrexec-daemon.c:235-284`): `struct msg_header` (8B) and `struct peer_info` (4B) have no padding and all fields are initialized before `libvchan_send` (`269-280`), so no uninitialized stack bytes leak across domains. `info.version` (`uint32_t`) comparison against `QREXEC_PROTOCOL_VERSION` (4) converts to unsigned; values `>= 4` clamp safely to `4`, and values `0..1` are rejected (`255-263`). Note minor protocol quirk: `info.version = QREXEC_PROTOCOL_VERSION;` is commented out at line 271, echoing back the guest's `info.version`.
  - `init` (`qrexec-daemon.c:289-457`): `snprintf` checks `>= sizeof(qrexec_error_log_name)` (`362-365`); `atoi(startup_timeout_str)` clamps `<= 0` to `MAX_STARTUP_TIME_DEFAULT` (`302-307`), env var is dom0-controlled (`qubesd`).
  - `send_client_hello` (`qrexec-daemon.c:459-477`): initializes all fields of padding-free `msg_header` and `peer_info` (`464-466`).
  - `handle_new_client` / `terminate_client` (`qrexec-daemon.c:518-547`): `do_accept` exits on `< 0` (`libqrexec/unix-server.c:69-72`), `handle_new_client` checks `fd >= MAX_CLIENTS` (`521-524`) before indexing `clients[fd]`, so `fd` is always in `[0, 255]`.
  - `release_vchan_port` (`qrexec-daemon.c:549-558`): indexes `used_vchan_ports[port - VCHAN_BASE_DATA_PORT]` and `vchan_port_notify_client[port - VCHAN_BASE_DATA_PORT]`. Verified both callers enforce bounds: `handle_cmdline_body_from_client` (`647`, value from `allocate_vchan_port` in `[513, 768]`) and `handle_connection_terminated` (`1325-1330`, exits if `< 513` or `>= 769`). Passing `expected_remote_id == -1` (`VCHAN_PORT_UNUSED`) is a safe no-op because `vchan_port_notify_client[idx]` is already `-1` when `used_vchan_ports[idx] == -1`.
  - `handle_cmdline_body_from_client` (`qrexec-daemon.c:560-690`):
    - Length checks (`570-581`) guarantee `sizeof(*params) < hdr->len <= MAX_QREXEC_CMD_LEN` (`9..65535`), so `len = hdr->len - 8` is in `[1, 65527]`, avoiding `len == 0` underflow at `buf[len - 1]` (`595`).
    - `DEFAULT:` substitution (`660-678`): `strncmp(buf, "DEFAULT:", 8) == 0` with NUL-terminated `buf` ensures `len >= 9`, so `len - 7 >= 2` (no underflow). With `MAX_SERVICE_NAME_LEN = 65000` and normal Linux usernames (`<= 32` chars), expanded `hdr->len` remains below `65535`.
    - **FOUND (LEAD Q44-G-0030-02):** At lines `603-614`, when `MSG_SERVICE_CONNECT` matches no active entry in `policy_pending[0..policy_pending_max]`, the loop terminates with `i == policy_pending_max + 1` and line `612` logs `policy_pending[i].params.ident` instead of `buf`. When `policy_pending_max == MAX_CLIENTS - 1` (`255`), `i == 256` performs an out-of-bounds read past `policy_pending[256]` into adjacent `.bss` (`used_vchan_ports` / `vchan_port_notify_client`, filled with `0xff` bytes for `-1`), causing `%s` to read past the array into dom0 `.bss` memory (or abort under UBSan/ASan).
  - `send_service_refused` (`qrexec-daemon.c:795-810`): initializes padding-free `msg_header` (`798-799`) and echoes the guest's own 32-byte `service_params` (no padding, no dom0 memory disclosure).
  - `find_policy_pending_slot` (`qrexec-daemon.c:850-859`): bounded to `[0, MAX_CLIENTS - 1]`.

## b. Shared Memory & Double-Fetch
- **Checked:**
  - All guest data enters through `libvchan_recv()` copies into local stack/heap buffers (`handle_agent_hello:241,251`; outside chunk: `handle_connection_terminated:1321`, `handle_message_from_agent:1454,1468,1502,1546`). No direct pointer dereferences into Xen shared-memory grant rings occur in `qrexec-daemon.c`, eliminating double-fetch TOCTOU in this chunk.
  - **Interaction noted:** `handle_agent_hello` (`241,251,273,278`) relies on `libvchan_recv`/`libvchan_send` over the guest-owned control vchan ring without a timeout; a malicious guest controlling the ring producer/consumer indices or withholding `MSG_HELLO` bytes blocks `libvchan_recv`/`libvchan_send` indefinitely (see **LEAD Q44-G-0030-01**).
  - **Cross-component note (outside chunk):** In `handle_cmdline_body_from_client` (`677,680`), sending a payload larger than the 4096-byte control vchan ring (`qrexec-agent.c:411`) hits `size > (1U << xenvchan->write.order)` in `qubes-core-vchan-xen/vchan/io.c:264`, bypassing `libvchan_send`'s `death_xs` peer-death watch loop.

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `init` (`357-379`): `chdir(socket_dir)` (`/var/run/qubes`, dom0 root:qubes 0770); opens `/var/log/qubes/qrexec.<remote_domain_name>.log` with `umask(0007)` and mode `0660`. `remote_domain_name` is validated by dom0 `qubes.vm.validate_name` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, len <= 31), preventing `..` or `/` traversal.
  - `create_qrexec_socket` (`188-208`) and `unlink_qrexec_socket` (`165-180`): operate inside `/var/run/qubes` using dom0 CLI args (`remote_domain_id`, `remote_domain_name`, `remote_domain_uuid`). Temporary `umask(0)` (`191`) is restored to `0077` (`206`), protected by parent directory `/var/run/qubes` permissions. `get_server_socket` creates the socket with `SOCK_CLOEXEC` (`libqrexec/unix-server.c:36`).
  - `sanitize_name` (`861-879`): forbids `/` (replaces with `_`). Although `.` is allowed, downstream `qrexec/policy/parser.py` and `libqrexec/exec.c:find_file` prevent `..` directory execution (`lstat`/`S_ISREG`/`S_ISSOCK` checks).

## d. Protocol Framing & Escaping
- **Checked:**
  - `handle_agent_hello` (`241-254`): enforces exact `hdr.type == MSG_HELLO && hdr.len == sizeof(info)` and exact read sizes.
  - `handle_client_hello` (`717-745`): enforces `hdr.type == MSG_HELLO && hdr.len == sizeof(info)` and `info.version >= QREXEC_CLIENT_MIN_VERSION` (3).
  - `handle_cmdline_message_from_client` (`692-715`): allowlists only `MSG_EXEC_CMDLINE`, `MSG_JUST_EXEC`, `MSG_SERVICE_CONNECT`; `handle_cmdline_body_from_client` checks `buf[len - 1] == '\0'` (`595`).
  - `sanitize_name` (`861-879`): casts to `unsigned char *` (`864`) and restricts guest-supplied `service_name` (extra `+`) and `target_domain`/`source_domain` (extra `@:`) to strict ASCII `[a-zA-Z0-9_.-]` plus `extra_allowed_chars`, replacing CR/LF/NUL/spaces/control/non-ASCII bytes with `_`. Prevents newline framing injection in `send_request_to_daemon` (`1013`) and whitespace splitting in `QUBESRPC` command formatting (`1244, 1262`).

## e. Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `incompatible_protocol_error_message` (`qrexec-daemon.c:212-233`): formats a shell command string (`kdialog`/`zenity`) with `domain_name` and `remote_version` (`%d`) and calls `system(text)` (`232`). Under Qubes OS defaults, `qubes.vm.validate_name` restricts `domain_name` to `[a-zA-Z][a-zA-Z0-9_.-]*` (no quotes or shell metacharacters), and `qubesd.service` leaves `DISPLAY` unset so `kdialog`/`zenity` exits immediately. Noted as defense-in-depth fragility if `qrexec-daemon` is ever invoked directly outside `qubesd` with an unvalidated domain name or with `DISPLAY` set (where a guest sending `info.version = 1` can open a blocking dom0 dialog).
  - `sanitize_name` (`861-879`): allows leading `-`, but `connect_daemon_socket` passes `--` to `execl(policy_program, "qrexec-policy-exec", "--", ...)` (`1129-1134`), preventing option injection.

## f. Policy, Authorization & State Machine
- **Checked:**
  - `handle_message_from_client` (`748-772`): safely handles `CLIENT_INVALID` (`765-766`) when `handle_message_from_agent` -> `handle_connection_terminated` -> `release_vchan_port` -> `terminate_client` closes a client earlier in the same `main()` event-loop iteration (`1800-1805`).
  - `handle_cmdline_body_from_client` (`600-615`): enforces single-use `RESPONSE_PENDING -> RESPONSE_ALLOW` transition for `MSG_SERVICE_CONNECT` (however, if lines `635`, `644`, or `654` fail after line `615` already set `RESPONSE_ALLOW`, `reap_children` later suppresses `MSG_SERVICE_REFUSED` for that call - minor functional error-path issue for the caller's own request).
  - `reap_children` (`813-848`): `SIGCHLD` is blocked in `main()` (`1746-1748`) except during `ppoll_vchan`, preventing races with `child_exited = 0` (`847`).
  - **FOUND (LEAD Q44-G-0030-03):** `reap_children` (`822-823`) skips any child with `!WIFEXITED(status)` via `continue;` after `waitpid` has already reaped it. Signal-killed (`WIFSIGNALED`) policy children permanently leak their `policy_pending[i]` slot (with PID-reuse mismatch risk) and never send `MSG_SERVICE_REFUSED`. Also line `840` stops decrementing `policy_pending_max` at `0` instead of `-1`.
  - **FOUND (LEAD Q44-G-0030-01):** `init()` (`325-351, 395-413`) and `handle_agent_hello()` (`235-284`) drop `QREXEC_STARTUP_TIMEOUT` enforcement immediately after vchan connection establishment and before the `MSG_HELLO` exchange, allowing a guest to bypass `vm.qrexec_timeout` and leave `qubesd`'s `QubesVM.start()` and `self.startup_lock` wedged indefinitely.

## g. Network & Firewall
- **Checked:** Not applicable to `qrexec-daemon.c` (no netfilter/nftables/routing/socket-network code; communicates only over Xen vchan and local dom0 `AF_UNIX` sockets).

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - **FOUND (LEAD Q44-G-0030-01):** Unbounded blocking vchan I/O in `handle_agent_hello()` (`241,251,273,278`) and unbounded parent pipe wait loop in `init()` (`325-351`) let a guest permanently stall dom0 `qubesd` `start_qrexec_daemon()` (`qubesvm.py:2581,2631`) while holding `self.startup_lock` (and, if `vm.debug` is set, emitting `'.'` every second into `qubesd`'s stderr pipe).
  - **FOUND (LEAD Q44-G-0030-04):** `allocate_vchan_port()` (`479-516`) allocates peer-VM vchan ports from `used_vchan_ports[MAX_CLIENTS=256]` with `step = 2` (128 ports per domid-ordering parity) and no per-source-domain quota. One compromised peer qube allowed to invoke a service on a shared target qube (e.g., a TemplateVM calling `qubes.UpdatesProxy` on `sys-net`/`sys-whonix`, or an AppVM calling `qubes.Gpg2` on `vault`) can hold 128 concurrent connections and block all other qubes of the same parity from allocating ports on that target.
  - **FOUND (LEAD Q44-G-0030-03):** Signal-killed policy handler children permanently leak `policy_pending[256]` slots in `reap_children()` (`822-823`).
  - **Checked and cleared:** `handle_new_client()` (`521-524`) calls `exit(1)` when `fd >= MAX_CLIENTS` (256), which can terminate a VM's own `qrexec-daemon` if it sustains ~248 concurrent dom0 calls (`run_qrexec_to_dom0` holds the unix socket to `src_domain_id`), but non-disposable VM-to-VM calls (`qrexec_execute_vm`) close the target daemon socket immediately after negotiation, so an untrusted peer cannot hold 250 open FDs on another VM's daemon.

## i. Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038` (2018, qube/service name sanitization in `qrexec-daemon.c`): `sanitize_name` (`861-879`) remains strict ASCII allowlist; no regression found.
  - `QSB-087` (2022, unsanitized log output): `sanitize_name` and `validate_request_id` sanitize untrusted names before logging; however, `handle_cmdline_body_from_client:612` logs wrong/OOB `policy_pending[i].params.ident` (Lead 02).
  - `QSB-089` (2023, memory corruption in service request handling): length checks in `sanitize_message_from_agent` and `handle_cmdline_body_from_client` are intact in `r44`.
  - `QubesOS/qubes-issues#11331` & `QubesOS/qubes-core-qrexec#256` (found in `/srv/lanes/qubeswave/ref/tracker/work/SPLIT/` and `RESUBMIT-CODE-core-qrexec-w2/`): **already reported** Lead 02 (`policy_pending[256]` OOB read at line `612`) and Lead 03 (`reap_children` `WIFSIGNALED` skip at line `822`), both still unmerged in `r44` and `r43`.
  - **Lead 01** (`handle_agent_hello` + `init` startup timeout bypass wedging `qubesd`) and **Lead 04** (`allocate_vchan_port` 128-port shared parity exhaustion without per-source quota) have **no matches** in `history.tsv` or `ref/tracker/` (new findings).
