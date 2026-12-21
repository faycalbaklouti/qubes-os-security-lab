# Bug-Class Checklist: X44-0213 (`tools/libs/light/libxl_aoutils.c:1-667`, tree `r44`)

Checked all 667 lines and 27 functions of `tools/libs/light/libxl_aoutils.c` across bug classes a-l.

## a. Sizes, counts, and indices from a guest
- `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`): checked xenstore watch delivery and node value reads (`libxl__xs_read_checked` -> `xs_read`). No upper bound on watch callbacks processed in a single `watchfd_callback` loop (`libxl_event.c:689-756`) or on cumulative `egc->gc` allocations across those callbacks. Leads: `X44-0213-01`.
- `libxl__datacopier_prefixdata` (`libxl_aoutils.c:162-187`): checked `assert(len < dc->maxsz - dc->used)` at `:177` (signed `ssize_t` subtraction `dc->maxsz - dc->used` converts to `size_t`, allowing `maxsz == -1` to act as unlimited, while strict `<` instead of `<=` rejects `len == maxsz - used` when `maxsz >= 0`) and chunking via `min(len, sizeof(buf->buf))` at `:181`. Callers are `libxl_stream_write.c` and `libxl_stream_read.c` only.
- `datacopier_readable` (`libxl_aoutils.c:214-315`): checked `int r` for `read()` (`:232,235,251`) and `int wrote` for `fwrite()` (`:295`), `min_t(size_t, sizeof(buf->buf) - buf->used, ...)` (`:252-253`), `bytes_to_read` decrement (`:309-312`), and `while (dc->used >= dc->maxsz)` ring eviction (`:237-243`, which assumes `maxsz > 0` whenever `!dc->readbuf && readfd >= 0`; checked callers in `libxl_bootloader.c`, `libxl_stream_read.c`, `libxl_stream_write.c` and none combine `!readbuf && readfd >= 0 && maxsz <= 0`).
- `datacopier_writable` (`libxl_aoutils.c:317-360`): checked `buf->used`, `dc->used`, `write()` return, and `memmove(buf->buf, buf->buf+r, buf->used)` (`:342-357`).
- `libxl__openptys` (`libxl_aoutils.c:428-521`): checked VLA `int ptyfds[count][2]` (`:447`) and `2*count` fd passing (`:480-481,493-494`); sole caller `libxl_bootloader.c:539` passes fixed `count = 2`.
- `libxl__kill_xs_path` (`libxl_aoutils.c:630-659`): checked `pid = atoi(xs_pid)` passed directly to `kill(pid, SIGHUP)` at `:642-644` with no `pid <= 0` or parse-error check (`0` signals caller process group, `-1` signals all processes). Verified all three callers (`libxl_dm.c:2889`, `libxl_dm.c:3453`, `libxl_domain.c:1332`) read dom0-writable-only xenstore nodes (`roperm`/`noperm`) written by `libxl__spawn_record_pid` (`libxl_exec.c:147`), so no guest, stub domain, or driver domain supplies `xs_pid`.
- Leads: `X44-0213-01`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 library (`libxenlight`), not hypervisor code. Checked all array and pointer indexing in `libxl_aoutils.c`: `xswa->path[0]` (`:72`), `dc->readbuf + dc->used` (`:235`), `buf->buf + buf->used` (`:251,295`), `buf->buf + r` (`:357`), `op->results[i]` (`:405,453,497`), `ptyfds[i][0..1]` (`:452,477,498-499`), `aes->stdfds[0..2]` and `args[0]` (`:604-605`). None use a guest-controlled index.
- Leads: none.

## c. Guest memory double fetch / `copy_from_guest` / `guest_handle_okay`
- Userspace dom0 library with no hypervisor guest-memory copy handles. Checked xenstore reads in `xswait_xswatch_callback` (`:75`) and `libxl__kill_xs_path` (`:636`): both use `libxl__xs_read_checked` (`libxl_xshelp.c:213`), which copies the xenstore node into a newly `malloc`-allocated dom0 buffer via `xs_read`.
- Checked `xswait` data lifetime against `libxl_internal.h:1595` (comment says allocated from `ao gc`, while `libxl_aoutils.c:67` uses `EGC_GC`); inspected all `xswait` callbacks (`console_xswait_callback`, `device_destroy_be_watch_cb`, `stubdom_xswait_cb`, `pvcontrol_cb`, `domain_suspend_common_pvcontrol_suspending`, `devstate_callback`, `spawn_watch_event`), and none retain `data` after returning.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `CTX_LOCK` holding across `libxl_osevent_occurred_fd` (`libxl_event.c:1509,1519`) / `afterpoll_internal` -> `watchfd_callback` (`libxl_event.c:681-757`) -> `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`). Sustained guest/stubdom/driver-domain watch events hold `CTX_LOCK` inside `watchfd_callback` while `xswait_xswatch_callback` performs synchronous `xs_read` RPCs and appends allocations to `egc->gc`. Leads: `X44-0213-01`.
- Checked `libxl__async_exec_start` (`libxl_aoutils.c:586-612`): failure of `libxl__ev_child_fork` (`:596-600`) returns `ERROR_FAIL` without deregistering `&aes->time` from `CTX->etimes`, leaving a dangling timer registration that causes UAF when `aes` is disposed/freed before the timer expires (or immediate abort in `libxl__async_exec_inuse`). Leads: `X44-0213-02`.
- Checked tail-call ordering so user callbacks freeing their enclosing state structs do not cause UAF in `libxl_aoutils.c`: `xswait_xswatch_callback:79`, `xswait_report_error:96-97`, `datacopier_callback:128-129`, `datacopier_pollhup_handled:198-199`, `openpty_exited:423-425`, `async_exec_done:556-564`.
- Checked `libxl__carefd_begin` / `libxl__carefd_opened` / `libxl__carefd_unlock` lock pairing in `libxl__openptys:459-462` and `:491-503`.
- Leads: `X44-0213-01`, `X44-0213-02`.

