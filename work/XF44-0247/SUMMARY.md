# Chunk X44-0247 Summary (`tools/vchan/vchan-socket-proxy.c`)

- Chunk: `X44-0247` | Tree: `r44` (Xen 4.22.0 + Qubes patch queue, patch `0607`) | Class: `G` | Lines: `1-582`
- Comparison trees checked: `r43` (identical, `diff -u` empty) and upstream `/srv/qubes-lab/repos/xen` `dev-qubes` (identical, `diff -u` empty).

## Function Counts (`LEDGER.tsv`)

| Category | Count | Functions |
|---|---:|---|
| Total functions | 10 | `usage`, `vchan_wr`, `socket_wr`, `set_nonblocking`, `connect_socket`, `listen_socket`, `connect_vchan`, `discard_buffers`, `data_loop`, `main` |
| `clean` | 4 | `vchan_wr`, `set_nonblocking`, `listen_socket`, `connect_vchan` |
| `lead` | 4 | `socket_wr`, `discard_buffers`, `data_loop`, `main` |
| `unreachable` | 2 | `usage`, `connect_socket` |
| `not-built` | 0 | none |

`ledger_check.py X44-0247 LEDGER.tsv`: `OK X44-0247 rows=10`.

## Leads by Confidence (7 leads)

### High defect, high trigger under Qubes defaults (dom0 CPU spin / proxy hang / QMP session framing)
1. **`X44-0247-01`** (`tools/vchan/vchan-socket-proxy.c:286`, **new**) — Unbounded `while (libxenvchan_data_ready(ctrl))` loop in `discard_buffers()`: a compromised HVM stubdom sets `srv_live = 0` while advancing `rd_prod` on the shared ring page, trapping dom0's `vchan-socket-proxy` in a 100%-CPU infinite loop after closing `libxl`'s UNIX socket (and racing `rd_prod = rd_cons` kills the daemon via `exit(1)`).
2. **`X44-0247-02`** (`tools/vchan/vchan-socket-proxy.c:353`, **new**) — Unconditional `libxenvchan_wait(state->ctrl)` after `vchan_wr()` inside `while (insiz)` on UNIX socket EOF in `data_loop()`: hangs dom0's proxy permanently even after `insiz` drains to `0` if the stubdom sends no event-channel notify, or spins a dom0 CPU core at 100% if the stubdom keeps the write ring full and signals continuously.
3. **`X44-0247-04`** (`tools/vchan/vchan-socket-proxy.c:546`, **partially known; deterministic `watch_ret` reuse path new**) — `state.ctrl->blocking` is never initialized to `0` in `vchan-socket-proxy.c` (nor in `tools/libs/vchan/init.c`); `free(watch_ret)` at `connect_vchan():257` immediately before `malloc(88)` in `libxenvchan_client_init()` puts Qubes' own `.../qmp-vchan/event-channel` watch path (or any stubdom-created 10..25-byte child path) in the glibc `0x60` tcache bin with byte offset 28 holding `'n'` (`0x6e`, bit 2 = `1`), flipping `ctrl->blocking = 1` and letting the stubdom hang dom0's proxy in `libxenvchan_write()`/`libxenvchan_read()`.
4. **`X44-0247-03`** (`tools/vchan/vchan-socket-proxy.c:377`, **partially known in tracker advisory 31; `insiz` and normal-EOF `outsiz` carryover new**) — `data_loop()` checks `reconnect_marker_value != -1` in dom0 client mode without checking `is_server` (Qubes patch `0607` + `0608` `--reconnect-marker=1`): a stubdom sending `0x01` closes `libxl`'s active QMP socket (double `close()` -> `EBADF`) and leaves trailing `outbuf` and unwritten `inbuf` carried into the next `libxl` QMP connection; normal socket EOF (`:362`) also leaves stale `outsiz` for the next connection.

### Medium defect, high trigger under Qubes defaults (dom0 proxy termination / transient spin)
5. **`X44-0247-06`** (`tools/vchan/vchan-socket-proxy.c:127`, **new**) — No `SIGPIPE` ignore anywhere in `vchan-socket-proxy.c`, `socket_wr()`/`vchan_wr()`/`data_loop()` call `exit(1)` on peer disconnect / `EPIPE` / `EINTR` (killing the persistent dom0 QMP proxy instead of ending one session), and `while (outsiz) socket_wr(state->output_fd)` (`:332-333`) busy-spins on `O_NONBLOCK` `EAGAIN` (missing `set_nonblocking(fd, 0)` that `node-select.c:177` had).
6. **`X44-0247-07`** (`tools/vchan/vchan-socket-proxy.c:555`, **new**) — When `libxenvchan_write()` for the 1-byte reconnect marker in `main()` returns `!= 1` (stubdom leaves write ring full or `srv_live == 0`), `main()` breaks out of the outer `for (;;)` daemon loop and exits with misleading status `0` (and double-closes `output_fd == input_fd`).

### High defect, low trigger under Qubes defaults (memory safety, previously tracked)
7. **`X44-0247-05`** (`tools/vchan/vchan-socket-proxy.c:364`, **duplicate of tracker F3 / advisory 31 Bug 3 / held kit `xen-vchan-socket-proxy-eagain`, still unfixed**) — When `read(state->input_fd, ...)` returns `-1` with `errno == EAGAIN`, execution falls through into `fprintf(..., "%.*s", -1, ...)` (if `verbose`) and `if (ret) insiz += ret;`, underflowing `insiz` to `-1` and passing `(size_t)-1` to `libxenvchan_write()` and `memmove()`. Not stubdom-triggerable on dom0's private single-reader `AF_UNIX` `SOCK_STREAM` socket under Qubes defaults.

## Scope Note Verification & Minor Dom0-Only Notes
- `scope.tsv` class `G` and reachability note are accurate for dom0 client mode (`tools/libs/light/libxl_dm.c:2380-2452` runs `vchan-socket-proxy` for every HVM qube with a Linux stub domain, including `sys-net` and `sys-usb`). Minor refinements: `usage()` and `connect_socket()` are not reached in dom0 under Qubes defaults, and `connect_vchan()` also reads stubdom-writable XenStore nodes/watches under `.../qmp-vchan`.
- Minor dom0-CLI-only non-security defects observed (not filed as leads): `getopt_long()` optstring `"m:vs:"` at line 437 omits `r:` despite `usage()` line 58; `atoi(optarg)` at line 457 accepts non-numeric strings as `0`; `connect_socket()`/`listen_socket()` lines 156/192 parse `""` as fd `0` and omit `< FD_SETSIZE` checks; lines 163/198 use `%zd` for `size_t`; `FD_ISSET` at lines 344/368 omits `!= -1` guards; `select()` at line 325 exits on `EINTR`; `xs_write()` failure at line 505 skips `xs_close(xs)` before `return 1`.

## Model Record (from transcript)
- All steps (source reading, function-by-function ledger, bug-class checklist, duplicate/variant search, findings, and summary): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks).
