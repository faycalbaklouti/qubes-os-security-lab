# Bug-Class Sweep Checklist: Q44-G-0001 (`qubes-core-vchan-xen/vchan/init.c:1-286`)

Tree: `r44` (compared against `r43`; diff is two added calls to `libvchan__watch_peer_death(ctrl)` at `vchan/init.c:63` and `vchan/init.c:241`, from PR #48).
Scope: All 5 functions (`parse_domid`, `libvchan_server_init`, `libvchan_client_init_async`, `libvchan_client_init_async_finish`, `libvchan_client_init`) plus headers/macros (`vchan/init.c:1-31`).

## a. C memory & integer safety
- **`parse_domid` (`vchan/init.c:33-45`)**: Checked NULL check (`37-38`), leading-zero / sign / whitespace rejection (`39-42`), `strtoul` base-10 overflow (`ULONG_MAX >= DOMID_FIRST_RESERVED (0x7FF0)`), trailing character check (`*endptr`), and cast to `domid_t` (`uint16_t`) (`43-44`). Clean; no integer truncation or signedness issues. Also checked caller widening at `init.c:172-173` (`int own_domid_num = parse_domid(own_domid); if (own_domid_num == DOMID_INVALID)`): `domid_t` fits non-negatively in `int` (`0..65535`).
- **`libvchan_server_init` (`vchan/init.c:47-72`)**: Uses `calloc(1, sizeof(*ctrl))` (`50`), `asprintf` return `< 0` check (`54`). `domain` and `port` are NOT range-checked here (unlike `init.c:79-87`), but all 4 Qubes callers (`qrexec-agent.c:411`, `qrexec-agent-data.c:367`, `qrexec-client.c:398`, `db-daemon.c:729`) pass trusted dom0/local values. No buffer overflow, format string, or uninitialized memory.
- **`libvchan_client_init_async` (`vchan/init.c:74-134`)**: Validates `domain < 0 || (unsigned)domain >= DOMID_FIRST_RESERVED` (`79`) and `port < 0` (`84`). Uses `calloc(1, sizeof(*ctrl))` (`111`). Clean.
- **`libvchan_client_init_async_finish` (`vchan/init.c:136-248`)**:
  - `xs_path_base[255]` with `snprintf` and `(unsigned)v >= sizeof(xs_path_base)` check (`191-195`). Maximum formatted path length for `0 <= domid <= 32751` and `0 <= port <= INT_MAX` is 47 bytes (`/local/domain/32751/data/vchan/32751/2147483647`), well under both 255 and `%.128s` (`198`), and with `/event-channel` appended is 61 bytes + NUL = 62 <= 64, fitting inside Xen `libxenvchan_client_init`'s 64-byte stack buffer (`libxenvchan.so.4.17.0`).
  - `asprintf(&ctrl->xs_path, "%.128s/event-channel", xs_path_base)` (`198-201`): on failure (`v < 0`), `ctrl->xs_path` is left undefined per glibc `asprintf(3)` spec, though `ctrl->xs_path` was `NULL` before line 198 and `libvchan_close` (`io.c:414`) does not free `ctrl->xs_path` when `ctrl->xenvchan == NULL`.
  - `strrchr(ctrl->xs_path, '/')` + `assert(tmp_str)` (`231-233`): invariant guaranteed because `ctrl->xs_path` always ends with `"/event-channel"` from line 198.
  - `len` at `221`: only reached when `tmp_str != NULL` (`209-219`), so `len` is always initialized by `xs_read`.
  - `xs_check_watch` (`144-155`): `libxenstore` asserts `num >= 2` before returning non-NULL `vec`, so `vec[XS_WATCH_TOKEN]` is valid; `vec` is freed on every iteration.
  - Format strings at `174, 204`: fixed format strings (`"%s"`), no attacker-controlled format string.
- **`libvchan_client_init` (`vchan/init.c:250-286`)**: `assert(connect_ret == 0)` (`283`) is guaranteed by loop exit (`connect_ret <= 0`) and prior `if (connect_ret < 0)` (`278`). Minor `EINTR` quirk at `263-275`: if `poll()` returns `-1` with `EINTR` on iteration 2+, stale `vchan_wait.revents` (`POLLIN`) is not cleared, triggering one benign `libvchan_client_init_async_finish()` call (`xs_check_watch` returns `EAGAIN`).
- **Findings**: No memory corruption or integer overflow in `init.c`.

## b. Shared memory & double-fetch
- `init.c` does not directly dereference `ctrl->xenvchan->ring` (shared page setup is inside Xen `libxenvchan_{server,client}_init` at `init.c:56, 235`, and ring I/O is in `vchan/io.c`).
- **XenStore TOCTOU (`init.c:209-235`)**: `libvchan_client_init_async_finish` reads `<xs_path>/event-channel` (`209`), closes `ctrl->xs` (`227`), and calls `libxenvchan_client_init` (`235`) which re-reads `<xs_path>/ring-ref` and `<xs_path>/event-channel` from the untrusted guest's XenStore tree. A malicious guest can write bogus `event-channel` or delete `ring-ref` between `209` and `235`, forcing `libxenvchan_client_init` to return `NULL` and `libvchan_client_init_async_finish` to return `-1`. That fails only the connection to that guest, except in `libvchan_client_init` (`278-281`) where it triggers **LEAD Q44-G-0001-02**.
- **Peer-death lifecycle TOCTOU (`init.c:235-244` and `init.c:56-64`, new in `r44`)**: Between `libxenvchan_client_init` (`235`, mapping the guest's shared ring with `ring->srv_live == 1`) and `libvchan__watch_peer_death` (`241`, calling `io.c:110`), if the peer enters `XEN_DOMINF_dying` or is destroyed, `libvchan__domctl_alive()` returns `0` (`!= 1`), causing `libvchan__watch_peer_death()` to return without setting `ctrl->death_xs` or `ctrl->peer_dead = true`. Recorded as **LEAD Q44-G-0001-01**.

## c. Path, filename & filesystem safety
- No filesystem paths opened or manipulated directly in `init.c`.
- XenStore paths constructed strictly from integer `%d` values (`data/vchan/%d/%d` at `54`, `/local/domain/%d/data/vchan/%d/%d` at `191`, `%.128s/event-channel` at `198`): path traversal (`..`, `/`) is impossible because inputs are decimal integers validated as `0 <= domid < 0x7FF0` and `port >= 0` (client) or trusted integers (server).
- **Findings**: Clean.

## d. Protocol framing & escaping
- No text/wire protocol parsing beyond decimal `domid` (`parse_domid`, `33-45`) and XenStore key existence/non-empty check (`209-224`).
- `parse_domid` does not check for embedded NUL bytes vs `len` returned by `xs_read` (`167`), but `"domid"` is dom0-owned XenStore metadata, not untrusted peer data.
- **Findings**: Clean.

## e. Command & option injection (Shell/C/Python)
- No `system`, `popen`, `exec*`, or environment variable reads in `init.c` (`xs_open(0)` uses `XENSTORED_PATH` inside `libxenstore`, local process env only).
- **Findings**: Clean.

## f. Policy, authorization & state machine
- **Loopback check (`init.c:179-182`)**: Rejects `own_domid_num == ctrl->remote_domain` in client init.
- **Save/restore `domid` change handling (`init.c:146-154, 166-207`)**: Unwatches old `ctrl->xs_path`, resets `ctrl->local_domain = DOMID_INVALID`, re-reads `"domid"`, and rebuilds watch path.
- **Empty `event-channel` bypass of `libvchan__check_domain_alive` (`init.c:209-224`)**: If a guest writes `""` (`len == 0`) to `event-channel`, line 221 returns `1` without calling `libvchan__check_domain_alive()`. When the domain is destroyed, `libxl__destroy_domid` removes `/local/domain/<domid>`, firing the watch and causing `xs_read` to return `NULL` so `213` then detects domain death; minor state-machine asymmetry only.
- **Death-watch setup state machine (`init.c:63, 241` + `io.c:110, 231, 264, 283, 308`)**: `libvchan__watch_peer_death(ctrl)` returns `void` and conflates `libvchan__domctl_alive() == 0` (peer already dying/dead) with `-1` (domctl unavailable in unprivileged VM), leaving `ctrl->death_xs == NULL` and `ctrl->peer_dead == false`. Recorded as **LEAD Q44-G-0001-01**.
- **Fork safety with persistent `death_xs` thread (`init.c:241` + `io.c:112-120`)**: Verified callers that `fork()` after `libvchan_client_init*` (`qrexec-daemon.c:1111, 1296`; `xside.c:187, 1210, 1598`): `qrexec-daemon` child closes FDs >= 3 via `close_range` (`qrexec-daemon.c:1190`) and never touches parent's `vchan`/`death_xs`, while glibc `atfork` protects malloc; `xside.c` children call `exec*`/`_exit(1)`. No deadlock/corruption confirmed.

## g. Network & firewall
- Not applicable (Xen vchan/XenStore IPC library, no networking or nftables code).

## h. Error paths & resource exhaustion
- **`libvchan_server_init` (`init.c:50-71`)**: All error paths clean up (`calloc` -> `asprintf` -> `libxenvchan_server_init` -> `xc_interface_open`). Verified via disassembly of `libxenvchan.so.4.17.0` (`libxenvchan_close` -> `close_xs_srv` at `0x25a0`) that `libxenvchan_close(ctrl->xenvchan)` at `init.c:66` removes the XenStore node via `xs_rm` and frees its copy of `xs_path`.
- **`libvchan_client_init_async` (`init.c:79-133`)**: All error paths cleanly unwind `xs_close(xs)` and `xc_interface_close(xc_handle)`.
- **`libvchan_client_init_async_finish` (`init.c:136-248`)**:
  - Watch-drain loop (`143-163`): `for (;;)` drains `xs_check_watch` until `EAGAIN`. Because `xs_check_watch` pops from an in-memory queue (`libxenstore` reader thread) far faster than a guest can perform xenbus `XS_WRITE` transactions, a guest cannot trap `xs_check_watch` indefinitely; `qubes_wait_for_vchan_connection_with_timeout` still enforces its monotonic deadline, and `libvchan_client_init` intentionally waits without timeout (`qrexec-daemon.c:1627`).
  - `xs_watch` failure at `203-206`: leaves `ctrl->xs_path` non-NULL when returning `-1`; companion `libvchan_close` (`io.c:414`) only frees `ctrl->xs_path` when `ctrl->xenvchan != NULL` (already covered by tracker patch `11327b`).
  - `libvchan_client_init_async_finish` returns `-1` without freeing `ctrl` (intended per `libvchan.h:56-59`), which breaks `libvchan_client_init` (`278-281`).
- **`libvchan_client_init` (`init.c:250-286`)**: Missing `libvchan_close(ctrl)` when `connect_ret < 0` (`278-281`) leaks `ctrl`, `ctrl->xc_handle`, `ctrl->xs` (socket FD, watches, and `libxenstore` reader thread if error occurred before `227`), and `ctrl->xs_path`. Recorded as **LEAD Q44-G-0001-02**.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `vchan`, `libvchan`, `init.c`, `watch_peer_death`, `domctl_alive`, `already cleaned up`, `QSB-010`, `QSB-023`, `QSB-089`:
  - `QSB-010` (2014): `pacat-simple-vchan` unsigned `size_t l` underflow + `vchan/io.c` / Xen XSA-86/87; unrelated to `init.c`.
  - `QSB-023` (2015) / `QSB-089` (2023): Xen races / qrexec `MSG_TRIGGER_SERVICE3` off-by-one; unrelated to `init.c`.
  - `ADV:31` / `QubesOS/qubes-issues#11327` / `ref/tracker/patches/verified/userspace-c/11327b-qubes-core-vchan-xen-init-cleanup-{main,r43}.patch`: **Duplicate of LEAD Q44-G-0001-02** (`init.c:278-281` missing `libvchan_close(ctrl)` and `io.c:414` `xs_path` leak). Still unfixed in both `r44` and `r43`.
  - `ref/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-vchan-xen-main.patch`: Hardening patch adding `domain`/`port` validation and redundant `xs_rm` to `libvchan_server_init` (`init.c:47-72`); confirmed non-security in Qubes callers (all callers pass trusted values, and `libxenvchan_close` already runs `close_xs_srv`).
  - `QubesOS/qubes-core-vchan-xen#49`: Open PR deferring `xc_interface_open` outside dom0 (functional enhancement for restricted privcmd, not a security defect).
  - `AUDIT:upstream-delta-2026-12-14` (`UPSTREAM-DELTA-REVIEW-20261214/leads/qubes-core-vchan-xen-4a64dca06b52.md`): Covers the steady-state shared-ring index double-fetch TOCTOU in `vchan/io.c:240-317` (PR #48). Does **NOT** report **LEAD Q44-G-0001-01** (the init-time peer-death race at `init.c:235-244` + `io.c:110` where `domctl_alive() == 0` disables `death_xs` and leaves `peer_dead == false`).
