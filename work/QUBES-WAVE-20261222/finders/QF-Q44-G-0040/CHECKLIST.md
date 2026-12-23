# Whole-Chunk Bug-Class Sweep: Q44-G-0040

Chunk: `Q44-G-0040` (`trees/r44`, class `G`, 671 lines, 12 functions)
Files:
- `qubes-core-qrexec/libqrexec/remote.c:1-226`
- `qubes-core-qrexec/libqrexec/remote.h:1-84`
- `qubes-core-qrexec/libqrexec/replace.c:1-38`
- `qubes-core-qrexec/libqrexec/toml.c:1-323`

## a. C memory and integer safety
- `remote.c:44-50`, `remote.c:156-163`: `buffer->buflen < 0` aborts before `max_len` is used; caller (`process_io.c:109,134-137`) allocates `max_chunk_size` (4096 for V2, 65536 for V3+).
- `remote.c:66-72`: `hdr.len > max_len` rejects oversized chunks before `read_vchan_all(data_vchan, buf, hdr.len)`. `hdr.len` fits in `int` for `do_replace_chars`, `write_stdin`, and `write_all` (`<= 65536`).
- `remote.c:131-136`: `hdr.len < sizeof(*status)` prevents uninitialized/short read before `memcpy(status, buf, sizeof(*status))`, and `hdr.len > sizeof(*status)` only reads 4 bytes from the already-read `buf`. However, the signed 32-bit `*status` value itself is not range-checked (`[0, 255]`), allowing exit-code truncation masking (`256`) and `-1` sentinel collision (see `LEAD Q44-G-0040-01`).
- `remote.c:165-177,193`: `static_assert(SSIZE_MAX >= INT_MAX)` holds; `buf_space > (int)sizeof(struct msg_header)` prevents underflow on `buf_space - sizeof(struct msg_header)`; `len` is clamped to `max_len` and `prefix_data->len` before `memcpy`/`read` and cast to `uint32_t`.
- `remote.c:159,166,193,213-224`: `struct msg_header` has two `uint32_t` fields with no struct padding; both fields are initialized before `libvchan_send`, so no uninitialized stack bytes cross domains.
- `replace.c:24-38`: uses `unsigned char c = buf[i]` (no signed-char comparison bug); `for (i = 0; i < len; i++)` is safe for all caller-bounded lengths (`0 <= len <= 65536`).
- `toml.c:30-119`: `strtoull` checks `errno` (`toml.c:46-51`); `strncmp` checks for `true`/`false` cannot read past NUL (`toml.c:55,65`); single-quoted string check `value_to_parse[1] == '\'' && value_to_parse[2] == '\''` short-circuits on NUL and is in bounds (`toml.c:78`); `to_alloc = end - value_to_parse >= 1`, `malloc(to_alloc)`, `memcpy(..., to_alloc - 1)`, NUL termination at `to_alloc - 1` (`toml.c:87-95`); string freed on trailing junk (`toml.c:116-117`).
- `toml.c:219,225-239,263-277`: rejects embedded NUL (`strlen(current_line) != linelen`), strips `\n`/`\r`/trailing spaces with `linelen > 1` preserving single leading whitespace for rejection, and terminates key at `current_line[key_len]` strictly before `key_cursor`. Non-security note: `key_len` (`toml.c:267`) is `int` instead of `size_t` and `MAX_CONFIG_SIZE` (`qrexec.h:193`) is not enforced, but `toml.c` only parses root-owned config files. `toml.c:259` passes signed `char` to `0x%x` (cosmetic only).
- Format strings: all `LOG`/`PERROR` calls in `remote.c` and `toml.c` use constant format strings.

