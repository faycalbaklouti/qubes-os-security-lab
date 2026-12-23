# Bug-Class Sweep Checklist: Chunk Q44-G-0039

Target files (`r44`, identical to `r43`):
- `qubes-core-qrexec/libqrexec/process_io.c:1-407`
- `qubes-core-qrexec/libqrexec/qrexec.h:1-204`

## a. C memory & integer safety
- Buffer overflows/underflows:
  - Checked `process_io.c:109,134-139`: `max_chunk_size = max_data_chunk_size(data_protocol_version)` evaluates to `MAX_DATA_CHUNK_V2` (4096) or `MAX_DATA_CHUNK_V3` (65536). `remote_buffer.data = malloc(max_chunk_size)` is NULL-checked at line 138 and freed at line 402. `remote_buffer.buflen` (`int`) safely holds 4096/65536. `remote.c:63` rejects `hdr.len > max_len`.
  - Checked `process_io.c:81-87,121,266-295`: `struct pollfd fds[FD_NUM]` (`FD_NUM == 4`) is only indexed by enum constants `FD_STDIN`, `FD_STDOUT`, `FD_STDERR`, `FD_VCHAN`.
- Off-by-one NUL termination:
  - `process_io.c` operates on raw binary lengths (`buffer`, `prefix_data`, vchan frames) and performs no string NUL-termination math.
  - `qrexec.h:143-163` documents NUL-terminated fixed buffers (`ident[32]`, `service_name[64]`, `target_domain[32|64]`, `source_domain[64]`) and flexible arrays (`cmdline[]`, `service_name[]`); enforcement lives in callers outside this chunk.
- Integer overflow / truncation / signedness:
  - **FINDING (`LEAD Q44-G-0039-01`)**: `qrexec.h:177` defines `MSG_DATA_EXIT_CODE` as `uint32_t`, while `process_io.c:112` declares `pid_t remote_status = -1` (signed 32-bit `int` on Linux) and `remote.c:135` copies 4 raw bytes into `int *status` with no `0..255` range check. Non-zero multiples of 256 (e.g. `256`, `512`, or `-256` with vchan close) satisfy `if (!is_service && remote_status)` at `process_io.c:404`, return `remote_status` instead of `local_status`, and truncate modulo 256 in `_exit()` to exit status `0`, masking local child failure (e.g., `qfile-agent` failure or user Cancel in `qvm-move` / `qvm-move-to-vm.gnome` causing `rm -rf` of source files). Negative 32-bit values (`>= 0x80000000`, e.g. `-1`) also break `remote_status >= 0` (`process_io.c:231,250`) and `remote_status == -1` (`process_io.c:355`).
  - Checked `process_io.c:131,179,344`: `(int)sizeof(hdr)` is 8; no truncation.
- Format strings:
  - Checked `process_io.c:39` (`LOG(ERROR, "Error while vchan %s, exiting", op)`): all six call sites (lines 139, 227, 316, 331, 362, 375) pass compile-time string literals. Lines 251, 307, 359, 399 use fixed format strings. Clean.
- Uninitialized padding leaked across domains:
  - Checked `process_io.c:130,175,343`: `struct msg_header hdr = { .type = ..., .len = 0 };` initializes all bytes; `struct msg_header` has two `uint32_t` fields and 0 padding bytes.
  - Checked `qrexec.h:130-169`: verified all 7 wire-protocol structs (`msg_header` 8 B, `exec_params` 8 B + FAM, `service_params` 32 B, `trigger_service_params` 128 B, `trigger_service_params3` 96 B + FAM, `trigger_service_params4` 160 B + FAM, `peer_info` 4 B) have 0 interior or trailing padding bytes.
- Use-after-free / double-free / use-after-close:
  - `remote_buffer.data` allocated once (`process_io.c:135`) and freed once (`process_io.c:402`).
  - `saved_stdin_fd` is reset to `-1` whenever `close_stdio()` actually closes `stdin_fd` (`process_io.c:189-190`), preventing FD reuse before `SIGUSR1` (`process_io.c:260`).
  - `stdin_buf` is never freed in `close_stdin()`, causing the hang in `LEAD Q44-G-0039-04` (no UAF/double-free).
