# Findings — X44-0246 (`tools/libs/vchan/init.c`, `tools/libs/vchan/io.c`)

## LEAD X44-0246-01 | tools/libs/vchan/init.c:338 | Uninitialized ctrl->xs_path and ring buffer pointers freed/unshared on server init failure

- **Path from attacker to line:**
  - Dom0 server setup via `qubes-core-vchan-xen`: `libvchan_server_init()` (`qubes-core-vchan-xen/vchan/init.c:56`, called by `qubesdb-daemon` at `daemon/db-daemon.c:729` with `read_min=4096, write_min=4096` and `qrexec-client` at `daemon/qrexec-client.c:398`) -> `libxenvchan_server_init()` (`tools/libs/vchan/init.c:329-379`) -> failure in `init_evt_srv()` (`init.c:369`) or `init_gnt_srv()` (`init.c:371`, specifically `init.c:84-85`) -> `out: libxenvchan_close(ctrl)` (`init.c:378`) -> `libxenvchan_close()` (`tools/libs/vchan/io.c:364-369,391-392`) -> `xengntshr_unshare()` / `close_xs_srv()` (`init.c:305-319`).
  - Also reachable via `vchan-socket-proxy -m server` (`tools/vchan/vchan-socket-proxy.c:477`).
- **Attacker control and defect:**
  - `libxenvchan_server_init()` allocates `ctrl` with `malloc()` without zeroing `ctrl->xs_path`, `ctrl->read.buffer`, or `ctrl->write.buffer`, and computes `ctrl->read.order` / `ctrl->write.order` before calling `init_evt_srv()` and `init_gnt_srv()`. Additionally, `init_gnt_srv()` jumps straight to `out:` on `xengntshr_share_page_notify()` failure without resetting `ctrl->write.order = ctrl->read.order = 0`.
  ```c
  // tools/libs/vchan/init.c:338-348,369-379
  ctrl = malloc(sizeof(*ctrl));
  ...
  ctrl->ring = NULL;
  ctrl->event = NULL;
  ctrl->is_server = 1;
  ctrl->server_persist = 0;
  ctrl->read.order = min_order(left_min);
  ctrl->write.order = min_order(right_min);
  ...
  if (init_evt_srv(ctrl, domain, logger))
      goto out;
  ring_ref = init_gnt_srv(ctrl, domain);
  if (ring_ref < 0)
      goto out;
  ...
  out:
  libxenvchan_close(ctrl);
  return 0;
  ```
  ```c
  // tools/libs/vchan/init.c:84-85
  if (!ring)
      goto out;
  ```
  ```c
  // tools/libs/vchan/io.c:364-369,391-392
  if (ctrl->read.order >= PAGE_SHIFT)
      xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer,
              1 << (ctrl->read.order - PAGE_SHIFT));
  if (ctrl->write.order >= PAGE_SHIFT)
      xengntshr_unshare(ctrl->gntshr, ctrl->write.buffer,
              1 << (ctrl->write.order - PAGE_SHIFT));
  ...
  if (ctrl->is_server)
      close_xs_srv(ctrl);
  ```
  - Consequences:
    - `shown`: When `init_evt_srv()` or `init_gnt_srv()` fails, `close_xs_srv()` checks `if (!ctrl->xs_path)` on uninitialized heap memory, then passes that pointer to `xs_rm()` and `free()`.
    - `shown`: When `left_min > 2048` or `right_min > 2048` (e.g., `qubesdb-daemon` passes `4096, 4096`) and `init_evt_srv()` or `xengntshr_share_page_notify()` (`init.c:84`) fails, `libxenvchan_close()` calls `xengntshr_unshare()` (`munmap()`) on uninitialized `ctrl->read.buffer` / `ctrl->write.buffer`.
    - `inferred`: In a dom0 daemon, freeing or unmapping stale heap pointers crashes the process (`SIGSEGV`/`SIGABRT`) or corrupts heap/VMA state; an untrusted qube cannot directly supply `ctrl` bytes, but can race domain shutdown or trigger grant/event-channel exhaustion in scenarios where dom0 creates servers on demand.
