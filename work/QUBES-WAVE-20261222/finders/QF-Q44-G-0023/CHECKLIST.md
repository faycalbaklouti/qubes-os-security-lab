# Whole-Chunk Bug-Class Sweep: Q44-G-0023

Target: `qubes-core-qrexec/agent/qrexec-agent-data.c:1-420` (`r44`, class `G`, 8 functions, linked into `qrexec-agent`, `qrexec-fork-server`, and `qrexec-client-vm`).

## a. C memory & integer safety
- **Buffer sizing & NUL termination:**
  - `prepare_child_env` (`qrexec-agent-data.c:75,85-87`): `char pid_s[10]` holds up to 9 digits plus NUL (Linux `PID_MAX_LIMIT` is `4194304`, 7 digits); `snprintf` return is checked for `< 0` and `>= (int)sizeof(pid_s)` with `abort()`. Clean.
  - `handle_just_exec` (`qrexec-agent-data.c:146-147`): `char file_path[QUBES_SOCKADDR_UN_MAX_PATH_LEN]` (1024 bytes) passed to `find_qrexec_service()` which enforces `path_length + name_length + 1 >= buffer_size` (`libqrexec/exec.c:383`). Clean.
  - `handle_data_client` (`qrexec-agent-data.c:402-404`): `strlen(extra_data)` reads NUL-terminated local CLI argument `-p`. Clean.
- **Integer overflow / truncation / signedness:**
  - `handle_handshake` (`qrexec-agent-data.c:128,130`): `info.version` is `uint32_t`, `QREXEC_PROTOCOL_VERSION` is `4` (`int`). Usual arithmetic conversions promote `4` to `uint32_t`, so values `>= 4` (including `0x80000000`..`0xffffffff`) clamp to `4`, and values `< 2` fail `actual_version < QREXEC_DATA_MIN_VERSION`. Clean (lines 119 and 131 log `uint32_t` fields with `%d` instead of `%" PRIu32 "`; cosmetic only).
  - `handle_new_process_common` (`qrexec-agent-data.c:223-224`): `buffer_size` defaulted to `VCHAN_BUFFER_SIZE` (65536) and never used (vchan client). Clean.
  - `handle_data_client` (`qrexec-agent-data.c:364-368`): `buffer_size` comes from local `qrexec-client-vm --buffer-size`, validated to `[0, INT_MAX]` (`agent/qrexec-client-vm.c:167-182`), defaulted to 65536 when 0, promoted to `size_t` for `libvchan_server_init()`. Clean.
- **Format strings:**
  - All `LOG()` / `PERROR()` calls (`qrexec-agent-data.c:103,108,114,119,124,131,167,172,184,186,228,233,261,276,278,282,314,316,333,370,375`) use string literals as format strings. `cmdline_for_logging` (261) and `cmd->cmdline` (276, 278) are passed via `%s`. Clean.
- **Uninitialized memory / struct padding leaked across domains:**
  - `handle_handshake` (`qrexec-agent-data.c:93-107`): `struct msg_header { uint32_t type; uint32_t len; }` (8 bytes, no padding) and `struct peer_info { uint32_t version; }` (4 bytes, no padding) are fully initialized before `libvchan_send`.
  - `handle_new_process_common` (`qrexec-agent-data.c:267-271`): `struct msg_header hdr = { .type = MSG_DATA_STDOUT, .len = 0 }` has no padding; `send_exit_code()` initializes all fields.
  - `handle_new_process_common` (`qrexec-agent-data.c:213,254-285`): `stdin_fd`, `stdout_fd`, `stderr_fd`, `pid` are only read after `MSG_EXEC_CMDLINE` succeeds (`exit_code == 0`), where `execute_parsed_qubes_rpc_command()` initializes all four. Clean.
  - Non-security bug noted: `struct process_io_request req = { 0 }` (`qrexec-agent-data.c:212`) zero-initializes `req.logger_fd = 0` instead of `-1`; when `cmd->service_descriptor == NULL` (dom0 non-QUBESRPC `MSG_EXEC_CMDLINE`), `open_logger()` is skipped (307-308) and `libqrexec/remote.c:167` calls `write_all(0, ...)` on stderr chunks. Not reachable from an untrusted peer qube (`daemon/qrexec-daemon.c:1249` always prefixes `QUBESRPC `).