- Partial read/write on vchan/sockets:
  - Checked `process_io.c:131,179,344`: `libvchan_send(vchan, &hdr, sizeof(hdr))` return values are ignored; blocking send of 8 bytes fails only if vchan closes (caught by `!libvchan_is_open(vchan)` at line 246).
  - **FINDING (`LEAD Q44-G-0039-03`)**: `process_io.c:346,349-362` fails to clear `prefix.len` or check `stdout_fd >= 0` after `REMOTE_EXITED` closes `stdout_fd`, causing `handle_input_v2(vchan, -1, ...)` to transmit `prefix` after EOF and then invoke `read(-1, ...)` (`EBADF`), triggering `REMOTE_ERROR` and `handle_vchan_error("send(handle_input stdout)")` -> `exit(1)`.

## b. Shared memory & double-fetch
- Checked `process_io.c:246-248`: checks `!libvchan_is_open(vchan)` before `!libvchan_data_ready(vchan)` to avoid racing a peer close with unread bytes still in the vchan ring.
- `process_io.c` accesses vchan strictly through `libvchan_*` APIs (`libvchan_is_open`, `libvchan_data_ready`, `libvchan_buffer_space`, `libvchan_fd_for_select`, `libvchan_wait`, `libvchan_send`, plus `remote.c` `libvchan_recv`/`read_vchan_all`) and does not map raw grant pages or read guest memory twice. Clean.

## c. Path, filename & filesystem safety
- `process_io.c` performs no path resolution or filesystem operations.
- Checked `qrexec.h:186-195`: all default paths (`QREXEC_AGENT_TRIGGER_PATH`, `QREXEC_AGENT_FDPASS_PATH`, `MEMINFO_WRITER_PIDFILE`, `QREXEC_DAEMON_SOCKET_DIR`, `QREXEC_POLICY_PROGRAM`, `QREXEC_SERVICE_PATH`, `QUBES_RPC_CONFIG_PATH`) point to root-owned system directories (`/var/run/qubes`, `/run/qubes-rpc`, `/usr/local/etc/qubes-rpc`, `/etc/qubes-rpc`, `/usr/bin`). No `/tmp` paths or symlink issues in the header. Clean.

## d. Protocol framing & escaping
- Checked `process_io.c:105-106,326-327`: `replace_chars_stdout` and `replace_chars_stderr` flags from `req` are passed faithfully to `handle_remote_data_v2()` (which invokes `do_replace_chars()` in `replace.c`).
- Checked `qrexec.h:35-49,54-182`: message IDs do not collide (`0x190..0x193` data, `0x200..0x203` daemon->agent, `0x210..0x213` agent->daemon, `0x300` hello). `MAX_SERVICE_NAME_LEN` (65000) + `sizeof(msg_header)` (8) + `sizeof(trigger_service_params4)` (160) = 65168 <= 65536 (64 KiB vchan buffer).
- **FINDING (`LEAD Q44-G-0039-01`)**: `qrexec.h:177` specifies `uint32_t` for `MSG_DATA_EXIT_CODE`, but `process_io.c` accepts out-of-range 32-bit values (`>= 256` and negative values) without clamping/rejecting.
- **FINDING (`LEAD Q44-G-0039-03`)**: `process_io.c:344,349-352` sends `MSG_DATA_STDIN` containing `prefix_data` after already sending the zero-length `MSG_DATA_STDIN` EOF frame on `REMOTE_EXITED`.

## e. Command & option injection (Shell/C/Python)
- Neither `process_io.c` nor `qrexec.h` invokes shells, `exec*`, `system`, `popen`, or manipulates environment variables or argv. Not applicable / clean.