- **Preconditions under Qubes defaults:** Dom0 server daemon (`qubesdb-daemon`, `qrexec-client`) invokes `libxenvchan_server_init()` for a target domain whose event-channel bind or gntalloc page share fails (e.g., dying domain or gntalloc limit hit), and `malloc()` returns dirty heap memory. Whether an unprivileged qube can reliably force `init_evt_srv()` / `init_gnt_srv()` failure in a long-lived dom0 daemon without dom0 action was not established in source review alone.
- **Decisive observation for lab test:** Run a dom0 caller of `libxenvchan_server_init(..., 4096, 4096)` under `MALLOC_PERTURB_=165` (or ASan/MSan) while forcing `init_evt_srv()` or `xengntshr_share_page_notify()` to fail; observe `SIGSEGV`/invalid-free in `close_xs_srv()` (`xs_rm`/`free`) and uninitialized address passed to `munmap()` in `libxenvchan_close()`, versus clean `NULL` return after zero-initializing `ctrl`.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged since `1a16a3351f` (not fixed in upstream tree).
  - `xsa-history.tsv`: no XSA on `init.c`.
  - Tracker and `docs/submissions.md`: **already tracked and submitted** as `QubesOS/qubes-vmm-xen#224` (`Fix libxenvchan crash when server init fails`), proof at `/srv/qubes-lab/tracker/work/L3-e2e-ipc/proof/QubesOS__qubes-vmm-xen__224/`.
- **r43 comparison:** Byte-identical in `r43` (`diff -u` empty).
- **Variants:**
  - `xenidx.py similar r44:tools/libs/vchan/init.c:libxenvchan_server_init`: checked `libxenvchan_client_init` (`init.c:413`, initializes `ring`/`event`/`gnttab`/`orders`/`is_server=0` so `close_xs_srv` and multi-page unshare are skipped on failure, but leaves `blocking` unset -> `X44-0246-02`), `init_xs_srv` (`init.c:243`, clean), `init_gnt_srv` (`init.c:73`, line 84 skips order reset as noted above), `init_evt_srv`/`init_evt_cli` (clean), `connect_vchan` (`vchan-socket-proxy.c:226`, initializes all locals to NULL, clean).
  - `xenidx.py query --tree r44 "malloc struct uninitialized fields passed to close or free on error path"`: returned allocator helpers (`libxl__malloc`, `libxl__zalloc`, `_xmalloc`, `xfree`); no other vchan-style `malloc`-into-`close` variant in this chunk.
- **Optional features/parameters:** Multi-page ring size (`left_min`/`right_min > 2048`) is default in Qubes `qubesdb-daemon` (`4096, 4096` at `qubes-core-qubesdb/daemon/db-daemon.c:729`) and `qrexec-client`; guest cannot change server ring sizes, and `ctrl->xs_path` is affected at any ring size.
- **Ratings:**
  - `defect: high` — guaranteed uninitialized pointer dereference/`free()` (and `munmap()` for multi-page rings) on error cleanup.
  - `trigger under Qubes defaults: low` — requires `init_evt_srv()` or `init_gnt_srv()` to fail during dom0 server setup plus non-zero heap bytes.

---

## LEAD X44-0246-02 | tools/libs/vchan/init.c:416 | Uninitialized ctrl->blocking bitfield in libxenvchan_client_init and libxenvchan_server_init

