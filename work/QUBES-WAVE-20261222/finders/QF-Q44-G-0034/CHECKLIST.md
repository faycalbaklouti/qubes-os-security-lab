# Bug-Class Sweep Checklist: Q44-G-0034

Chunk: `Q44-G-0034` (`qubes-core-qrexec/libqrexec/buffer.c:1-131`, tree `r44`, class `G`, 8 functions)
Comparison tree `r43`: byte-for-byte identical (`diff -u` returned exit 0 with no diff).
Build/visibility context: compiled into `libqrexec-utils.so.4` with `-Wall -Wextra -Werror -fvisibility=hidden -fno-delete-null-pointer-checks -Wvla -Wformat=2` (`qubes-core-qrexec/libqrexec/Makefile:3-12`, no `-DNDEBUG`). Only `buffer_init` has `__attribute__((visibility("default")))` (`libqrexec-utils.h:170-171`); `buffer_free`, `buffer_append`, `buffer_remove`, `buffer_len`, and `buffer_data` have hidden visibility (`libqrexec-utils.h:173-177`).

## a. C memory & integer safety
- **Signed integer overflow & truncation**: Checked `buffer.c:29,34-39,69-71,84-95,109-115`.
  - `BUFFER_LIMIT` is `50000000`, with a compile-time guard `#if BUFFER_LIMIT >= INT_MAX / 2` (`buffer.c:69-71`) ensuring `len + b->buflen` in `buffer_append` (`buffer.c:94-95`) cannot overflow signed 32-bit `int` after `buffer.c:84-91` rejects `< 0` or `> BUFFER_LIMIT` for both operands.
  - `limited_malloc` (`buffer.c:34-39`) checks `__builtin_add_overflow(len, total_mem, &total_mem) || (total_mem > BUFFER_LIMIT) || (len <= 0)` and unconditionally calls `abort()`. `malloc((size_t)len)` (`buffer.c:40-44`) only runs for `1 <= len <= 50000000` and aborts on `NULL`.
  - `limited_free` (`buffer.c:50-53`) checks `len < 0 || total_mem < len` before `free(ptr); total_mem -= len;`, preventing accounting underflow or negative `total_mem`.
  - `buffer_remove` (`buffer.c:109-113`) checks `len < 0 || len > b->buflen` (which also aborts if `b->buflen < 0`), ensuring `newsize = b->buflen - len` is in `[0, b->buflen]`.
  - Checked caller integer conversions: `libqrexec/exec.c:826,889` passes `strlen(desc) + 1` (`size_t` to `int`) where `cmd->service_descriptor_len <= MAX_SERVICE_NAME_LEN` (65000, `exec.c:595`) and total command length is bounded by `MAX_QREXEC_CMD_LEN` (65535, `daemon/qrexec-daemon.c:574`, `agent/qrexec-agent.c:474`, `daemon/qrexec-daemon-common.c:114`); `libqrexec/remote.c:94` passes `hdr.len` (`uint32_t` to `int`) bounded by `max_len` (`4096` or `65536`, `remote.c:66`); `libqrexec/write-stdin.c:46-56` passes `int ret` from `write(fd, buffer_data(buffer), len)` after filtering `ret == -1` where `0 < len <= BUFFER_LIMIT <= INT_MAX`.
- **Buffer bounds & NULL-pointer safety**: Checked `buffer.c:83,96-99,114-117,123-131`.
  - `buffer_append` (`buffer.c:83`) asserts `data != NULL`; all callers pass non-NULL `cmd->command` (`exec.c:826,889`) or `remote_buffer.data` (`process_io.c:134-138` -> `remote.c:94` -> `write-stdin.c:71,84`).
  - `buffer_append` (`buffer.c:96-99`) guards `memcpy(qdata, b->data, (size_t)b->buflen)` with `if (b->data != 0)`, avoiding undefined behavior on `memcpy` from `NULL` when empty, and copies `len` bytes into `qdata + b->buflen` within the newly allocated `b->buflen + len` buffer.
  - `buffer_remove` (`buffer.c:114-117`) copies `newsize` bytes from `b->data + len` only when `newsize > 0` (`len < b->buflen`), strictly within `[0, b->buflen)`.
  - `buffer_data` (`buffer.c:128-131`) is only called by `flush_client_data` (`write-stdin.c:42-46`) after checking `len = buffer_len(buffer); if (!len) return WRITE_STDIN_OK;`.