## f. Policy, authorization & state machine
- Checked full event-loop state machine in `process_io.c:93-407`:
  - **FINDING (`LEAD Q44-G-0039-01`)**: `remote_status` sign/truncation bug at `process_io.c:112,231,250,355,404`.
  - **FINDING (`LEAD Q44-G-0039-02`)**: `handle_vchan_error()` (`process_io.c:37-41`) calls `exit(1)` directly on peer-triggerable `REMOTE_ERROR` (`process_io.c:331`), bypassing `qrexec_process_io` cleanup (lines 386-402: `close_stdio` / `set_block` on inherited FDs 0/1, `waitpid(local_pid)`) and bypassing `qrexec-client -k` domain termination (`qrexec-client.c:425-428` `admin.vm.Kill`).
  - **FINDING (`LEAD Q44-G-0039-03`)**: `prefix.len > 0` after `REMOTE_EXITED` closes `stdout_fd` (`process_io.c:346,349-362`).
  - **FINDING (`LEAD Q44-G-0039-04`, known duplicate of EXP-U21)**: `close_stdin()` (`process_io.c:171-193`) leaves `stdin_buf` non-empty, disabling `!buffer_len(stdin_buf)` in the vchan-disconnect check (`process_io.c:246-248`) and zero-timeout poll check (`process_io.c:298`).
  - Checked `process_io.c:173-185,318-319` (`exit_on_stdin_eof`): if a local socket server writes its final response and closes immediately, `POLLHUP` on `FD_STDIN` sets `stdin_fd = stdout_fd = -1` before `FD_STDOUT` drains unread bytes (local reliability quirk only; no default Qubes service sets `exit-on-client-eof=true`).
  - Checked `process_io.c:195-205` (`exit_on_stdout_eof`, used by `qubes.UpdatesProxy` and `qubes.ConnectTCP`): sets `stdin_fd = stdout_fd = -1`; next loop iteration hits line 221 before line 246, sends exit code 0, and exits cleanly.
  - Checked `process_io.c:141-144,258-263` (`SIGUSR1` single-socket switch): `SIGUSR1` is not masked before `ppoll`, allowing at most a 10 s delay if a local child signals between line 258 and line 301 (local child only, non-security).
  - Checked `process_io.c:393`: final `waitpid(local_pid, &status, 0)` does not loop on `EINTR` (only non-blocked local signals like `SIGUSR1` could interrupt it; non-security).

## g. Network & firewall
- No network interface, routing, nftables/iptables, DNS, or proxy logic exists in `process_io.c` or `qrexec.h`. Checked `exit_on_stdout_eof` interaction with `qubes.UpdatesProxy` and `qubes.ConnectTCP` socket services (clean).

## h. Error paths & resource exhaustion
- `remote_buffer` allocation is fixed at 4 KiB or 64 KiB (`process_io.c:135`); `stdin_buf` is capped at `BUFFER_LIMIT` (50 MB in `buffer.c:27`).
- **FINDING (`LEAD Q44-G-0039-02`)**: `handle_vchan_error()` exits immediately on malformed peer header (`process_io.c:331`), leaving inherited FD 0/1 in `O_NONBLOCK` mode on the parent shell/terminal, orphaning `local_pid`, and skipping `qrexec-client -k` `admin.vm.Kill`.
- **FINDING (`LEAD Q44-G-0039-04`, known duplicate of EXP-U21)**: `close_stdin()` leaks `stdin_buf` and causes an infinite 10 s `ppoll` hang after vchan disconnect (for both `is_service == false` clients when peer disconnects without `MSG_DATA_EXIT_CODE`, and `is_service == true` services when `stdout_fd >= 0` stays open with full vchan write buffer).
- Checked `process_io.c:304-311`: non-`EINTR` `ppoll()` error breaks cleanly to teardown (lines 386-402).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (635 rows) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`: none touch `process_io.c` or `qrexec.h`; their fixes are in `qrexec-daemon.c`, `qrexec-agent.c`, `policy.RegisterArgument`, and `exec.c`/`log.c`.
  - `ADV:16-LOW-qrexec-policy-and-daemon-robustness`, `QubesOS/qubes-core-qrexec#256`, `#257`, `#258`, `QubesOS/qubes-issues#11399`: none overlap Leads 1–4.
  - Prior audit `EXP-U21` (`ref/tracker/proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies/README.md`, 2026-12-13) already documented `LEAD Q44-G-0039-04` (`close_stdin()` missing `buffer_free(stdin_buf)`) and held it in tracker as `bug:low`; it remains unfixed in both `r44` and `r43`.
  - `LEAD Q44-G-0039-01`, `LEAD Q44-G-0039-02`, and `LEAD Q44-G-0039-03` have zero matches in `history.tsv` or `ref/tracker/` and are **new**.