- **Use-after-free / double-free / memory leaks:**
  - `handle_just_exec` (`qrexec-agent-data.c:148-154`): shadows `struct buffer stdin_buffer` inside the `if (cmd->service_descriptor)` block and does not call `buffer_free(&stdin_buffer)` or `close(socket_fd)` before returning; process exits immediately on return to `handle_new_process` (line 344). Minor non-security cleanliness issue.
  - No UAF or double-free anywhere in lines 1-420.
- **Partial read/write on vchan/sockets:**
  - `handle_handshake` (`qrexec-agent-data.c:102,107,113,123`): checks exact equality with `sizeof(hdr)` / `sizeof(info)`.
  - `handle_just_exec` (`qrexec-agent-data.c:160`): uses `write_all()`.
  - `handle_new_process_common` (`qrexec-agent-data.c:268-271`): ignores `libvchan_send` / `send_exit_code` errors intentionally before exit, but calls them in blocking mode with no timeout (see section h and LEAD Q44-G-0023-01).

## b. Shared memory & double-fetch
- **vchan / Xen grant rings:**
  - `handle_new_process_common` (`qrexec-agent-data.c:226-239`) connects as a vchan client (`libvchan_client_init_async` + `qubes_wait_for_vchan_connection_with_timeout`) to an untrusted peer's vchan server (`connect_domain`), then performs blocking `handle_handshake()` (236) and blocking `libvchan_send()`/`send_exit_code()` on spawn failure (268-271). Because the untrusted server controls the shared `vchan_interface` page (`left.in_prod`/`in_cons` and `right.out_prod`/`out_cons`), it can advertise zero write space or omit `MSG_HELLO` to block `libvchan_send`/`libvchan_recv` indefinitely without triggering the 120s `connection_timeout`. **LEAD Q44-G-0023-01.**
  - `handle_data_client` (`qrexec-agent-data.c:367-377`) creates a vchan server via `libvchan_server_init`, publishing XenStore keys `/local/domain/<caller>/data/vchan/<target>/<port>/{ring-ref,event-channel}`, and exits on 120s timeout without calling `libvchan_close(data_vchan)`. The stale XenStore keys persist across port reuse, creating a TOCTOU race where the next call's target (`libvchan_client_init_async_finish`, invoked before caller receives `MSG_SERVICE_CONNECT`) reads the stale dead `ring-ref`/`event-channel` and immediately fails. **LEAD Q44-G-0023-03.**
- **X11 SHM / QubesDB:** Not used in this chunk.

## c. Path, filename & filesystem safety
- `handle_just_exec` (`qrexec-agent-data.c:170`): opens constant `"/dev/null"` with `O_RDWR`, checks `< 0`. Clean.
- `handle_just_exec` (`qrexec-agent-data.c:154`) and `handle_new_process_common` (`qrexec-agent-data.c:254`): delegate path lookup to `libqrexec/exec.c:find_qrexec_service()`, using `cmd->service_name` / `cmd->service_descriptor` already sanitized by dom0 `qrexec-daemon` (`sanitize_name` restricts to `[A-Za-z0-9_.-+]`, `daemon/qrexec-daemon.c:861,1442`; no `/` allowed, `..` traversal blocked). Clean.
- No temporary files or chmod/chown operations in this chunk.

## d. Protocol framing & escaping
- **Log output sanitization (QSB-087 check):**
  - `handle_just_exec` (`qrexec-agent-data.c:184,186`) and `handle_new_process_common` (`qrexec-agent-data.c:261,276,278`) log `cmd->command`, `cmd->cmdline`, and `cmdline_for_logging` (added in `r44`). For all cross-qube calls, `daemon/qrexec-daemon.c:861,1442,1475,1510,1555` sanitizes service name, argument, and domains to `[A-Za-z0-9_.-+]` before constructing `cmdline`, preventing terminal escape or newline injection into target logs.
  - `handle_data_client` (`qrexec-agent-data.c:395-396`) properly propagates `replace_chars_stdout > 0` and `replace_chars_stderr > 0` (set by `qrexec-client-vm.c:248-253` when stdout/stderr is a TTY) into `qrexec_process_io()`. Clean.
