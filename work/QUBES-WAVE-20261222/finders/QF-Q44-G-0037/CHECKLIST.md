# Bug-Class Sweep Checklist: Q44-G-0037

Chunk: `qubes-core-qrexec/libqrexec/ioall.c:1-342`; `qubes-core-qrexec/libqrexec/ioall.h:1-5` (tree `r44`, identical to `r43`).

## a. C memory and integer safety
- Checked `write_all` (`ioall.c:56-71`) and `read_all` (`ioall.c:73-99`):
  - Both accept `int size` and track `int written` / `int got_read` and `int ret`. If a caller ever passed a negative `size` (or truncated a `uint32_t >= 2^31`), the `while` loop would not execute and the function would return `1` without transferring data. Verified all callers in `qubes-core-qrexec`: `remote.c:66,118,169,180` (`<= 65536`), `daemon/qrexec-daemon.c:568-579,588,695,722,732` (`<= MAX_QREXEC_CMD_LEN = 65535` or fixed `sizeof`), `daemon/qrexec-daemon-common.c:28-45,74-102,114,292-294` (`2 <= service_length <= 65535` or fixed `sizeof`), `agent/qrexec-agent.c:474,507-514` (`<= 65535`), `agent/qrexec-agent-data.c:154-160` (`<= 65000`), `agent/qrexec-client-vm.c:274-282`, and `agent/qrexec-fork-server.c:71-84,149` (`1 <= cmdline_len <= INT_MAX` or `sizeof(info)`). No overflow, out-of-bounds read/write, or uninitialized buffer disclosure occurs in `qubes-core-qrexec`.
  - `write_all` and `read_all` loop properly over partial writes/reads and `EINTR`. `write_all` returns `0` immediately on `EAGAIN`; in `remote.c:118`, if client fd 2 shares an open file description with fd 1 (made non-blocking by `process_io.c:155`), a full pipe can drop remote stderr and log an error (minor local reliability quirk, no cross-boundary security impact).
- Checked `qubes_read_all_to_malloc` (`ioall.c:102-197`):
  - Compile-time check `PTRDIFF_MAX >= INT_MAX` (`ioall.c:106`).
  - Runtime checks abort on `max_bytes > INT_MAX` (`ioall.c:107-113`), `buf_size < 2 || buf_size > max_bytes` (`ioall.c:114-120`), or initial `malloc` failure (`ioall.c:121-125`). Note minor doc/code mismatch: `libqrexec-utils.h:429` states `initial_buffer_size` must be at least 1, whereas `ioall.c:114` requires `>= 2` (all callers pass 35 or 64).
  - Loop invariant `0 <= offset < buf_size <= max_bytes <= INT_MAX` holds across every branch: `to_read = buf_size - offset >= 1`; on EOF (`ioall.c:145-150`), `buf[offset] = 0` is strictly in-bounds; on full buffer (`ioall.c:154-188`), `buf_size >= max_bytes` frees `buf` and returns `NULL` (`ENOBUFS`, `*len == 0`), limiting payload to `max_bytes - 1` bytes plus NUL; 1.5x growth checks `max_bytes - buf_size > buf_size / 2` before adding `buf_size / 2` (since `buf_size >= 2`, growth strictly increases `buf_size` without integer overflow); `realloc` failure (`ioall.c:172-182`) frees the old `buf` and returns `NULL` (`ENOMEM`).
  - No buffer overflow, off-by-one NUL write, integer overflow, use-after-free, double-free, or format string vulnerability found.
- Checked `copy_fd_all` (`ioall.c:199-219`):
  - Fixed 4096-byte stack buffer, reads up to `sizeof(buf)`, forwards positive `ret <= 4096` to `write_all`. Also unreachable dead code in `libqrexec-utils.so` (`-fvisibility=hidden`, no declaration in `libqrexec-utils.h`, zero callers in `qubes-core-qrexec`).
- Checked `qubes_sendmsg_all` (`ioall.c:221-251`):
  - Loops while `msg->msg_iovlen > 0` (`ioall.c:223`), passes `MSG_NOSIGNAL`, retries `EAGAIN`/`EWOULDBLOCK`/`EINTR`, and advances `msg->msg_iov`/`msg->msg_iovlen` cleanly across partial sends and zero-length leading, middle, or trailing iovecs (`ioall.c:236-248`). Never performs pointer arithmetic (`v->iov_base += unsigned_res`) on zero-length iovecs (`unsigned_res < 0` is always false) and stops when `msg->msg_iovlen == 0`.
  - Format string `LOG(ERROR, "sendmsg(): %m")` (`ioall.c:231`) uses a constant literal (`%m` supported under `-D_GNU_SOURCE`, and `log.c:61` preserves `errno`).