- **Use-after-free & double-free**: Checked `buffer.c:52,62-67,100-102,118-120`.
  - `buffer_free` (`buffer.c:64-66`) only calls `limited_free` when `b->buflen != 0` and immediately invokes `buffer_init(b)` (`b->buflen = 0; b->data = NULL`). Both `buffer_append` and `buffer_remove` copy out of `b->data` before calling `buffer_free(b)`, then store the new `qdata` and `newsize`.
- **Uninitialized memory / cross-domain heap leak**: Checked `buffer.c:40,52,96-99,115-116`.
  - Every byte of `qdata` in `buffer_append` and `buffer_remove` is overwritten before exposure. `limited_free` does not wipe freed buffers before `free()`, which has no cross-domain impact because every qrexec data process serves a single connection and exits.
- **Format strings**: Checked `buffer.c:37,42,85,89,110`. All `LOG`/`PERROR` calls use constant format strings with matching types (`-Wformat=2 -Werror`).
- **Non-security defects noted**:
  - `buffer.c:85`: `LOG(ERROR, "buffer_append buflen %d", len)` logs `len` instead of `b->buflen` on an unreachable invariant-violation `abort()` path (harmless diagnostic typo).
  - `buffer.c:34-35`: `__builtin_add_overflow(len, total_mem, &total_mem)` updates `total_mem` prior to checking `len <= 0`; harmless because `abort()` immediately terminates the process.
- **Result**: Clean (no cross-boundary security defect).

## b. Shared memory & double-fetch
- Checked `buffer.c:1-131` and callers `remote.c:53-108`, `process_io.c:134-138`.
- `buffer.c` never maps or touches Xen grant rings, vchan shared memory, or X11 SHM pages; it operates solely on private heap memory allocated via `malloc()`. Vchan reads copy into private heap `remote_buffer.data` (`remote.c:71`) before `write_stdin` calls `buffer_append`.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- Checked `buffer.c:1-131` and all `struct buffer` declarations across `r44` (`exec.c:683`, `agent/qrexec-agent-data.c:147`, `daemon/qrexec-client.c:328`).
- `buffer.c` performs no filesystem or path operations. Stack `struct buffer` variables wrapping `file_path` arrays are passed exclusively as `path_buffer` to `find_qrexec_service` and never to any `buffer_*` function.
- **Result**: Clean.

## d. Protocol framing & escaping
- Checked `buffer.c:79-131`, `exec.c:824-827,887-890`, `write-stdin.c:35-92`, `remote.c:53-108`.
- `buffer.c` stores opaque binary byte arrays with explicit integer lengths; no delimiter parsing, NUL-string assumptions, or escaping expansion occurs inside `buffer.c`. `exec.c` explicitly includes the trailing NUL (`strlen(desc) + 1`) when appending service descriptors.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked `buffer.c:1-131`. No `exec*`, `system`, `popen`, shell invocation, or `getenv` calls exist in `buffer.c`.
- **Result**: Clean.

## f. Policy, authorization & state machine
- Checked `buffer.c:30,56-131`, `libqrexec-utils.h:46-51,170-180`, `libqrexec/Makefile:11`, `exec.c:809-835`, `daemon/qrexec-client.c:338`.
- Empty-buffer invariant `(b->buflen == 0) <=> (b->data == NULL)` is enforced across all mutators (`buffer_init`, `buffer_free`, `buffer_append`, `buffer_remove`).
- `static int total_mem` (`buffer.c:30`) is non-atomic and process-global, but `rg` confirms zero multi-threading (`pthread`/`clone`) anywhere in `qubes-core-qrexec`, and hidden visibility (`-fvisibility=hidden`) prevents external multi-threaded libraries from calling `buffer_append`/`buffer_remove`/`buffer_free`.
- Verified `daemon/qrexec-client.c:338` (`find_qrexec_service(command, NULL, NULL, &buf)`): passing `socket_fd == NULL` triggers `goto bad_socket_service` at `exec.c:809-811` and `833-835` before any call to `buffer_append(stdin_buffer, ...)`.
- **Result**: Clean.

## g. Network & firewall
- Checked `buffer.c:1-131` and `exec.c:832-896`. `buffer.c` contains no networking, socket, or firewall logic; TCP qrexec services only buffer the service descriptor prefix before `qubes_tcp_connect()`.
- **Result**: Clean.

