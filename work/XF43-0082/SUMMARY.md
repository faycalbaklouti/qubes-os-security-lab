# Summary — Lane XF43-0082 (Chunk X43-0082)

- **Chunk:** `X43-0082` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9) | class `G` (`G11 dom0 tools`)
- **File:** `tools/vchan/vchan-socket-proxy.c:1-582` (582 lines, 10 functions, all `built=yes`; touched by Qubes Patch `609` `0609-vchan-socket-proxy-add-reconnect-marker-support.patch`)
- **Upstream / `r44` comparison:** Byte-identical to `/srv/lanes/xenwave/trees/r44/tools/vchan/vchan-socket-proxy.c` (0 diff lines) and to newest upstream `QubesOS/xen dev-qubes` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, 0 diff lines).
- **Scope check (`scope.tsv`):** Confirmed accurate for HVM qubes with PV64 Linux stub domains (`qubes-core-admin/templates/libvirt/xen.xml:187-200`, `tools/libs/light/libxl_dm.c:2624,2636-2695`). Refinement: under Qubes defaults, dom0 runs `vchan-socket-proxy` exclusively in **client** mode with `--reconnect-marker=1` (`libxl_dm.c:2666-2672`), while server mode (`connect_socket()`, `main:476-481,513-533`) runs inside the untrusted stub domain (`qubes-vmm-xen-stubdom-linux/rootfs/init:212`). PVH AppVMs have no stub domain and do not spawn `vchan-socket-proxy`.

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count | Functions |
|---|---:|---|
| Total functions | 10 | `usage`, `vchan_wr`, `socket_wr`, `set_nonblocking`, `connect_socket`, `listen_socket`, `connect_vchan`, `discard_buffers`, `data_loop`, `main` |
| `clean` | 2 | `set_nonblocking`, `listen_socket` |
| `lead` | 6 | `vchan_wr`, `socket_wr`, `connect_vchan`, `discard_buffers`, `data_loop`, `main` |
| `unreachable` | 2 | `usage`, `connect_socket` |
| `not-built` | 0 | — |

`ledger_check.py X43-0082 LEDGER.tsv`: `OK X43-0082 rows=10`.

## Leads by Confidence (8 Leads in `FINDINGS.md`)

### High defect, high trigger under Qubes defaults (6)
1. **`X43-0082-01`** (`tools/vchan/vchan-socket-proxy.c:286`) — Unbounded `while (libxenvchan_data_ready(ctrl))` loop in `discard_buffers()` (and sibling loop at `data_loop:370-404`) lets a stubdom livelock dom0 `vchan-socket-proxy` at 100% CPU forever or terminate it via TOCTOU `exit(1)`. (Tracker: `r44` counterpart `XF44-0247-01`.)
2. **`X43-0082-02`** (`tools/vchan/vchan-socket-proxy.c:355`) — Unconditional blocking `libxenvchan_wait()` after `vchan_wr()` on UNIX socket EOF (`ret == 0` with `insiz > 0`) hangs dom0 `vchan-socket-proxy` indefinitely even after `insiz` drains to `0`. (Tracker: `r44` counterpart `XF44-0247-02`.)
3. **`X43-0082-03`** (`tools/vchan/vchan-socket-proxy.c:377`) — Qubes Patch 609 runs server-side reconnect-marker parsing in dom0 client mode too, and neither `data_loop()` (`362,398`) nor `main()` (`561-569`) clears `outsiz`/`insiz` across connections, letting a stubdom sending `0x01` + bytes disconnect QMP client #1 and inject stale `outbuf` bytes into QMP client #2 (and carry stale `inbuf`). (Tracker: `r44` counterpart `XF44-0247-03`.)
4. **`X43-0082-04`** (`tools/vchan/vchan-socket-proxy.c:546`) — `state.ctrl->blocking` is never initialized by `libxenvchan_client_init()`/`server_init()` (`malloc`) or `vchan-socket-proxy.c`; `free(watch_ret)` at `connect_vchan:257` immediately before `malloc(88)` recycles a glibc `0x60` tcache chunk from Qubes' `.../qmp-vchan/event-channel` (or any stubdom 10..25-byte child key) with byte offset 28 = `'n'` (`0x6e`, bit 2 = `1`), deterministically setting `ctrl->blocking = 1` and enabling blocking hangs in `main:555`, `vchan_wr:108`, `data_loop:371`, and `discard_buffers:287`. (Tracker: `audit/phase2/stubdom-virt.md:108`, `r44` counterpart `XF44-0247-04`.)
5. **`X43-0082-06`** (`tools/vchan/vchan-socket-proxy.c:127`) — `SIGPIPE` is left at `SIG_DFL` (`libxl_exec.c:89`), `socket_wr()` / `vchan_wr()` / `data_loop:374` call `exit(1)` on peer-triggerable disconnect errors, and `data_loop:332-333` busy-spins at 100% CPU calling non-blocking `socket_wr()` on `EAGAIN`. (Tracker: `r44` counterpart `XF44-0247-06`.)
6. **`X43-0082-07`** (`tools/vchan/vchan-socket-proxy.c:555`) — Failed 1-byte reconnect-marker write (`libxenvchan_write() != 1`, trivially induced by stubdom filling the write ring or clearing `srv_live`) breaks out of `main()`'s persistent daemon loop and permanently exits dom0 `vchan-socket-proxy` with status `0`. (Tracker: `r44` counterpart `XF44-0247-07`.)