## b. Shared memory and double-fetch
- `remote.c:63-72`: `libvchan_data_ready(data_vchan) > 0` can return 1..7 bytes, after which `libvchan_recv` or `read_vchan_all` blocks until remaining bytes arrive or peer disconnects/dies (`libvchan__watch_peer_death` in dom0). Because `handle_remote_data_v2` runs only in per-connection processes (`qrexec-client`, forked `qrexec-daemon` service child, forked `qrexec-agent` child, `qrexec-client-vm`), stalling a single vchan affects only that connection and cannot cause memory corruption or double-fetch of `hdr` (copied to stack before validation).
- `remote.c:167-199`: `libvchan_buffer_space(vchan)` reads peer-influenced ring indices; even if ring pointers change concurrently, `len` is clamped to `max_len` (`remote.c:169-170`), preventing buffer overflow. Shrinking space can only block `libvchan_send`/`write_vchan_all` in the per-connection process.
- `remote.c:217-224`: `send_exit_code` runs only in per-connection processes (`process_io.c:226`, `qrexec-daemon-common.c:463`, `qrexec-agent-data.c:246,271`); peer refusal to drain vchan blocks only that connection until disconnect or domain death.

## c. Path, filename and filesystem safety
- `remote.c`, `remote.h`, `replace.c`: no filesystem or path operations.
- `toml.c:178`: `fopen(config_full_path, "re")` uses `O_CLOEXEC`. `config_full_path` is constructed in `load_service_config_raw` (`libqrexec/exec.c:453-475`) via `find_file` across `QUBES_RPC_CONFIG_PATH` (`/run/qubes/rpc-config:/usr/local/etc/qubes/rpc-config:/etc/qubes/rpc-config`, all root-owned `0755 root:qubes`) using `cmd->service_descriptor` and `cmd->service_name`, which `qrexec-daemon.c:861-879,1432-1445` sanitizes to `[a-zA-Z0-9_.+-]` (no `/`) and dom0 policy validates before execution. No path traversal or untrusted symlink reachability.

## d. Protocol framing and escaping
- `remote.c:64-143`: frames are 8-byte `struct msg_header` + `hdr.len` bytes. `MSG_DATA_STDIN` and `MSG_DATA_STDOUT` share one case (`remote.c:77-108`) with direction mismatch warning (`remote.c:79-83`, `msg_data_warned` local to each call). `MSG_DATA_STDERR` and `MSG_DATA_EXIT_CODE` are rejected when `is_service` is true, but via `LOG(ERROR)` + `continue` rather than returning `REMOTE_ERROR` (see `LEAD Q44-G-0040-02`). Unknown message types return `REMOTE_ERROR` (`remote.c:139-142`).
- `remote.c:131-136`: `MSG_DATA_EXIT_CODE` accepts arbitrary 4-byte integers (and silently ignores trailing bytes if `4 < hdr.len <= max_len`), enabling exit-status spoofing/masking and sentinel collision (see `LEAD Q44-G-0040-01`).
- `replace.c:24-38`: strips ESC (`0x1B`), C0/C1 controls (`0x00-0x06`, `0x0B-0x0C`, `0x0E-0x1F`, `0x7F`, `0x80-0xFF`), and UTF-8 BiDi/non-ASCII sequences, preventing terminal escape injection when `replace_chars_stdout`/`replace_chars_stderr` is set. Intentionally permits `\t`, `\n`, `\r`, `\b`, `\a` for terminal progress/formatting (same-line overwrite on remote output is cosmetic and expected by design).
- `toml.c:174-323`: rejects NUL bytes, double/triple quotes, section headers, leading whitespace, and trailing non-comment junk; only parses trusted root-owned files.

## e. Command and option injection (Shell/C/Python)
- None of `remote.c`, `remote.h`, `replace.c`, or `toml.c` execute commands, invoke shells, or set environment variables. `toml.c:308-311` returns `force-user` from root-owned rpc-config files only.