## h. Error paths & resource exhaustion
- **Peak memory accounting & `BUFFER_LIMIT` `abort()`**: Checked `buffer.c:29-46,94-102,113-120`, `remote.c:53-108`, `write-stdin.c:35-92`, `process_io.c:246-325`.
  - Both `buffer_append` (`buffer.c:95,100`) and `buffer_remove` (`buffer.c:115,118`) call `limited_malloc(newsize)` before `buffer_free(b)`, temporarily doubling `total_mem` (`2 * b->buflen + len` on append, `2 * b->buflen - len` on shrink). A hypothetical single buffer > 25 MB (`BUFFER_LIMIT / 2`) would abort even when shrinking via `buffer_remove(b, 1)`.
  - Verified unreachable in Qubes OS: `handle_remote_data_v2` (`remote.c:53-60`) runs `flush_client_data(stdin_fd, stdin_buf)` first and returns `REMOTE_OK` immediately without reading vchan if any bytes remain buffered (`WRITE_STDIN_BUFFERED`). When `stdin_buf` is empty, it reads at most one chunk (`hdr.len <= 65536`, `remote.c:66`), calls `write_stdin` which appends at most 65536 bytes on `EAGAIN` (`write-stdin.c:84`), and exits the loop (`remote.c:98-99`). Initial descriptor buffering in `find_qrexec_service` (`exec.c:826,889`) adds at most ~65.2 KB once before IO begins. Thus `b->buflen <= ~65.5 KB` and peak `total_mem <= ~131 KB` (vs 50,000,000 `BUFFER_LIMIT`).
- **Quadratic CPU exhaustion (`O(N^2)` reallocation/copy)**: Checked `buffer.c:94-102,113-120`, `remote.c:53-108`, `write-stdin.c:35-92`.
  - Because `remote.c` never reads from vchan while `buffer_len(stdin_buf) > 0`, `write_stdin` never repeatedly appends small chunks to a growing buffer (`write-stdin.c:70-71` is not reached via `handle_remote_data_v2`). `buffer_remove` only shifts up to 64 KB as local pipe/socket kernel buffers drain on `POLLOUT`, so an untrusted peer cannot trigger quadratic CPU burn.
- **Process-isolation impact of `abort()`**: Checked `daemon/qrexec-daemon.c:1252,1286`, `daemon/qrexec-daemon-common.c:499`, `daemon/qrexec-client.c:298,382`, `agent/qrexec-agent-data.c:139,202,324,348`, `agent/qrexec-client-vm.c:337,341`, `agent/qrexec-fork-server.c:100`.
  - Every production caller runs in a forked per-request child (`qrexec-daemon` child, `qrexec-agent`/`qrexec-fork-server` child) or standalone per-call process (`qrexec-client`, `qrexec-client-vm`), never in the parent `qrexec-daemon` or `qrexec-agent` event loop.
- **Out-of-chunk observations**: Production single-call processes exit without calling `buffer_free(&stdin_buf)` (OS reclaims on exit); `fuzz/qrexec_remote_fuzzer.c` (class `NB`, non-production) likewise omits `buffer_free(&stdin_buf)`.
- **Result**: Clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Historical `qubes-core-qrexec` entries (`QSB-038`, `QSB-089`, `ADV:16`, `ADV:31`, `ADV:50`, `qubes-core-qrexec#256/#257/#258/#261/#262`) concern `qrexec-daemon.c`, `qrexec-daemon-common.c`, `qrexec-agent.c`, `qrexec/policy/*`, and `txrx-vchan.c`; none report a vulnerability in `libqrexec/buffer.c`.
  - Prior C boundary audit (`ref/tracker/verification/02-gemini-4-carbon-c-boundary-review.md:265`) noted `libqrexec/buffer.c` as memory-safe (`BUFFER_LIMIT` + `__builtin_add_overflow`).
  - Cross-repo similarity check (`qubesidx.py similar` on `limited_malloc`, `buffer_append`, `buffer_remove`, and `qubesidx.py query`): sibling implementations `qubes-core-qubesdb/daemon/buffer.c` (chunk `Q44-G-0054`, missing cap/overflow checks already tracked in `ADV:06`) and `qubes-gui-daemon/gui-common/double-buffer.c` (chunk `Q44-G-0005`, `qubes-gui-daemon#190` / `qubes-issues#11326`) are distinct codebases; `libqrexec/buffer.c` does not have those defects.
- **Result**: Clean (no missed QSB variants or regressions).