### Medium defect, high trigger under Qubes defaults (1)
7. **`X43-0082-08`** (`tools/vchan/vchan-socket-proxy.c:255`) — `connect_vchan()` waits in `xs_read_watch()` with no timeout, no client-socket disconnect detection, and no backoff, allowing a stubdom that omits `ring-ref` to stall all later QMP clients forever or amplify stubdom XenStore writes into unthrottled `libxenvchan_client_init()` + `xc_domain_getinfo_single()` retries in dom0. (Not filed as a separate lead in `XF44-0247`.)

### High defect, low trigger under Qubes defaults (1)
8. **`X43-0082-05`** (`tools/vchan/vchan-socket-proxy.c:364`) — `read()` returning `-1` with `errno == EAGAIN` falls through `346` into `if (ret) insiz += ret`, underflowing `insiz` to `-1` and causing `vchan_wr()` to call `libxenvchan_write(ctrl, inbuf, SIZE_MAX)` (leaking up to 1 MiB past `inbuf` into stubdom's ring) followed by an OOB `memmove()` crash (or `inbuf[-1]` write if ring full). Low trigger under Qubes defaults because `state->input_fd` is an exclusive single-reader local dom0 `AF_UNIX` `SOCK_STREAM` fd. (Already tracked in `audit/phase2/stubdom-virt.md` F3, `work/XK-e2e2/kits/xen-vchan-socket-proxy-eagain`, and `XF44-0247-05`; still unfixed upstream.)

## Additional Non-Security Bugs Noted
- Double `close()` of `state->input_fd == state->output_fd` at `data_loop:334-337`, `data_loop:394-397`, and `main:572-575` (`EBADF` in single-threaded process; contrast with `data_loop:358`).
- `getopt_long` short optstring `"m:vs:"` at `main:437` omits `r:` documented in `usage:58`; `atoi()` at `main:457` silently accepts non-numeric strings as `0`; empty `path_or_fd` parses as fd `0` at `156-157` and `192-193`; `%zd` used for `size_t` at `163,198`; missing `)` typo at `251`; missing `!= -1` guards on `FD_ISSET` at `344,368` (currently unreachable as `-1`).

## Model Record (from Session Transcript)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`) — verified from `$PI_SESSION_FILE` (`31` assistant messages, `0` refusal fallbacks).
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:** metadata/scope inspection, sequential source review, incremental `LEDGER.tsv` + `LEDGER.times` construction, 12-class `CHECKLIST.md` audit, upstream/`r44`/tracker duplicate searches and `xenidx.py` variant analysis, `FINDINGS.md` and `SUMMARY.md` authoring, and `ledger_check.py` validation.
- No subagents were started, no patches or public prose were written, and nothing was pushed, posted, or mailed.