- **Path from attacker to line:**
  - `libxl` spawns dom0 QMP proxy `vchan-socket-proxy` in default client mode (`tools/libs/light/libxl_dm.c:2423-2429`) -> `connect_vchan()` (`tools/vchan/vchan-socket-proxy.c:258`) -> `libxenvchan_client_init()` (`tools/libs/vchan/init.c:413-479`).
  - Also `vchan-socket-proxy -m server` (`vchan-socket-proxy.c:477`) -> `libxenvchan_server_init()` (`init.c:329-380`).
  - Subsequent `libxenvchan_write()` / `libxenvchan_read()` (`vchan-socket-proxy.c:108,371,555`) inspect `ctrl->blocking` (`tools/libs/vchan/io.c:259,340`).
  - Note: `qubes-core-vchan-xen` explicitly overwrites `ctrl->xenvchan->blocking` immediately after init (`qubes-core-vchan-xen/vchan/init.c:59,240`), so Qubes `libvchan-xen` callers are unaffected.
- **Attacker control and defect:**
  - Both `libxenvchan_client_init()` (`init.c:416-430`) and `libxenvchan_server_init()` (`init.c:338-346`) allocate `ctrl` with `malloc()` and never assign `ctrl->blocking`.
  ```c
  // tools/libs/vchan/init.c:416,423-429
  struct libxenvchan *ctrl = malloc(sizeof(struct libxenvchan));
  ...
  if (!ctrl)
      return 0;
  ctrl->ring = NULL;
  ctrl->event = NULL;
  ctrl->gnttab = NULL;
  ctrl->write.order = ctrl->read.order = 0;
  ctrl->is_server = 0;
  ```
  - Consequences:
    - `shown`: `ctrl->blocking` takes an indeterminate `0` or `1` value from stale heap memory (UB on read in `io.c:245,259,321,340`).
    - `shown`: When `ctrl->blocking == 1`, `vchan-socket-proxy` (which expects nonblocking I/O inside its `select()` loop and never sets `ctrl->blocking`) enters `libxenvchan_wait()` inside `libxenvchan_write()` (`io.c:269`) or `libxenvchan_read()` (`io.c:342`).
    - `inferred`: A compromised stub domain running the QMP vchan server can withhold ring consumption or notifications while keeping `srv_live == 1`, stalling dom0's `vchan-socket-proxy` inside `libxenvchan_write()` (e.g., on the reconnect marker write at `vchan-socket-proxy.c:555` or QMP traffic), blocking libxl QMP management for that domain (and exposing `io.c:266` if `do_send()` ever fails).
- **Preconditions under Qubes defaults:** HVM qube with default Linux stub domain (uses `vchan-socket-proxy` in dom0 to relay QMP over vchan), compromised stub domain, and `malloc()` returning a block whose `blocking` bit is `1`.
- **Decisive observation for lab test:** Start `vchan-socket-proxy` (client mode) with `MALLOC_PERTURB_=255` against a stub-domain/test vchan server that advertises a full left ring (`wr_prod - wr_cons == wr_ring_size`, `srv_live == 1`); observe `vchan-socket-proxy` blocking inside `libxenvchan_write()` -> `libxenvchan_wait()` instead of returning `0` to its `select()` loop.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged (`90c9f9f4dd` / `1a16a3351f`).
  - `xsa-history.tsv`: no XSA on `init.c`.
  - Tracker: **already tracked** in `QubesOS/qubes-vmm-xen#224` patch (`0640-tools-libs-vchan-initialize-the-structure-before-err.patch`, switches both init functions to `calloc()`) and earlier notes (`RESUBMIT-CODE-vmm-xen-w2/tracker-notes/libxenvchan-blocking-unset.md`, `DOCS-PATCHES-1-A2`).
- **r43 comparison:** Byte-identical in `r43`.
- **Variants:**
  - `xenidx.py similar r44:tools/libs/vchan/init.c:libxenvchan_client_init`: checked `libxenvchan_server_init` (`init.c:338`, same missing `ctrl->blocking` initialization; also `server_persist` is unset in `client_init` though guarded by `if (ctrl->is_server)` in `io.c:349`).
  - `xenidx.py query --tree r44 "malloc struct uninitialized fields passed to close or free on error path"`: no other vchan variants found.