- Checked `qubesd_call` (`ioall.c:253-256`) and `qubesd_call2` (`ioall.c:258-342`):
  - `qubesd_call2:300` computes `offsetof(struct sockaddr_un, sun_path) + sizeof(QUBESD_SOCK)` (2 + 17 = 19 bytes, strictly within `sockaddr_un`).
  - `qubesd_call2:326` validates `*out_len >= 2` and `strlen(buf) < *out_len` (confirming at least one NUL byte within the received response) before returning `buf`.
  - No memory corruption or uninitialized-memory leak found.
  - **Found (error/FD lifetime defect, tracked in `FINDINGS.md` as `LEAD Q44-G-0037-01`)**: `qubesd_call2` calls `qubes_read_all_to_malloc(sock, ...)` at `ioall.c:325`, which closes `sock` at `ioall.c:195`, and then unconditionally calls `close(sock)` a second time at `ioall.c:335`.

## b. Shared memory and double-fetch
- Checked `ioall.c:1-342` and `ioall.h:1-5`: no Xen grant rings, vchan ring operations, X11 SHM, or QubesDB/XenStore reads appear in this chunk. All I/O uses kernel-copied `read`/`write`/`sendmsg` syscalls on POSIX file descriptors and local `AF_UNIX` sockets. Clean.

## c. Path, filename, and filesystem safety
- Checked `ioall.c:36,285-302`: the only filesystem path in the chunk is the compile-time constant `QUBESD_SOCK` (`"/run/qubesd.sock"`), used solely with `connect(AF_UNIX, ...)`. No path concatenation, symlinks, temp files, or `open()` calls exist in this chunk. Clean.

## d. Protocol framing and escaping
- Checked `qubesd_call2` (`ioall.c:265-283`) against the `qubesd` server parser in `qubes-core-admin/qubes/api/__init__.py:426-446`:
  - `qubesd_call2` constructs `<method>+<arg> dom0 <keyword|name> <dest>\0<payload>` without validating `dest`, `method`, or `arg` for spaces or `+` (note commented-out `assert(valid_keyword(...))` and `assert(valid_qube_name(...))` at `ioall.c:269,273`).
  - Traced all callers in `r44`: `daemon/qrexec-daemon-common.c:138,171,225` and `daemon/qrexec-client.c:427` pass hardcoded literals for `method` (`"admin.vm.CreateDisposable"`, `"admin.vm.Start"`, `"admin.vm.Kill"`), `arg` (`""`), and `payload` (`""` or `"uuid"`). `dest` comes either from `qrexec-policy-daemon` (which resolves targets against `request.system_info["domains"]` in `qrexec/policy/parser.py:823,839,860`), from a `qubesd` `admin.vm.CreateDisposable` response (`qrexec-daemon-common.c:158`), or from a dom0 CLI argument (`qrexec-client.c:427`). Moreover, `qubesd` (`qubes/api/__init__.py:432-438`) rejects any `dest_type != b"name"` except `keyword adminvm`. An untrusted guest cannot inject framing delimiters into `qubesd_call2`.
  - `qubesd_call2:326` checks `*out_len < 2 || strlen(buf) >= *out_len` to reject truncated or NUL-less responses; callers (`qrexec-daemon-common.c:143-157,174-183`) additionally check `memcmp(buf, "0", 2) == 0` and verify no interior NULs in the returned VM name. Clean.

## e. Command and option injection (Shell/C/Python)
- Checked `ioall.c:1-342` and `ioall.h:1-5`: no `exec*`, `system`, `popen`, `fork`, or environment variable usage exists in this chunk. Clean.

## f. Policy, authorization, and state machine
- Checked `ioall.c:1-342`: `ioall.c` implements transport I/O and `/run/qubesd.sock` RPC framing only. Policy evaluation happens upstream in `qrexec-daemon.c` (`connect_daemon_socket`, `parse_policy_response`), which fails closed (`RESPONSE_MALFORMED` -> `QREXEC_EXIT_REQUEST_REFUSED`) if `qubes_read_all_to_malloc` returns `NULL` (including on `ENOBUFS` when response >= 4096 bytes).
- Checked `set_block(fd)` side effect in `read_all` (`ioall.c:91-94`): permanently clears `O_NONBLOCK` on the first read without restoring it, and `read_all` assumes blocking reads for subsequent bytes. Verified all `qubes-core-qrexec` callers (`qrexec-daemon.c`, `qrexec-daemon-common.c`, `qrexec-fork-server.c`) already use blocking local Unix sockets (`do_accept`, `accept`, `socket`). Clean.