## e. Reference counts and resource leaks on error paths
- Checked `egc->gc` heap accumulation in `xswait_xswatch_callback:67,75` (`libxl__xs_read_checked` adds every xenstore value buffer to `egc->gc` via `libxl__ptr_add`, never released until `watchfd_callback` exits). Leads: `X44-0213-01`.
- Checked timer registration leak in `libxl__async_exec_start:586-611` when `libxl__ev_child_fork` returns `-1`. Leads: `X44-0213-02`.
- Checked rollback paths in `libxl__xswait_start:59-61` (`libxl__xswait_stop`), `libxl__datacopier_kill:112-123` (`XEN_TAILQ_FOREACH_SAFE` + `XEN_TAILQ_INIT`), `libxl__datacopier_start:391-393` (`libxl__datacopier_kill`), and `libxl__openptys:509-520` (`sockets[0]` close, `for_child` carefd close, `openpty_cleanup`).
- Checked PID signaling in `async_exec_timeout:541` and `libxl__kill:624` (both signal unreaped direct child PIDs) vs `libxl__kill_xs_path:644` (bare PID from xenstore; stale PID hazard only if dom0-side process such as `qmp-proxy` exits before domain destroy).
- Leads: `X44-0213-01`, `X44-0213-02`.

## f. Error paths leaving state half-updated
- `libxl__async_exec_start` (`libxl_aoutils.c:586-611`): registers `&aes->time` (`:586`), then on `libxl__ev_child_fork` failure (`:597`) jumps to `out:` without calling `libxl__ev_time_deregister(gc, &aes->time)`, leaving `time_inuse == true` and `child_inuse == false`. Leads: `X44-0213-02`.
- Checked all other error paths in `libxl_aoutils.c`: `libxl__xswait_start:49-61`, `xswait_xswatch_callback:75-76`, `datacopier_check_state:144-149`, `datacopier_readable:222-303`, `datacopier_writable:325-351`, `libxl__datacopier_start:374-393`, `libxl__openptys:460-520`, `libxl__kill_xs_path:636-658`. (Also noted caller-side omission outside this chunk: `libxl_domain.c:853,868` calls `GCNEW(pvcontrol)` without `libxl__xswait_init`, leaving `watch_ev.slotnum == 0` if `libxl__xswait_start` ever jumps to `err:`.)
- Leads: `X44-0213-02`.

## g. Continuations, preemption, and unbounded work
- Userspace event-loop counterpart: checked loops and callback chains that run without returning to the poll/timer loop.
- `xswait_xswatch_callback` (`libxl_aoutils.c:64-80`): executes inside `watchfd_callback`'s unbounded `for (;;)` loop (`libxl_event.c:689-756`), performs a synchronous `xs_read` IPC round-trip on every watch event (including child subpaths because `event_path` is not compared to `watch_path`), and grows `egc->gc->alloc_ptrs` causing $O(k)$ linear scans per event in `libxl__ptr_add` (`libxl_internal.c:56-61`), preventing return to timer dispatch (`xswait_timeout_callback`). Leads: `X44-0213-01`.
- `datacopier_readable` (`libxl_aoutils.c:230-313`) and `datacopier_writable` (`libxl_aoutils.c:333-358`): checked unbounded `for (;;)` I/O drain loops until `EWOULDBLOCK`/EOF; both are only armed by `libxl_bootloader.c` and `libxl_stream_read/write.c`.
- Leads: `X44-0213-01`.