- **Optional features/parameters:** Stubdom QMP proxy is enabled by default for HVM qubes in Qubes OS (`libxl_dm.c:2381`, `STUBDOM_QMP_PROXY_PATH` -> `vchan-socket-proxy`); guest/stubdom cannot toggle `ctrl->blocking` directly (depends on allocator state), but controls whether the ring blocks once `blocking == 1`.
- **Ratings:**
  - `defect: medium` — deterministic uninitialized read of a control bitfield affecting every caller that does not overwrite `ctrl->blocking`.
  - `trigger under Qubes defaults: medium` — `vchan-socket-proxy` runs in dom0 for every HVM stubdom without setting `ctrl->blocking`, though impact is a per-domain QMP proxy hang rather than dom0 memory corruption.

---

## LEAD X44-0246-03 | tools/libs/vchan/io.c:266 | Unchecked do_send() -1 error return wraps unsigned size_t pos in libxenvchan_write()

- **Path from attacker to line:**
  - Blocking caller of `libxenvchan_write()`: `qubes-core-vchan-xen` (`vchan/io.c:231-232`, when `ctrl->death_xs` is NULL and `blocking == 1`, or `vchan/io.c:249` in blocking mode when `libxenvchan_write` receives `space` bytes — note `vchan/io.c:249` calls with `size = space`, where the first `do_send` writes all `space` bytes unless `do_send` fails), OR `vchan-socket-proxy` (`tools/vchan/vchan-socket-proxy.c:108,555`) when `ctrl->blocking == 1` (via `X44-0246-02`).
  - Reaches `libxenvchan_write()` (`tools/libs/vchan/io.c:254-273`) -> `do_send()` (`io.c:213-231`) -> `send_notify()` (`io.c:103-113`) -> `xenevtchn_notify()` (`tools/libs/evtchn/linux.c:69-77`).
- **Attacker control and defect:**
  - In the blocking branch of `libxenvchan_write()`, `do_send()` returns `int` (`-1` on `send_notify()` failure), which is added directly to `size_t pos` without checking for `< 0`.
  ```c
  // tools/libs/vchan/io.c:259-273
  if (ctrl->blocking) {
      size_t pos = 0;
      while (1) {
          avail = fast_get_buffer_space(ctrl, size - pos);
          if (pos + avail > size)
              avail = size - pos;
          if (avail)
              pos += do_send(ctrl, data + pos, avail);
          if (pos == size)
              return pos;
          if (libxenvchan_wait(ctrl))
              return -1;
          if (!libxenvchan_is_open(ctrl))
              return -1;
      }
  }
  ```
  - Consequences:
    - `shown`: If `do_send()` returns `-1` when `pos == 0`, `pos` wraps to `SIZE_MAX` (`(size_t)-1`); on the next iteration, `pos + avail` wraps to `avail - 1`, bypassing `if (pos + avail > size)` whenever `avail - 1 <= size`, and `do_send(ctrl, data + pos, avail)` reads before `data` (`data - 1`, out-of-bounds read copied into the peer-readable write ring). If `pos > 0`, `pos` decrements by 1 and re-sends prior bytes.
    - `inferred`: Requires `xenevtchn_notify()` to fail while `libxenvchan_wait()` subsequently succeeds and `libxenvchan_is_open()` stays non-zero. Checking Xen's `evtchn_send()` (`xen/common/event_channel.c:892-894`) shows that when a remote peer closes its interdomain channel, the local port enters `ECS_UNBOUND` and `evtchn_send()` silently drops the notification and returns `0`, NOT `-EINVAL`. Thus an untrusted peer cannot make `xenevtchn_notify()` return `-1` on Linux/Xen under normal operation.