- **HELLO framing:** `handle_handshake` (`qrexec-agent-data.c:118`) enforces exact `hdr.type == MSG_HELLO && hdr.len == sizeof(info)` before reading the 4-byte `peer_info`. Clean.
- **Prefix data:** `handle_data_client` (`qrexec-agent-data.c:402-408`) passes local `-p` prefix data with exact `strlen()`. Clean.

## e. Command & option injection (Shell/C/Python)
- `prepare_child_env` (`qrexec-agent-data.c:88`): overwrites `QREXEC_AGENT_PID` with trusted decimal `getpid()`. Clean.
- `handle_just_exec` (`qrexec-agent-data.c:176,180`) and `handle_new_process_common` (`qrexec-agent-data.c:254,308`):
  - `open_logger()` (`libqrexec/open_logger.c:12-25`) executes `execvp("logger", {"logger", "-t", "<service_descriptor>-<source_domain>", NULL})`; the tag is bound as the `-t` option argument, and both fields are `[A-Za-z0-9_.-+]` from dom0. Clean.
  - `do_exec()` runs `exec_qubes_rpc2()` directly (`execve`, or literal-only `/bin/sh -lc` script with positional args) for `QUBESRPC` calls; shell execution (`buf.data == NULL`) is only reachable for dom0 non-QUBESRPC commands. Clean.
- No `system()`, `popen()`, or unsanitized environment smuggling in this chunk.

## f. Policy, authorization & state machine
- **Message type invariants:**
  - `handle_new_process` (`qrexec-agent-data.c:329`) and `handle_new_process_common` (`qrexec-agent-data.c:221`) assert `type != MSG_SERVICE_CONNECT`; `handle_new_process_common` (`qrexec-agent-data.c:281-284`) cleanly rejects unknown `type` values.
  - `handle_data_client` (`qrexec-agent-data.c:363`) asserts `type == MSG_SERVICE_CONNECT`.
- **Stale state after restart / refusal (`handle_new_process`):**
  - `handle_new_process` (`qrexec-agent-data.c:331-343`) forks in `qrexec-agent` without closing inherited parent FDs `>= 3` (`ctrl_vchan`, `trigger_fd`, pending `qrexec-client-vm` sockets, `connection_info` sockets). This breaks refusal EOF delivery (`MSG_SERVICE_REFUSED` -> `close(socket_fd)` in `qrexec-agent.c:730`) whenever a `handle_new_process` child is alive, hanging `qrexec-client-vm` indefinitely, and keeps `ctrl_vchan` FDs alive across `systemctl restart qubes-qrexec-agent` (`KillMode=process`). **LEAD Q44-G-0023-02.**
  - Non-security state quirk noted: `handle_new_process` inherits `qrexec-agent`'s `sigterm_handler` (`qrexec-agent.c:1049`, which only sets `terminate_requested = 1`) instead of restoring `SIGTERM` to `SIG_DFL`, so `SIGTERM` sent to the data child itself is ignored (grandchildren still reset caught handlers on `execve`).
- **Stale XenStore state after timeout (`handle_data_client`):**
  - `handle_data_client` (`qrexec-agent-data.c:373-377`) leaks `/local/domain/<caller>/data/vchan/<target>/<port>` on timeout, breaking subsequent connections on port reuse. **LEAD Q44-G-0023-03.**

## g. Network & firewall
- Not a firewall/network-rules component. TCP symlink services (`qubes.UpdatesProxy` -> `/dev/tcp/127.0.0.1/8082`, `qubes.ConnectTCP`) are connected by `libqrexec/exec.c:qubes_tcp_connect()`, outside this chunk; however, their config (`skip-service-descriptor=true`, `exit-on-service-eof=true`) causes `qrexec_cmd_use_fork_server()` to return `false`, routing every `qubes.UpdatesProxy` call under default policy directly through `qrexec-agent`'s `handle_new_process()` -> `handle_new_process_common()`, making LEAD Q44-G-0023-01 and LEAD Q44-G-0023-02 reachable under default Qubes OS policy (`@type:TemplateVM -> sys-net`, `@tag:whonix-updatevm -> sys-whonix`).