## f. Policy, authorization and state machine
- `remote.c:123-138` interacts with `process_io.c:115,232,336-347,354,404-406`: storing an untrusted negative `status` (e.g., `-1`) in `*status` breaks the `remote_status >= 0` state-machine transition in `process_io.c:232` after `REMOTE_EXITED` closes `stdout_fd`, while storing a non-zero multiple of 256 overrides `local_status` with truncated exit code `0` (see `LEAD Q44-G-0040-01`).
- `remote.c:79-83,109-127`: when `is_service == true`, protocol-violating `MSG_DATA_STDERR`/`MSG_DATA_EXIT_CODE` messages do not transition to `REMOTE_ERROR`, allowing continued flooding and starving `qrexec_process_io` state transitions (`SIGCHLD`, stdout/stderr writes) while `libvchan_data_ready > 0` (see `LEAD Q44-G-0040-02`).
- `remote.c:53-61`: `flush_client_data(stdin_fd, stdin_buf)` returns `WRITE_STDIN_OK` when `stdin_fd == -1` without emptying `stdin_buf` (`write-stdin.c:37-38`), which is handled outside this chunk.

## g. Network and firewall
- Not applicable to this chunk (no network, nftables/iptables, DNS, or proxy rules in `libqrexec/{remote,replace,toml}`).

## h. Error paths and resource exhaustion
- `remote.c:63-128`: **FINDING (`LEAD Q44-G-0040-02`)** - when `is_service == true` (including dom0 `qrexec-daemon` children whose stderr is `/var/log/qubes/qrexec.<vm>.log`), `MSG_DATA_STDERR` (`remote.c:110-113`) and `MSG_DATA_EXIT_CODE` (`remote.c:124-127`) log `LOG(ERROR)` and `continue` in an unbounded `while (libvchan_data_ready > 0)` loop. Every 8-byte invalid frame appends ~90 bytes (>11x amplification) to dom0's root filesystem without rate limit or disconnect and starves the relay loop. (`msg_data_warned` at `remote.c:47` is also call-local, resetting on every call to `handle_remote_data_v2`.)
- `remote.c:94-99`: `WRITE_STDIN_BUFFERED` exits the loop immediately, bounding `stdin_buf` growth so a slow local reader cannot be forced to OOM by remote data.
- `remote.c:178-191`: `read(fd, ...)` returning `EINTR` is not retried and returns `REMOTE_ERROR` (minor reliability issue; `SIGCHLD` is blocked outside `ppoll` in `process_io.c:143`).
- `toml.c:203,209,308-322`: three non-security error-path bugs on root-owned config files: (1) `CHECK_TYPE` calls `toml_invalid_type(v, ...)` instead of `ty`, logging the expected type rather than actual type; (2) missing `ferror(config_file)` check after `getline() == -1` treats read errors (`EISDIR`/`EIO`/`ENOMEM`) as success (`result = 1`); (3) if `force-user` is parsed before a later-line syntax error, `*user` heap allocation is not freed on `goto bad;` (caller `load_service_config_v2` only frees/takes ownership when `res >= 0`). None are attacker-triggerable across trust boundaries.

## i. Historical QSB and duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-087` (2022, unsanitized qrexec log injection): mitigated via `do_replace_chars` and logger separation; `replace.c` is clean.
  - `QSB-089` (2023, memory corruption in `qrexec-daemon` service request handling): different component (`daemon/qrexec-daemon.c`).
  - `ADV:16` / `ADV:31` / `QubesOS/qubes-core-qrexec#256`: covers `policy_pending[256]` OOB read and slot leak in `daemon/qrexec-daemon.c` and NULL deref in `qrexec-daemon-common.c`; does not cover `remote.c`.
  - `QubesOS/qubes-core-qrexec#258` (closed draft PR): performance refactor for fewer vchan reads/writes, not these defects.
  - `ADV:60`: covers `xenconsoled` unbounded console logs in dom0 (where marmarek noted console log truncation was unwanted because legitimate logs could be lost); `LEAD Q44-G-0040-02` is distinct and new, affecting invalid `qrexec` data-vchan protocol frames in `libqrexec/remote.c`.
  - Both `LEAD Q44-G-0040-01` and `LEAD Q44-G-0040-02` are new (unreported in `history.tsv` and `ref/tracker/`) and present identically in `trees/r43`.