- **Preconditions under Qubes defaults:** `ctrl->blocking == 1` plus a local `xenevtchn_notify()` ioctl failure while `libxenvchan_wait()` still returns `0` and the peer keeps `cli_live`/`srv_live != 0`. Not triggerable solely by a peer closing its event channel under Xen (`ECS_UNBOUND` returns `0`).
- **Decisive observation for lab test:** Inject a `-1` return from `xenevtchn_notify()` on the first `do_send()` call in blocking `libxenvchan_write()` with `pos == 0` and a pending event for `libxenvchan_wait()`; observe `pos == SIZE_MAX` and ASan heap/stack-buffer-underflow on `memcpy` at `data - 1` (`do_send`, `io.c:220`).
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): unchanged since `1a16a3351f`.
  - `xsa-history.tsv`: no XSA covering `io.c:266`.
  - Tracker: **already tracked** in `/srv/qubes-lab/tracker/audit/tcb/linux-xen-vchan-qemu-tcb.md` (`LXV-09`, item 3) and `audit/tcb/README.md:87` (and Windows driver port in `work/EXP-U33`).
- **r43 comparison:** Byte-identical in `r43`.
- **Variants:**
  - `xenidx.py similar r44:tools/libs/vchan/io.c:libxenvchan_write`: checked `libxenvchan_send` (`io.c:244`, returns `do_send()` directly, clean), `libxenvchan_read` (`io.c:337`, returns `do_recv()` directly, clean), `libxenvchan_recv` (`io.c:318`, returns `do_recv()` directly, clean), `vchan_wr` (`vchan-socket-proxy.c:108-115`, checks `if (ret < 0) exit(1)`, clean).
  - `xenidx.py query --tree r44 "unchecked negative error return value added to unsigned offset or length"`: returned unrelated hypervisor helpers (`hpet_check_access_length`, `elf_xen_addr_calc_check`, `mtrr_validate_add_page`); no other unchecked-add variant in chunk.
- **Optional features/parameters:** Blocking mode (`ctrl->blocking == 1`, set by `qubes-core-vchan-xen` or uninitialized via `X44-0246-02`); guest cannot trigger `xenevtchn_notify` failure on Linux/Xen.
- **Ratings:**
  - `defect: high` — unchecked `-1` added to unsigned `size_t` causes underflow and OOB read into shared memory.
  - `trigger under Qubes defaults: low` — Xen `evtchn_send()` returns `0` for `ECS_UNBOUND`, so a remote peer cannot force `xenevtchn_notify()` to fail on Linux dom0.

---

## LEAD X44-0246-04 | tools/libs/vchan/io.c:365 | Patch 0602 calls xengntshr_unshare() on client gnttab union handle in libxenvchan_close()

- **Path from attacker to line:**
  - Any dom0 vchan client (`vchan-socket-proxy` client mode at `tools/vchan/vchan-socket-proxy.c:567,577`, or `qubes-core-vchan-xen` clients such as `qrexec-daemon` / `qubes-guid` at `qubes-core-vchan-xen/vchan/io.c:413`) connecting to an untrusted server whose shared ring specifies `left_order >= 12` or `right_order >= 12` (the default for `qrexec-agent` and `qubesdb`, or chosen freely in `[12, 20]` by any untrusted peer in `init_gnt_cli` at `init.c:151-197`) -> `libxenvchan_close()` (`tools/libs/vchan/io.c:360-378`).
