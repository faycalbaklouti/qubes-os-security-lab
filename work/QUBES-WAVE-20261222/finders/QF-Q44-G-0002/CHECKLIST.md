# Bug-Class Audit Checklist: Q44-G-0002

Chunk: `Q44-G-0002` (`r44`, class `G`, 621 lines, 18 functions/blocks)
Files:
- `qubes-core-vchan-xen/vchan/io.c:1-490`
- `qubes-core-vchan-xen/vchan/libvchan.h:1-80`
- `qubes-core-vchan-xen/vchan/libvchan_private.h:1-51`

---

## (a) C memory & integer safety
- **Buffer sizing and string formatting (`io.c:103-106`):** `path[32]` holds `"@releaseDomain/%d"` (15 + up to 11 + 1 = 27 bytes <= 32). Bounded via `snprintf`. No overflow or truncation.
- **Unchecked `strdup()` on OOM (`io.c:378-380`):** `xs_dir_path = strdup(ctrl->xs_path); last_slash = strrchr(xs_dir_path, '/');` lacks a NULL check on `xs_dir_path`. Under OOM during first server `libvchan_wait()`, this would NULL-dereference in `strrchr()`. Not attacker-triggerable (OOM reliability bug only).
- **Signedness / truncation in `libvchan_write` (`io.c:223-255`), `libvchan_send` (`io.c:257-274`), `libvchan_read` (`io.c:276-292`), `libvchan_recv` (`io.c:301-318`):**
  - Disassembly of `/usr/lib/x86_64-linux-gnu/libxenvchan.so.4.17.0` confirmed that both `libxenvchan_buffer_space` and `libxenvchan_data_ready` clamp out-of-range ring differences using unsigned comparison (`ring_size < diff` -> return `0`), and both `libxenvchan_client_init` (`10 <= order <= 20`) and `libxenvchan_server_init` (`<= 0x100000`) cap `order <= 20`, so `1U << order` never shifts by >= 32 and `libxenvchan_buffer_space` / `libxenvchan_data_ready` never return negative values.
  - `libvchan_write` returns `int` from `size_t pos` (`io.c:254`), matching the `libxenvchan_write` ABI; all `r44` callers pass bounded chunk sizes (`<= 64 KiB` or `int`).
  - `if ((size_t)space > size - pos) space = size - pos;` (`io.c:247-248`) is safe because `0 < space <= 1 MiB` so `size - pos < space` always fits in `int`.
- **Uninitialized struct padding/stack bytes (`io.c:63,70-79`, `io.c:462,478-482`):** `struct evtchn_status evst` is not zero-initialized before `xc_evtchn_status()`, but it is only copied into the Xen hypervisor (more privileged than caller) and never sent to a peer guest. No cross-boundary info leak.
- **Memory leak on failed async client teardown (`io.c:414-425`):** `libvchan_close()` checks `if (ctrl->xenvchan && ctrl->xs_path)`, which skips `free(ctrl->xs_path)` when `libvchan_client_init_async_finish()` failed after `asprintf(&ctrl->xs_path, ...)` (`init.c:199`) and before `ctrl->xenvchan` was set (`init.c:236`). Minor non-security leak (~50 bytes on error path).
- **Shared-ring pointer dereference on disconnect (`io.c:484-485`):** `ctrl->xenvchan->ring->srv_live = 0;` cannot fault because Xen `gntdev` holds a `GNTMAP_host_map` page reference until `libxenvchan_close()` unmaps the grant.
- **No format-string vulnerabilities:** All `fprintf`/`snprintf` calls use literal format strings (`io.c:105,118`).
- **No use-after-free or double-free:** `ctrl->xs_path` is nulled after `free()` in `libvchan_wait()` (`io.c:402-403`); `libvchan_close()` frees `ctrl` once at teardown (`io.c:435`).

