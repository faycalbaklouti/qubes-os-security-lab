# Findings — Chunk Q44-G-0021

## LEAD Q44-G-0021-01 | qubes-gui-daemon/shmoverride/shmoverride.c:91 | Unbounded per-domain foreign-page and grant-ref mappings in Xorg allow a guest to exhaust dom0/GuiVM kernel memory and OOM-kill Xorg

- **Trust boundary & call chain:** `guest (AppVM / DispVM / TemplateVM / HVM stubdom) -> dom0/GuiVM Xorg + kernel`
  1. Guest sends `MSG_CREATE` -> `qubes-gui-daemon/gui-daemon/xside.c:4320` -> `handle_create()` (`xside.c:3249-3307`), creating an unmapped X11 window with no cap on window count (`list_insert(g->remote2local, ...)` at `xside.c:3283`).
  2. **Path A (dom0 default, `/dev/xen/privcmd`):** Guest sends legacy `MSG_MFNDUMP` -> `xside.c:4342` -> `handle_mfndump()` (`xside.c:4092-4161`, enabled whenever `g->in_dom0` is true) -> `qubes_xcb_send_xen_fd()` (`xside.c:3974-4037`) -> `xcb_shm_attach_fd_checked()` (`xside.c:4034`) -> dom0 Xorg `ProcShmAttachFd` -> `shmoverride.c:mmap()` (`142-214`) -> `mmap_mfns()` (`shmoverride.c:91-113`) -> `xc_map_foreign_pages()` (`104`).
  3. **Path B (dom0 and non-dom0 GuiVM `sys-gui`, `/dev/xen/gntdev`):** Guest sends `MSG_WINDOW_DUMP` (`WINDOW_DUMP_TYPE_GRANT_REFS`) -> `xside.c:4371` -> `handle_window_dump()` (`xside.c:4218-4267`) -> `qubes_xcb_send_xen_fd()` (`xside.c:4003-4037`, opening a fresh `/dev/xen/gntdev` fd per window at `xside.c:4004` and invoking `IOCTL_GNTDEV_MAP_GRANT_REF` at `xside.c:4021`) -> `xcb_shm_attach_fd_checked()` (`xside.c:4034`) -> Xorg `ProcShmAttachFd` -> `shmoverride.c:mmap()` (`201-206`) -> `mmap_grant_refs()` (`shmoverride.c:115-123`) -> `real_mmap()` (`122`).

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted guest controls the number of windows created (`MSG_CREATE`, up to the ~2M per-client X11 XID space), the per-window page count (`num_mfn` up to `MAX_MFN_COUNT = 98,304` = 384 MiB in `MSG_MFNDUMP`, or `refs` up to `MAX_GRANT_REFS_COUNT = 98,304` in `MSG_WINDOW_DUMP`), and the frame/grant list contents (including repeating a single 4 KiB guest-owned GFN across all 98,304 entries in `MSG_MFNDUMP`, or repeating a small set of grant refs up to Xen's per-grant host-read pin limit of 65,535 in `MSG_WINDOW_DUMP`). Neither `xside.c` nor `shmoverride.c` enforces any cumulative per-domain mapped-page or window quota.

  Verbatim vulnerable code in `qubes-gui-daemon/shmoverride/shmoverride.c:91-123`:
  ```c
  static uint8_t *mmap_mfns(struct shm_args_hdr *shm_args) {
      uint8_t *map;
      xen_pfn_t *pfntable;
      uint32_t i;
      struct shm_args_mfns *shm_args_mfns = (struct shm_args_mfns *) (
              ((uint8_t *) shm_args) + sizeof(struct shm_args_hdr));

      pfntable = calloc(shm_args_mfns->count, sizeof(xen_pfn_t));
      if (!pfntable)
          return NULL;
      for (i = 0; i < shm_args_mfns->count; i++)
          pfntable[i] = shm_args_mfns->mfns[i];

      map = xc_map_foreign_pages(xc_hnd, shm_args->domid, PROT_READ,
                                  pfntable, shm_args_mfns->count);
      free(pfntable);
      if (map == NULL)
          return NULL;

      map += shm_args_mfns->off;

      return map;
  }

  static uint8_t *mmap_grant_refs(void *shmaddr,
                                  int fd,
                                  size_t len,
                                  struct shm_args_hdr *shm_args) {
      struct shm_args_grant_refs *shm_args_grant = (struct shm_args_grant_refs *) (
              ((uint8_t *) shm_args) + sizeof(struct shm_args_hdr));

      return real_mmap(shmaddr, len, PROT_READ, MAP_SHARED, fd, shm_args_grant->off);
  }
  ```

  On **Path A (`mmap_mfns`)**, `/dev/xen/privcmd` (`IOCTL_PRIVCMD_MMAPBATCH_V2`) has no `gntdev.limit`. Each 98,304-page window creates a single 384 MiB VMA in dom0 `Xorg` and forces the dom0 kernel to allocate 192 L1 page-table pages (`768 KiB` of non-swappable kernel `VmPTE` RAM per window, plus ballooned page frames on PVH dom0) while costing the guest only a single 4 KiB page. Across ~4,000 unmapped windows (well below Linux `vm.max_map_count`), `Xorg`'s unswappable page tables grow to ~3 GiB in a default 4 GiB `dom0`, triggering the dom0 OOM killer to kill `Xorg` and crash the entire graphical session for dom0 and all running qubes. On **Path B (`mmap_grant_refs`)**, because `xside.c:4004` opens a brand-new `/dev/xen/gntdev` fd for each `MSG_WINDOW_DUMP`, each window bypasses `gntdev`'s per-fd grant limit while Xorg holds every VMA's `gntdev_grant_map` (kernel slab arrays, ballooned pages, and PTEs) pinned until detach, causing the same cross-boundary dom0/GuiVM memory exhaustion and `Xorg` OOM crash.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any GUI-enabled guest qube in a default Qubes OS installation (dom0 `qubes-guid` runs with `g->in_dom0 = true`, so both `MSG_MFNDUMP` and `MSG_WINDOW_DUMP` are accepted without user interaction; tracker Trace 59 already verified live on bare-metal Qubes 4.3.2 that a PVH AppVM can map its own GFN via `MSG_MFNDUMP`).
  - Unverified assumptions: exact `vm.max_map_count`, `xen_gntdev.limit`, and whether Xen hypervisor imposes any hidden per-domain foreign-mapping reference limit before dom0 OOM is reached on PV dom0 vs PVH dom0 (both PV `VmPTE` growth of 768 KiB/window and `gntdev` kernel slab/balloon allocations should be measured on a live lab host). Also note that under Qubes' QSB policy, availability-only DoS is typically classified outside QSB scope (`bug:mid` / `sec` DoS depending on maintainer policy), though crashing dom0 `Xorg` terminates all qubes' GUI sessions simultaneously.

- **Decisive verification observation (description only):**
  On a live Qubes OS test host, measure dom0 `Xorg`'s `VmPTE`, `VmSize`, and `/proc/meminfo` `PageTables` + `MemAvailable` before and after a test guest creates a bounded batch of unmapped windows (e.g. 50-100 windows, keeping well below OOM for safety) each attaching `MAX_MFN_COUNT` repeated entries of one guest-owned GFN via `MSG_MFNDUMP`, and separately attaching repeated `MSG_WINDOW_DUMP` grant mappings. Confirm linear growth of ~768 KiB `VmPTE` per `MSG_MFNDUMP` window (and linear slab/PTE growth per `MSG_WINDOW_DUMP` window) with zero rejection from `xside.c` or `shmoverride.c`, and confirm `VmPTE` drops back to baseline only when the guest disconnects or detaches the windows.

- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`: **NEW**. Prior DoS advisory `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covers `qmemman` and `qubesdb-daemon`, not `qubes-gui-daemon` / `shmoverride.c` / `Xorg`. Tracker Trace 59 tested single-page `MSG_MFNDUMP` domain ownership checks only. No open or closed PR/issue covers per-domain cumulative SHM mapping quotas in `shmoverride.c` or `xside.c`.

- **Comparison with `r43`:**
  `r43` has the **exact same vulnerable code** (`qubes-gui-daemon/shmoverride/shmoverride.c` and `qubes-gui-daemon/include/shm-args.h` are byte-for-byte identical between `r43` and `r44`, and `r43` `xside.c` likewise has no window or cumulative SHM page limit).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-gui-daemon/shmoverride/shmoverride.c:mmap_mfns` and `mmap_grant_refs` returned `shmoverride.c` siblings (`shm_segsz_mfns`, `shm_segsz_grant_refs`, `assign_off`, `try_init`) and `xside.c` producers (`handle_mfndump`, `handle_window_dump_body_grant_refs`, `release_mapped_mfns`).
  - `qubesidx.py query --tree r44 "xc_map_foreign_pages gntdev map grant ref unbounded domain pages"` returned `shmoverride.c:mmap_mfns`, `shmoverride.c:mmap_grant_refs`, `xside.c:qubes_xcb_send_xen_fd`, `xside.c:release_mapped_mfns`, `xside.c:handle_map`, and stubdom QEMU patches (`0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch`, `0008-xen-round-pci-region-sizes.patch`, `0018-IGD-move-enabling-opregion-access-to-libxl.patch` — stubdom QEMU handles guest DMA inside the guest's own stubdomain rather than dom0 Xorg).
  - Checked hit: `xside.c:handle_mfndump` (`4092-4161`), `xside.c:handle_window_dump` (`4218-4267`), and `xside.c:qubes_xcb_send_xen_fd` (`3974-4053`) are the exact producer side of this same missing quota; fixing requires enforcing a per-domain cumulative page/window cap in `xside.c` (and/or tracking per-domain active mapped pages in `shmoverride.c` and disabling legacy `MSG_MFNDUMP` for PVH/HVM guests).

- **Confidence:** `medium` — the missing cumulative quota in both `xside.c` and `shmoverride.c`, the acceptance of `MSG_MFNDUMP` for PVH guests in default dom0 (proven in Trace 59), and the fresh-fd-per-window `gntdev` pattern are verified directly in source; actual dom0 OOM-kill threshold and exact Xen/kernel accounting per repeated MFN/grant-ref still need a bounded live measurement to confirm exact amplification factor.

---

## LEAD Q44-G-0021-02 | qubes-gui-daemon/shmoverride/shmoverride.c:572 | Failed `try_init()` leaves `global_buf` matching `/dev/xen/gntdev` while setting `shm_args = NULL`, causing NULL-deref crash of Xorg/Xwayland in `assign_off()` and `mmap()`

- **Trust boundary & call chain:** `guest (via qubes-guid) or local GuiVM client -> GuiVM/dom0 Xorg/Xwayland`
  1. At Xorg/Xwayland startup, `initfunc()` (`shmoverride.c:600-603`) -> `try_init()` (`shmoverride.c:458-599`) opens `/dev/xen/gntdev` (`501`) and populates static `global_buf` via `real_fstat(VER gntdev_fd, &global_buf)` (`504`).
  2. A subsequent initialization step fails — e.g. `xc_interface_open()` failing with `EACCES` on `/dev/xen/privcmd` in a non-root GuiVM (`sys-gui`, line `512`), or `flock(idfd, LOCK_EX | LOCK_NB)` failing (`547`, e.g. a second `Xwayland` instance started with `-displayfd` so `get_display()` defaults to `0` and collides on `/var/run/qubes/shm.id.0`), or `xengnttab_open()` / `get_display()` / `open()` / `ftruncate()` / `fchmod()` / `mmap()` failing (`522-569`).
  3. `try_init()` jumps to `cleanup:` (`572-598`), logs `"shmoverride: running without override\n"`, closes `gntdev_fd`, sets `shm_args = NULL` (`597`), **and does not clear `global_buf`** (and also has an inverted `if (!xc_hnd)` check at `575`).
  4. Later, when Xorg/Xwayland processes an `MIT-SHM` `AttachFd` passing a `/dev/xen/gntdev` descriptor (e.g., from `qubes-guid` triggered by guest `MSG_WINDOW_DUMP` if a pre-existing/stale `/var/run/qubes/shm.id.$DISPLAY` allowed `qubes-guid` to start, or from any X11 client able to open `/dev/xen/gntdev` via group `qubes`), `fstat()`/`fstat64()` (`shmoverride.c:447-456`) matches `global_buf` and calls `assign_off(&buf->st_size)` (`425-444`), dereferencing `shm_args->type` at `427` (NULL + 4 -> `SIGSEGV`). The same unchecked `shm_args->type` dereference exists in `mmap()` (`shmoverride.c:177-194`).

- **Attacker control, vulnerable code, and failure mode:**
  In any Xorg/Xwayland instance where `try_init()` entered `cleanup:` after line `504`, `shmoverride.so` claims to run "without override" but keeps its `fstat`/`fstat64`/`mmap`/`mmap64` hooks armed against `/dev/xen/gntdev` while `shm_args` is `NULL`. The very first `fstat` or `mmap` on a `/dev/xen/gntdev` descriptor immediately crashes the X server with `SIGSEGV`.

  Verbatim vulnerable code in `qubes-gui-daemon/shmoverride/shmoverride.c:425-457, 501-598`:
  ```c
  static int assign_off(off_t *off) {
      size_t s;
      switch (shm_args->type) {
  ...
  #define STAT(id)                                          \
  ASM_DEF(int, f ## id, int filedes, struct id *buf) {      \
      try_init();                                           \
      int res = real_f ## id(VER filedes, buf);             \
      if (res ||                                            \
          !S_ISCHR(buf->st_mode) ||                         \
          buf->st_dev != global_buf.st_dev ||               \
          buf->st_ino != global_buf.st_ino ||               \
          buf->st_rdev != global_buf.st_rdev)               \
          return res;                                       \
      return assign_off(&buf->st_size);                     \
  }
  ```
  ```c
      } else if ((gntdev_fd = open("/dev/xen/gntdev", O_PATH | O_CLOEXEC | O_NOCTTY)) == -1) {
          perror("open /dev/xen/gntdev");
          goto cleanup;
      } else if (real_fstat(VER gntdev_fd, &global_buf)) {
          perror("stat /dev/xen/gntdev");
          goto cleanup;
  ...
  cleanup:
      fprintf(stderr, "shmoverride: running without override\n");
  #ifdef XENCTRL_HAS_XC_INTERFACE
      if (!xc_hnd) {
          xc_interface_close(xc_hnd);
          xc_hnd = NULL;
      }
  #else
  ...
      shm_args = NULL;
      return 0;
  ```
  Additionally, line `575` (`if (!xc_hnd)`) is inverted: when `xc_interface_open()` fails (`xc_hnd == NULL`), it calls `xc_interface_close(NULL)`, whereas when a later step fails (`xc_hnd != NULL`), it leaks the `xc_hnd` handle (and `xgt` opened at line `522` is never closed in `cleanup:` either).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under **default dom0 Qubes OS** (root Xorg on `:0`), `try_init()` succeeds completely so `shm_args != NULL` and an untrusted guest cannot trigger the init failure.
  - Triggerable in **opt-in non-root GuiVM (`sys-gui` / Xwayland)** where `/dev/xen/gntdev` is `0660 root:qubes` (so `real_fstat` at `504` succeeds) while `/dev/xen/privcmd` is `0600 root:root` (so `xc_interface_open()` fails at `512`), or whenever a second Xorg/Xwayland server fails `flock` on `/var/run/qubes/shm.id.$DISPLAY` (`547`), provided a client (such as `qubes-guid` using a pre-existing/stale `shm.id.$DISPLAY`, or any `qubes`-group client) passes a `/dev/xen/gntdev` fd to `MIT-SHM` `AttachFd`.

- **Decisive verification observation (description only):**
  Launch an X server (or test harness preloading `shmoverride.so`) in an environment where `/dev/xen/gntdev` can be `open(O_PATH)`'d and `fstat`'d, while `xc_interface_open()` or `flock(/var/run/qubes/shm.id.$DISPLAY)` fails so stderr prints `shmoverride: running without override`. Then call `fstat()` or `mmap()` on a `/dev/xen/gntdev` file descriptor (or send `XShmAttachFd` with a `gntdev` fd); observe an immediate `SIGSEGV` at `assign_off()` (`shmoverride.c:427`) or `mmap()` (`shmoverride.c:194`) on unpatched code, and normal pass-through (no crash) after zeroing `global_buf` in `cleanup:` and checking `if (!shm_args)` in `fstat`/`mmap`.

- **Duplicate check:**
  - **Partially known / unpatched gap:**
    - `/srv/lanes/qubeswave/ref/tracker/audit/phase1/gui-daemon.md:133` previously noted this exact NULL dereference (`global_buf` kept while `shm_args = NULL`) as latent.
    - Open PR `QubesOS/qubes-gui-daemon#199` (`shmoverride: keep mapping grant refs without privcmd`, `history.tsv`) fixes `xc_interface_open()` failing in non-root GuiVM and the inverted `if (!xc_hnd)` at line `575`, **but does NOT clear `global_buf` or check `if (!shm_args)`** in `fstat`/`mmap`, leaving the NULL-deref live for every other `cleanup:` failure path (`xengnttab_open`, `get_display`, `open`, `flock`, `ftruncate`, `fchmod`, `mmap`).
    - Tracker advisory `ADV:43` (`S4-05`, `qubes-gui-daemon-{main,r43}.patch`) fixes `shm_segsz_mfns()` underflow and inverted `if (!xc_hnd)`, **and likewise does NOT clear `global_buf` or check `if (!shm_args)`**.

- **Comparison with `r43`:**
  `r43` has the **exact same vulnerable code** (`shmoverride.c` is byte-for-byte identical between `r43` and `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-gui-daemon/shmoverride/shmoverride.c:try_init` and `assign_off` returned `initfunc`, `descfunc`, `shm_segsz_mfns`, `shm_segsz_grant_refs`, `mmap_mfns`, `mmap_grant_refs`, `X-wrapper-qubes.c:main`, and `xside.c:qubes_xcb_send_xen_fd`.
  - `qubesidx.py query --tree r44 "try_init cleanup sets pointer NULL without clearing stat guard global_buf"` returned `shmoverride.c:initfunc`, `shmoverride.c:try_init`, `gui-common/double-buffer.c:double_buffer_init`, `qubes-core-qrexec/libqrexec/buffer.c:buffer_init`, `qubes-core-qubesdb/daemon/buffer.c:buffer_free`, `qubes-app-linux-split-gpg/src/gpg-list-options.c:buf_assert_invariants`, and `qubes-linux-utils/qrexec-lib/pack.c:qfile_pack_init` (none share this `LD_PRELOAD` stat-guard pattern; this defect is unique to `shmoverride.c`).

- **Confidence:** `medium` — the NULL pointer dereference and inverted `!xc_hnd` check are 100% certain directly from the source code, and remain unpatched even in open PR `#199` for non-privcmd init failures, but confidence for default Qubes OS cross-boundary exploitability is `medium` because reaching `cleanup:` requires non-default GuiVM (`sys-gui`) or a secondary X server / `flock` collision condition rather than a healthy default root dom0 `:0` Xorg server.