## h. Error paths & resource exhaustion
- **Unbounded blocking vchan I/O bypassing 120s timeout (`handle_handshake` + `handle_new_process_common`):**
  - `handle_handshake` (`qrexec-agent-data.c:102,107,113,123`) and `handle_new_process_common` error-exit sends (`qrexec-agent-data.c:268-271`) block indefinitely on a peer-controlled vchan with no timeout, allowing an untrusted peer qube to pin victim `qrexec-agent` children and exhaust all 256 `used_vchan_ports` slots in dom0's `qrexec-daemon` for the target qube (plus `connection_info[256]` in target `qrexec-agent`). **LEAD Q44-G-0023-01.**
- **Inherited FD leak & refusal hang (`handle_new_process`):**
  - `handle_new_process` (`qrexec-agent-data.c:331-343`) never closes parent FDs `>= 3` in the forked `qrexec-agent` child, holding open pending/refused `qrexec-client-vm` sockets (preventing EOF and hanging refused clients) and `ctrl_vchan` FDs for the entire lifetime of the peer connection. **LEAD Q44-G-0023-02.**
- **Unnecessary root `logger` fork on socket services (`handle_new_process_common`):**
  - `qrexec-agent-data.c:307-308` calls `open_logger(cmd, &logger_pid)` whenever `cmd->service_descriptor != NULL`, without checking `stderr_fd >= 0`. For socket and `/dev/tcp` services (`qubes.UpdatesProxy`, `qubes.ConnectTCP`), `stderr_fd == -1` and `pid == 0`, so `req.logger_fd` is never written to (`libqrexec/process_io.c:351`), yet an idle root `logger` process and pipe are spawned and held open for the entire connection lifetime (2x process/FD amplification per socket-service connection; noted under LEAD Q44-G-0023-01).
- **Missing `libvchan_close(data_vchan)` on timeout (`handle_data_client`):**
  - `qrexec-agent-data.c:373-377` exits on 120s timeout without closing `data_vchan`, permanently leaking XenStore entries `/local/domain/<caller>/data/vchan/<target>/<port>/{ring-ref,event-channel}` against the caller's XenStore quota and poisoning subsequent calls on port reuse. **LEAD Q44-G-0023-03.**
  - Note: `handle_data_client:380` (handshake failure) already ran `libvchan_wait()` during line 373-374, which removed `xs_path`; `handle_new_process_common:234,238` is a vchan client with no XenStore server entries.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-038 (2018):** `$` shell expansion in service/target names — fixed via `sanitize_name()` in `qrexec-daemon.c` and direct `exec_qubes_rpc2()`; no regression in `qrexec-agent-data.c`.
  - **QSB-087 (2022):** Unsanitized log injection into qrexec logs — checked `r44` addition of `cmdline_for_logging` (`qrexec-agent-data.c:261`); all cross-qube `cmdline` components are sanitized to `[A-Za-z0-9_.-+]` by `qrexec-daemon.c:sanitize_name()`. No regression.
  - **QSB-089 (2023):** `MSG_TRIGGER_SERVICE3` off-by-one in `qrexec-daemon.c` — outside this chunk; `qrexec-agent-data.c` does not parse `MSG_TRIGGER_SERVICE*`.
  - **Open PR `QubesOS/qubes-core-qrexec#257`:** Adds fallback to 64 KiB `VCHAN_BUFFER_SIZE` in `handle_data_client()` when a larger `--buffer-size` fails `libvchan_server_init()`. Does not cover `libvchan_close()` on timeout (LEAD-03).
  - **Open PR `QubesOS/qubes-core-qrexec#259`:** Unblocks `SIGTERM` in `handle_new_process()` child for idle wakeup removal in `qrexec-agent`. Does not close inherited FDs `>= 3` (LEAD-02) or reset `sigterm_handler`.
  - **EXP-U21 (`covered-clean.md`):** Fuzzed `handle_handshake()` framing/version checks and `qrexec_process_io()` under mock non-blocking/fuzzer vchan; did NOT test real blocking timeout bypass (LEAD-01), `handle_new_process()` FD inheritance (LEAD-02), or `handle_data_client()` XenStore leak on timeout (LEAD-03).
  - None of LEAD Q44-G-0023-01, Q44-G-0023-02, or Q44-G-0023-03 appear in `history.tsv`, `ref/tracker/advisories/`, or `ref/tracker/docs/submissions.md`.