## (b) Shared memory & double-fetch
- **FINDING — `LEAD Q44-G-0002-01` (`io.c:328-363`, `libvchan_wait`):** `libxenvchan_is_open(ctrl->xenvchan)` reads the peer-writable `uint8_t ring->cli_live` directly from the shared `struct vchan_interface` page (offset `0x14`, verified in `libxenvchan.so` disassembly). After initial connection arms `ctrl->death_xs` (`@releaseDomain`) into `ctrl->epoll_fd`, a compromised guest writing `ring->cli_live = 2` causes `libvchan_wait()` (when invoked on a `@releaseDomain` wakeup of `epoll_fd`) to re-enter the server pre-connect 10-second `poll(vchan_fd)` loop indefinitely, ignoring `death_xs` and `EINTR`/`SIGTERM`. This permanently wedges dom0 `qubesdb-daemon` (`db-daemon.c:508`) and freezes the single-threaded dom0 `qubesd` daemon system-wide when triggered via default-allowed `qubes.FeaturesRequest` / `qubes.NotifyTools` (`qubes/api/misc.py:56,102`, `90-default.policy:25,28`) or any routine `qubesd` QubesDB access (`qubes/ext/block.py:416`, `qubes/ext/gui.py:150`).
- **FINDING — `LEAD Q44-G-0002-02` (`io.c:155`, `libvchan__arm_death_watch`; `io.c:469-474`, `libvchan_is_open`):** Both functions trust peer-writable shared-memory `ring->srv_live == 2` / `ring->cli_live == 2` (`libxenvchan_is_open() == 2`) without checking `ctrl->xenvchan->is_server` or latching post-connect state. This lets an untrusted guest deterministically (zero race) prevent `death_xs` from ever being armed across all 5 blocking calls and skip the `EVTCHNSTAT_interdomain` disconnect check in `libvchan_is_open()`.
- **FINDING — `LEAD Q44-G-0002-04` (`io.c:240-249`, `267-273`, `284-291`, `310-317`):** All four blocking I/O wrappers (`libvchan_write`, `libvchan_send`, `libvchan_read`, `libvchan_recv`) check `libxenvchan_buffer_space()` / `libxenvchan_data_ready()` in a loop and then call blocking `libxenvchan_*()`, which re-reads the guest-writable `wr_cons` / `rd_prod` indices from shared memory. Flipping the index between the two reads sends `libxenvchan_*()` into its internal `libxenvchan_wait()` without the `@releaseDomain` death watch (known unfixed bug in `r44`, previously proven live in tracker `QubesOS__qubes-core-vchan-xen__48-blocking-toctou`).

## (c) Path, filename & filesystem safety
- No filesystem paths are opened directly by `io.c`.
- XenStore paths used in `io.c`:
  - `io.c:105`: `"@releaseDomain/%d"` formatted from integer `ctrl->remote_domain` (or constant `"@releaseDomain"`).
  - `io.c:365-404` & `io.c:414-425`: `ctrl->xs_path` is constructed solely in `init.c:53` (`"data/vchan/%d/%d"`) from integer `domain` and `port` — no guest-controlled string reaches XenStore path construction or `xs_rm()`.
  - `io.c:389-396`: parent directory `data/vchan/<dom>` is removed inside an atomic XenStore transaction only when `dir_size == 0`, retrying on `EAGAIN`.

## (d) Protocol framing & escaping
- Not applicable to `io.c` (raw byte-stream/datagram transport wrapper; no text protocol parsing, escaping, XML, or regex).

## (e) Command & option injection (Shell/C/Python)
- Not applicable to `io.c` (no process execution, shell invocation, or environment-variable reads).
- Checked FD inheritance across `fork()`/`exec()` in dom0 callers (`qrexec-daemon.c`, `xside.c`): `epoll_create1(EPOLL_CLOEXEC)` (`io.c:122`) sets `FD_CLOEXEC`, `libxenstore` `get_handle` sets `FD_CLOEXEC` on the XenStore socket (verified in `libxenstore.so` disassembly `0x3264-0x3285`), and `qrexec-daemon` invokes `close_range(3, ~0U, 0)` (`qrexec-daemon.c:1190`). Note: `libxenstore` `xs_fileno()` creates its internal watch pipe via plain `pipe()` (`0x407f`) without `O_CLOEXEC`, so `xside.c`'s `fork()`+`exec()` helpers (`zenity`/`kdialog`/`qrexec-client-vm`) inherit the watch-pipe read/write fds (same dom0 user privilege, pipe carries only 1-byte wakeups, not the XenStore socket; no cross-boundary privilege escalation).