## h. `ASSERT()` / `assert()`, `BUG()`, `BUG_ON()`, crash, or abort paths
- In userspace `libxl`, C `assert()` aborts `libvirtd`/`xl` on failure in default builds. Checked every `assert()` and `LIBXL__EVENT_DISASTER` in `libxl_aoutils.c`:
  - `libxl__xswait_inuse:41` (`assert(time_inuse == watch_inuse)`): both started and stopped together across all paths.
  - `libxl__datacopier_init:105`, `libxl__datacopier_prefixdata:177`, `datacopier_readable:229,240,257,285,297,298,306`, `datacopier_writable:332,346,352,353,356`, `libxl__datacopier_start:369,370`, `libxl__openptys:454,455,518`: checked invariants; callers outside Qubes defaults (`libxl_bootloader.c`, `libxl_stream_read/write.c`).
  - `async_exec_timeout:538` (`assert(libxl__ev_child_inuse(&aes->child))`) and `libxl__async_exec_inuse:618` (`assert(time_inuse == child_inuse)`): triggered by `libxl__async_exec_start:597-611` failing to deregister `&aes->time` on `fork() == -1` (`libxl_device.c:1350 -> 1362 -> 1441 -> 1460`). Leads: `X44-0213-02`.
  - Indirectly via `xswait_xswatch_callback:75`: `libxl__ptr_add` (`libxl_internal.c:63,66`) hits `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` or `libxl__alloc_failed` (`exit(-1)`). Leads: `X44-0213-01`.
- Leads: `X44-0213-01`, `X44-0213-02`.

## i. Uninitialized data copied to a guest
- Checked all outputs from `libxl_aoutils.c`: no structures or buffers are copied to a guest. `libxl__openptys:480` transmits a literal `'\0'` byte and dom0 PTY file descriptors across a dom0-internal Unix `socketpair`.
- Leads: none.

## j. 32-bit compat, PV/HVM/PVH differences, and other vCPUs
- 64-bit dom0 userspace library; no 32-bit compat layer or vCPU state handling.
- Checked Qubes domain-type differences for reachability:
  - PVH AppVMs reach `xswait` via `xl shutdown -F` (`libxl_domain_shutdown` -> `control/shutdown`) and via their driver domain (`sys-net`/`sys-usb` backend `state`/`be_path`).
  - HVM qubes (including `sys-net`/`sys-usb` and HVM AppVMs) additionally reach `xswait` via PV64 Linux stubdom startup (`device-model/<id>/state`) and `libxl__kill_xs_path` via `dm_destroy_cb` (`image/qmp-proxy-pid`, dom0-owned `roperm`).
  - Neither PVH nor HVM qubes under Qubes defaults run dom0 PV bootloaders (`libxl_bootloader.c`) or Xen save/restore/migration/COLO streams (`libxl_stream_read/write.c`).
- Leads: none new beyond `X44-0213-01` and `X44-0213-02`.

## k. XSM / privilege and xenstore permission checks
- Userspace dom0 toolstack (no hypervisor `xsm_*` calls); checked xenstore ACL boundaries for every path read or watched by `libxl_aoutils.c`:
  - `xswait` watches guest-writable `/local/domain/<id>/control/shutdown` (`rwperm`, `libxl_create.c:916-917`, `libxl_domain.c:775-777,812`), stubdom-writable `/local/domain/<dm>/device-model/<id>/state` (`libxl_dm.c:2207-2216`), and driver-domain-writable `/local/domain/<be>/backend/...` (`libxl_device.c:1277`, `libxl_event.c:1078`). Leads: `X44-0213-01`.
  - `libxl__kill_xs_path` reads `/local/domain/<id>/image/{device-model-pid,qmp-proxy-pid}` (inherits `roperm` from `libxl_create.c:859-871`: owned by dom0, read-only to guest/stubdom) and `libxl/<id>/qdisk-backend-pid` (dom0-only). Checked all `/image` and `xs_set_permissions` sites in `libxl_create.c`, `libxl_dom.c`, `libxl_dm.c`; no untrusted domain can write to any of these PID nodes.
- Leads: `X44-0213-01`.

## l. Chunk XSA history and regression/completeness review
- Checked `/srv/lanes/xenwave/xsa-history.tsv` and `/srv/lanes/xenwave/meta/r44/patches.tsv`: `tools/libs/light/libxl_aoutils.c` has no recorded XSAs (`-`) and no Qubes patches (`-`).
- Checked sibling libxl hardening patterns: `libxl__spawn_spawn` (`libxl_exec.c:202-269`) and `libxl__xswait_start` (`libxl_aoutils.c:45-62`) both roll back timer registrations on failure, highlighting the missing rollback in `libxl__async_exec_start` (`X44-0213-02`); `backend_watch_callback` (`libxl_device.c:1762-1848`) filters `event_path` and uses a nested AO per event, highlighting the `EGC_GC` accumulation and missing `event_path` filter in `xswait_xswatch_callback` (`X44-0213-01`).
- Leads: `X44-0213-01`, `X44-0213-02`.