## g. Network and firewall
- Checked `ioall.c:1-342`: no network interfaces, IP sockets, routing, DNS, or nftables/iptables rules; only `AF_UNIX` local socket communication (`/run/qubesd.sock`). Not applicable / clean.

## h. Error paths and resource exhaustion
- **Double close and `errno` clobber (`LEAD Q44-G-0037-01`)**: `qubesd_call2` (`ioall.c:325,334-335`) calls `qubes_read_all_to_malloc(sock, ...)` (which closes `sock` at `ioall.c:195`) without resetting `sock = -1`, so `out:` at `ioall.c:335` unconditionally calls `close(sock)` a second time on every call (success, read error, and truncated-response `fail:` paths). On read failure this clobbers `errno` to `EBADF`; in multi-threaded consumers of exported `libqrexec-utils.so`, it would create an FD-reuse race. In shipped Qubes OS callers (`qrexec-daemon` forked child `handle_execute_service_child` and `qrexec-client`), execution is single-threaded with no FD-opening signal handlers (`qrexec-daemon.c:780-793,1303`; `qrexec-client.c:262`), so the second close always returns `EBADF` harmlessly.
- **Unbounded busy-wait on `EAGAIN`/`EWOULDBLOCK`**: `qubes_read_all_to_malloc` (`ioall.c:136`) and `qubes_sendmsg_all` (`ioall.c:229`) spin in a tight loop on `EAGAIN`/`EWOULDBLOCK`, which would consume 100% CPU or ignore `SO_RCVTIMEO`/`SO_SNDTIMEO` if given a non-blocking or timed-out socket. Verified all callers in `r44` (`ioall.c:290`, `qrexec-daemon.c:1071,1105`) create fresh blocking `AF_UNIX` sockets with no timeouts set.
- **`qubes_sendmsg_all` partial write with `msg_control`**: `ioall.c:223-249` does not clear `msg->msg_control` / `msg->msg_controllen` after a partial `sendmsg`, which would resend ancillary data on retry for callers passing control messages; the sole caller in `r44` (`qubesd_call2` at `ioall.c:304-315`) sets `msg_control = NULL, msg_controllen = 0`.
- **Memory bounds**: `qubes_read_all_to_malloc` enforces caller-supplied `max_bytes` (`4096` in `qrexec-daemon.c:1088,1147`, `65535` in `ioall.c:324`) and frees `buf` on every error path. `qubesd_call2:339` frees `buf` on `fail:`. No guest-triggerable memory or FD leak found in this chunk.
- **FD leak check**: `qubesd_call2` closes `sock` on all pre-read failure paths (`connect`, `qubes_sendmsg_all`, `shutdown`) via `goto fail -> out`. `qubes_read_all_to_malloc` closes `fd` on all non-abort paths (`ioall.c:195`).

## i. Historical QSB and duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` for `ioall`, `libqrexec`, `qubesd_call`, `qubes_read_all_to_malloc`, `qubes_sendmsg_all`, `read_all`, `write_all`, `copy_fd_all`, `double close`, and `qubes-core-qrexec` QSBs (`QSB-010`, `QSB-038`, `QSB-087`, `QSB-089`, `QSB-099`, `QSB-104`, `QSB-118`, `QSB-119`, `QSB-120`, plus `ADV:16`, `ADV:20`, `ADV:31` and `QubesOS/qubes-core-qrexec#258`). None of the historical QSBs cover `libqrexec/ioall.c`.
- Searched `/srv/lanes/qubeswave/ref/tracker/`: the `qubesd_call2()` double-close defect (`LEAD Q44-G-0037-01`) was **already found and verified** in `/srv/lanes/qubeswave/ref/tracker/work/LHF-SWEEP-C-20261217-ver/proof-for-publish/qubes-core-qrexec__qubesd_call-double-close/README.md` (and `SUMMARY.md` item 5 / `tracker-notes.md` Lead 5), classified as `bug:low` (reliability bug, not security, tracker-only) and verified live on `qubes-core-qrexec-libs-4.3.15-1.fc41`.
- Checked `r43` vs `r44`: `diff -u` confirms both `qubes-core-qrexec/libqrexec/ioall.c` and `qubes-core-qrexec/libqrexec/ioall.h` are byte-for-byte identical between `r43` and `r44`.