## (f) Policy, authorization & state machine
- **FINDING — `LEAD Q44-G-0002-01` & `LEAD Q44-G-0002-02`:** vchan connection state machine relies on peer-modifiable `ring->cli_live`/`ring->srv_live == 2` rather than monotonic local state (`client_connected` / `is_server`), letting a peer regress an established server connection back into `VCHAN_WAITING` (`2`) or present a client connection as `VCHAN_WAITING` (`2`).
- **FINDING — `LEAD Q44-G-0002-03` (`io.c:110-111`):** `libvchan__watch_peer_death()` checks `libvchan__domctl_alive(...) != 1`, treating `0` (remote domain already dying/dead) identically to `-1` (unprivileged domain without domctl). Leaves `ctrl->death_xs = NULL` and `ctrl->peer_dead = false`, causing subsequent blocking `libvchan_{write,send,read,recv,wait}` calls (`io.c:184,231,264,283,308`) to bypass death detection and hang permanently.
- Checked `#else` branch of `libvchan__domctl_alive` (`io.c:50-58`): when `xc_domain_getinfo()` returns `0` (no domain >= `dom` exists), it returns `-1` instead of `0`; `libvchan__check_domain_alive()` still resolves `0` via `xc_evtchn_status` `ESRCH` fallback, and R4.4 Linux builds define `HAVE_XC_DOMAIN_GETINFO_SINGLE` (`vchan/Makefile.linux:34-35`).

## (g) Network & firewall
- Not applicable to `qubes-core-vchan-xen` (Xen shared-memory/event-channel IPC library, no networking or firewall rules).

## (h) Error paths & resource exhaustion
- **FD and thread amplification per dom0 vchan (`io.c:112-133`):** Every dom0 `libvchan_t` opens a dedicated `xs_open(0)` XenStore socket, spawns a `libxenstore` reader thread (`xs_watch()` -> `pthread_create`), creates a watch pipe (`xs_fileno()`), and allocates an `epoll_fd`. On Xen < 4.22 (Xen 4.19), every domain release broadcasts `@releaseDomain` to every open dom0 vchan. Already documented as a hardening note in `ref/tracker/docs/audits/upstream-delta-2026-12-14.md` (bounded by per-VM daemon count and `MAX_CLIENTS` qrexec cap).
- **Missing `POLLERR`/`POLLHUP`/`POLLNVAL` handling on `fds[1]` (`io.c:201-208`):** If dom0 `xenstored` dies/restarts so `ctrl->death_xs` reports `POLLHUP`/`POLLERR`, `xs_check_watch()` returns `NULL` and `libvchan__wait_event(ctrl, false)` spins at 100% CPU while the peer domain is alive. Not guest-triggerable (requires `xenstored` failure in dom0).
- **Missing `EINTR` retry in `libvchan__arm_death_watch` drain (`io.c:158-159`):** `while ((vec = xs_check_watch(ctrl->death_xs))) free(vec);` stops early on `EINTR`, leaving at most one queued watch event that triggers one benign wakeup on the next poll.
- **`libvchan_close()` resource teardown (`io.c:409-436`):** Properly closes `xenvchan`, `xs`, `epoll_fd`, `death_xs`, and `xc_handle` (aside from the minor `xs_path` leak on failed async client init noted in section (a)).

## (i) Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-010` (2014): Old pre-`libxenvchan` `vchan/io.c` negative `libvchan_data_ready()` when `rd_prod < rd_cons`. Fixed by migrating to `libxenvchan` unsigned clamping (verified in `libxenvchan.so` disassembly; no regression).
  - `QSB-023` (2015), `QSB-089` (2023): Xen race conditions / qrexec memory corruption; no remaining variant in `vchan/io.c`.
  - `QubesOS/qubes-core-vchan-xen#49` (open PR): Defers opening `libxenctrl` outside dom0 for restricted `privcmd` (unrelated to these leads; `r44` still opens `xc_handle` eagerly in `init.c`).
  - `AUDIT:upstream-delta-2026-12-14` & `ref/tracker/proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou`: Previously identified and proved `LEAD Q44-G-0002-04` (blocking `libvchan_{write,send,read,recv}` shared-memory TOCTOU on `866285a`, unfixed in `r44`, held in tracker as `bug:low`).
  - `LEAD Q44-G-0002-01` (dom0 `qubesdb-daemon` / `qubesd` system-wide freeze via `ring->cli_live = 2` + `@releaseDomain` in `libvchan_wait()`), `LEAD Q44-G-0002-02` (race-free `death_watch` bypass and `EVTCHNSTAT_interdomain` bypass via `srv_live`/`cli_live == 2`), and `LEAD Q44-G-0002-03` (`domctl_alive == 0` init-race death-watch disable) are **new** and have no matches in `history.tsv` or `ref/tracker/`.