- **Attacker control and defect:**
  - In `struct libxenvchan` (`tools/include/libxenvchan.h:72-75`), `gntshr` and `gnttab` share a `union`. Qubes patch `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch` replaced `munmap()` at `io.c:364-369` with `xengntshr_unshare(ctrl->gntshr, ...)` without checking `ctrl->is_server`, unlike lines `371-377` immediately below.
  ```c
  // tools/libs/vchan/io.c:364-378
  if (ctrl->read.order >= PAGE_SHIFT)
      xengntshr_unshare(ctrl->gntshr, ctrl->read.buffer,
              1 << (ctrl->read.order - PAGE_SHIFT));
  if (ctrl->write.order >= PAGE_SHIFT)
      xengntshr_unshare(ctrl->gntshr, ctrl->write.buffer,
              1 << (ctrl->write.order - PAGE_SHIFT));
  if (ctrl->ring) {
      if (ctrl->is_server) {
          ctrl->ring->srv_live = 0;
          xengntshr_unshare(ctrl->gntshr, ctrl->ring, 1);
      } else {
          ctrl->ring->cli_live = 0;
          xengnttab_unmap(ctrl->gnttab, ctrl->ring, 1);
      }
  }
  ```
  - Consequences:
    - `shown`: For every client (`ctrl->is_server == 0`) with a multi-page read or write ring (`order >= 12`), `libxenvchan_close()` passes `xengnttab_handle *` as `xengntshr_handle *` to `xengntshr_unshare()` instead of calling `xengnttab_unmap(ctrl->gnttab, ...)`.
    - `shown`: On Linux (`tools/libs/gnttab/linux.c:508-512`), `osdep_gntshr_unshare()` ignores the handle and calls `munmap(start_address, count * XC_PAGE_SIZE)`, skipping `IOCTL_GNTDEV_UNMAP_GRANT_REF` (unlike `osdep_gnttab_unmap()` at `linux.c:199-236`); however, `xengnttab_close(ctrl->gnttab)` on line `389` closes `/dev/xen/gntdev` immediately afterwards, releasing the kernel driver slots.
    - `shown`: On Mini-OS (`tools/libs/gnttab/gntshr_unimp.c:49-52`), `xengntshr_unshare()` calls `abort()`, crashing any Mini-OS client closing a multi-page vchan.
- **Preconditions under Qubes defaults:** Dom0 runs Linux (`osdep_gntshr_unshare` is a pure `munmap` wrapper and `xengnttab_close` closes the fd right after), so the union type confusion causes no crash or grant leak in Linux dom0. It only crashes if compiled against Mini-OS (`gntshr_unimp.c`), which is not used for default Qubes 4.3/4.4 Linux stub domains (legacy Mini-OS stubdoms only).
- **Decisive observation for lab test:** On Linux dom0, trace ioctls during `libxenvchan_close()` of a client with `order >= 12` to observe `munmap()` without `IOCTL_GNTDEV_UNMAP_GRANT_REF` on the data ring (followed by `close()` of `/dev/xen/gntdev`); on a Mini-OS client build, closing a multi-page vchan hits `abort()` in `xengntshr_unshare()`.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): introduced by Qubes commit `7467ea439d` (`0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch`), still present.
  - `xsa-history.tsv`: no XSA on `io.c:364-369`.
  - Tracker: **already tracked** in `/srv/qubes-lab/tracker/audit/tcb/linux-xen-vchan-qemu-tcb.md` (`LXV-09`, item 2) and `audit/tcb/README.md:87`.
- **r43 comparison:** Byte-identical in `r43` (same Qubes patch `0602`).
- **Variants:**
  - `xenidx.py similar r44:tools/libs/vchan/io.c:libxenvchan_close` and `grep -rn xengntshr_unshare tools/`: checked every call site in `r44/tools/` (`init.c:130,132` server-only, `io.c:373` guarded by `if (ctrl->is_server)`, `console/daemon/io.c:942` clean); no other union-confused `xengntshr_unshare()` calls exist.
  - `xenidx.py query --tree r44 "xengntshr_unshare or xengnttab_unmap grant ring buffer teardown"`: returned hypervisor grant/IOMMU/mem_sharing teardown functions, none sharing this userspace union pattern.
- **Optional features/parameters:** Multi-page ring (`order >= 12`) is controlled by the untrusted server in `ctrl->ring->{left,right}_order` and is also the default for `qrexec-agent` (`4096, 4096`); Mini-OS stubdom is non-default in Qubes 4.3/4.4 (default is Linux stubdom).
- **Ratings:**
  - `defect: medium` — clear union type confusion and wrong unmap API introduced by Qubes patch `0602`.
  - `trigger under Qubes defaults: low` — executes on every multi-page client close in Linux dom0, but Linux `osdep_gntshr_unshare()` + immediate `xengnttab_close()` neutralizes runtime impact under default Linux dom0/stubdoms.
