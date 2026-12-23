# Security Audit Findings: Q44-G-0011 (`qubes-gui-daemon/gui-daemon/xside.c:3447-4274`)

## LEAD Q44-G-0011-01 | qubes-gui-daemon/gui-daemon/xside.c:3973 | Unbounded per-qube MSG_WINDOW_DUMP grant mappings exhaust dom0/GuiVM gntdev/maptrack (crashing peer qubes' qubes-guid), Xorg VMAs, and inter_appviewer_lock

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM, DispVM, TemplateVM, or HVM stubdomain attacking dom0 or opt-in `sys-gui` `qubes-guid`, shared Xorg, and dom0/GuiVM Xen grant infrastructure).
  - `handle_message()` (`qubes-gui-daemon/gui-daemon/xside.c:4277,4368-4372`) on `MSG_WINDOW_DUMP`
  - `-> handle_window_dump()` (`qubes-gui-daemon/gui-daemon/xside.c:4218-4267`)
  - `-> handle_window_dump_body()` (`xside.c:4204-4216`) -> `handle_window_dump_body_grant_refs()` (`xside.c:4164-4202`)
  - `-> qubes_xcb_send_xen_fd()` (`xside.c:3973-4053`)
  - `-> xcb_shm_attach_fd_checked()` (`xside.c:4034`) -> shared dom0/GuiVM Xorg `ProcShmAttachFd` -> `shmoverride.c:mmap()` / `mmap_grant_refs()` (`qubes-gui-daemon/shmoverride/shmoverride.c:115-123,201-205`).
  - Paired with `handle_create()` (`xside.c:3249-3307`), which imposes no limit on window count in `g->remote2local` / `g->wid2windowdata`.

- **Attacker control, vulnerable code, and defect mechanics:**
  An untrusted qube controls the number of windows created via `MSG_CREATE`, whether those windows are ever mapped, the `width`/`height` (up to `16384x6144`) and grant-ref array (`count` up to `MAX_GRANT_REFS_COUNT = 98,304` pages = 384 MiB per window) sent in `MSG_WINDOW_DUMP`, the contents of `refs[]` (including repeating a small set of valid read-only grant references), and message frequency.

  In `handle_window_dump()` (`qubes-gui-daemon/gui-daemon/xside.c:4243-4266`):
  ```c
      if (untrusted_wd_hdr.width > MAX_WINDOW_WIDTH ||
          untrusted_wd_hdr.height > MAX_WINDOW_HEIGHT)
      {
          too_big_window_error("WINDOW_DUMP", untrusted_wd_hdr.width, untrusted_wd_hdr.height);
      }
      vm_window->image_width = untrusted_wd_hdr.width;
      vm_window->image_height = untrusted_wd_hdr.height;
      //VERIFY(untrusted_wd_hdr.bpp == 24);

      handle_window_dump_body(g, wd_type, untrusted_wd_body_len, &img_data_size,
                              &shm_args, &shm_args_len);

      if (img_data_size < (size_t) (vm_window->image_width *
                                    vm_window->image_height *
                                    4)) {
          fprintf(stderr,
              "handle_window_dump: got too small image data size (%zu)"
              " for window 0x%lx (remote 0x%lx)\n",
              img_data_size, vm_window->local_winid, vm_window->remote_winid);
          exit(1);
      }

      qubes_xcb_send_xen_fd(g, vm_window, shm_args, shm_args_len);
      free(shm_args);
  ```

  In `qubes_xcb_send_xen_fd()` (`qubes-gui-daemon/gui-daemon/xside.c:3991-4039`):
  ```c
      inter_appviewer_lock(g, 1);
      int dup_fd;
      switch (shm_args->type) {
      ...
      case SHM_ARGS_TYPE_GRANT_REFS:
          if ((dup_fd = openat(g->xen_dir_fd, "gntdev", O_RDWR|O_CLOEXEC|O_NOCTTY)) == -1)
              err(1, "open(\"/dev/xen/gntdev\")");
          struct shm_args_grant_refs *s =
              (struct shm_args_grant_refs *)((uint8_t *)shm_args + sizeof(struct shm_args_hdr));
          struct ioctl_gntdev_map_grant_ref *gref = malloc(
                  s->count * sizeof(struct ioctl_gntdev_grant_ref) +
                  offsetof(struct ioctl_gntdev_map_grant_ref, refs));
          if (!gref)
              err(1, "malloc failed");
          gref->count = s->count;
          gref->pad = 0;
          gref->index = UINT64_MAX;
          for (size_t i = 0; i < s->count; ++i) {
              gref->refs[i].domid = g->domid;
              gref->refs[i].ref = s->refs[i];
          }
          if (ioctl(dup_fd, IOCTL_GNTDEV_MAP_GRANT_REF, gref) != 0)
              err(1, "ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)");
          ...
          s->off = gref->index;
          free(gref);
      }
      memcpy(g->shm_args, shm_args, shm_args_len);
      memset(((uint8_t *) g->shm_args) + shm_args_len, 0,
             SHM_ARGS_SIZE - shm_args_len);
      const xcb_void_cookie_t cookie =
          check_xcb_void(
              xcb_shm_attach_fd_checked(g->cb_connection, vm_window->shmseg,
                                        dup_fd, true),
              "xcb_shm_attach_fd_checked");
      xcb_aux_sync(g->cb_connection);
      error = xcb_request_check(g->cb_connection, cookie);
      inter_appviewer_lock(g, 0);
  ```

  What goes wrong:
  1. **No per-qube quota on attached SHM segments or total mapped grant pages** (and unmapped windows are accepted). Each `MSG_WINDOW_DUMP` opens a distinct `/dev/xen/gntdev` fd (`4004`), calls `IOCTL_GNTDEV_MAP_GRANT_REF` (`4020`), and passes the fd to the single shared dom0/GuiVM Xorg server (`4034`), which `mmap()`s it (`shmoverride.c:115-123`) and closes the fd while the VMA keeps the kernel `struct file` and Xen grant maptrack entries pinned indefinitely. A guest can reuse a tiny set of read-only grant references (each read-only grant can be pinned up to 65,535 times in Xen, so ~64 guest pages = 256 KiB can fill >4 million maptrack slots).
  2. **Global dom0/GuiVM grant-mapping exhaustion + cross-qube `qubes-guid` crash:** Under default Qubes Xen (`gnttab_max_maptrack_frames=4096`, i.e., `2,097,152` global maptrack entries for all of dom0) or Linux `xen-gntdev`'s `limit` (`pages_mapped`), just 1–22 unmapped windows from one compromised qube exhaust dom0's global grant-mapping capacity. Any *other* running qube (e.g., `vault`, `work`) that creates or resizes a window then hits `ioctl(dup_fd, IOCTL_GNTDEV_MAP_GRANT_REF, gref) != 0` at `xside.c:4020-4021` and immediately terminates via `err(1, ...)` (closing all windows of the victim qube), or fails `mmap()` in Xorg; concurrently, new `vchan`, `qrexec`, `qubesdb`, `xen-blkback`, and `xen-netback` grant mappings in dom0 fail system-wide.
  3. **Shared dom0 Xorg `vm.max_map_count` exhaustion:** Each attached window creates 1 unmergeable VMA in dom0 Xorg (distinct `/dev/xen/gntdev` `struct file`). Because Xorg closes the fd immediately after `mmap()` and Xorg grants ~2^21 XIDs per client, ~65,000 unmapped `1x1` windows (~3 MiB vchan traffic) exhaust dom0 Xorg's default `vm.max_map_count = 65530`, breaking `mmap()` across all qubes and dom0 X11 clients.
  4. **Global `inter_appviewer_lock` starvation:** `qubes_xcb_send_xen_fd` holds the global `/run/qubes/appviewer.lock` (`3991-4039`) across `openat`, `malloc`, `IOCTL_GNTDEV_MAP_GRANT_REF`, 397 KiB `memcpy`/`memset`, and synchronous Xorg `mmap` + `xcb_aux_sync` for up to 98,304 pages per call, allowing one qube to stall other qubes' window attachments and inter-VM clipboard copy/paste.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any single compromised qube with a GUI daemon connection (`qubes-guid` running in dom0 or `sys-gui`), which is true for every standard AppVM/DispVM/TemplateVM under Qubes OS defaults; no user interaction required (windows never need to be mapped).
  - Unverified assumptions: Exact live value of `/sys/module/xen_gntdev/parameters/limit` and `/proc/sys/vm/max_map_count` on default Qubes OS 4.3/4.4 dom0 (affects exact window count to saturate `gntdev` vs Xen's `gnttab_max_maptrack_frames=4096`, and whether Linux `xen-gntdev`'s `limit` is per-open or global in the exact dom0 kernel build; Xen's `gnttab_max_maptrack_frames=4096` and dom0 Xorg's `vm.max_map_count` are strictly global regardless).

- **Decisive observation for a verification test (description only):**
  On a live Qubes OS system, have one test qube send `MSG_CREATE` + `MSG_WINDOW_DUMP` for unmapped windows (first with large repeated-grant-ref counts to approach dom0's `gntdev`/maptrack ceiling, and separately with `1x1` 1-grant-ref windows while monitoring `/proc/$(pidof Xorg)/maps | wc -l`). Observe: (a) whether a second, unrelated qube's `qubes-guid` exits at `xside.c:4020-4021` or fails `xcb_shm_attach_fd` / `vchan` startup once global grant capacity is saturated, and (b) whether dom0 Xorg's VMA count grows 1:1 with unmapped windows toward `vm.max_map_count` and rejects new SHM attachments from a second qube.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **New.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` for `qubes_xcb_send_xen_fd`, `handle_window_dump`, `IOCTL_GNTDEV_MAP_GRANT_REF`, `maptrack`, `max_map_count`, and `inter_appviewer_lock`. Prior DoS advisories (`ADV:06-LOW-DOS`) cover only `qmemman` and `qubesdb-daemon`, `ADV:28-LOW-LOCAL` covers local `/dev/xen/*` kernel memory corruption, and `QubesOS/qubes-gui-daemon#199` covers `shmoverride.c` falling back when `privcmd` is absent. None report unbounded per-qube `MSG_WINDOW_DUMP` grant/VMA/lock exhaustion in `qubes-guid`.

- **Comparison with `r43`:**
  **Present (identical).** Both `qubes_xcb_send_xen_fd()` (`r43/qubes-gui-daemon/gui-daemon/xside.c:3719-3799`) and `handle_window_dump()` (`r43/qubes-gui-daemon/gui-daemon/xside.c:3964-4013`) are byte-for-byte identical in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes_xcb_send_xen_fd`: top hits were `xside.c:handle_shmimage` (blits existing `shmseg`), `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:main` (checked: one-shot CLI helper sending one fd over `SCM_RIGHTS` in stubdom, no loop/grant allocation), `xside.h:put_shm_image`, `xside.c:qubes_xcb_handler`, `xside.c:release_mapped_mfns`, `xside.c:process_xevent_expose`, and `xside.c:handle_mfndump` (sibling variant, `LEAD Q44-G-0011-02`).
  - `qubesidx.py query --tree r44 -k 8 "gntdev xengnttab_map_grant_ref unbounded grant mapping per domain resource limit"`: top hits were `qubes-gui-daemon/shmoverride/shmoverride.c:mmap_grant_refs` / `shm_segsz_grant_refs` / `assign_off` (checked: Xorg side of this exact path; enforces only per-segment `MAX_GRANT_REFS_COUNT`), `xside.c:handle_window_dump_body_grant_refs`, `xside.c:release_mapped_mfns`, and `qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch` (stubdom-internal QEMU mapcache, isolated inside the guest's own stubdomain).
  - `qubesidx.py query --tree r44 -k 8 "unbounded window list_insert calloc per guest resource exhaustion dom0"`: confirmed `xside.c:handle_create` (`3249-3307`) and `common/list.c:list_insert` (`48-61`) impose zero window-count cap.

- **Confidence:** **High.** Every missing check (`handle_create`, `handle_window_dump`, `qubes_xcb_send_xen_fd`, and `shmoverride.c`) was verified directly in source, along with the fatal `err(1, "ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)")` on line 4020-4021 and Qubes's default `gnttab_max_maptrack_frames=4096`. (Note: under Qubes OS's QSB policy, pure availability/DoS findings are generally tracked outside QSB scope unless combined with another impact, though cross-boundary persistent dom0/GuiVM DoS is in scope for this audit.)

---

## LEAD Q44-G-0011-02 | qubes-gui-daemon/gui-daemon/xside.c:4092 | Deprecated MSG_MFNDUMP stays enabled in dom0 without per-qube caps, bypassing gntdev/maptrack via privcmd to OOM dom0 page tables or exhaust Xorg vm.max_map_count

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM, DispVM, TemplateVM, or HVM stubdomain attacking dom0 Xorg and dom0 kernel memory).
  - `handle_message()` (`qubes-gui-daemon/gui-daemon/xside.c:4277,4339-4343`) on `MSG_MFNDUMP`
  - `-> handle_mfndump()` (`qubes-gui-daemon/gui-daemon/xside.c:4092-4162`)
  - `-> qubes_xcb_send_xen_fd()` (`xside.c:3973-4053`, `case SHM_ARGS_TYPE_MFNS` at `3994-3999`)
  - `-> xcb_shm_attach_fd_checked()` (`xside.c:4034`) -> dom0 Xorg `ProcShmAttachFd` -> `shmoverride.c:mmap()` -> `mmap_mfns()` (`qubes-gui-daemon/shmoverride/shmoverride.c:89-111`) -> `xc_map_foreign_pages()` (`/dev/xen/privcmd` `IOCTL_PRIVCMD_MMAPBATCH_V2`).

- **Attacker control, vulnerable code, and defect mechanics:**
  `MSG_MFNDUMP` was deprecated in GUI protocol 1.2 (`qubes-gui-common/include/qubes-gui-protocol.h:34`), yet `handle_mfndump()` still accepts it unconditionally whenever `g->in_dom0` is true (default Qubes OS), regardless of protocol version (even 1.9) or guest virtualization mode.

  In `handle_mfndump()` (`qubes-gui-daemon/gui-daemon/xside.c:4101-4161`):
  ```c
      release_mapped_mfns(g, vm_window);
      read_struct(g->vchan, untrusted_shmcmd);
      if (!g->in_dom0) {
          fprintf(stderr, "Qube %s (id %d) sent a MSG_MFNDUMP message, but this GUI daemon instance is not running in dom0.\n"
                          "Since we are not in dom0, we cannot process this request.\n"
                          "\n"
                          "Please upgrade the GUI agent in the VM if possible\n",
                          g->vmname,
                          g->domid);
          exit(1);
      }
      ...
      if (untrusted_shmcmd.num_mfn > MAX_MFN_COUNT)
          errx(1, "MSG_MFNDUMP: too many MFNs (limit %zu got %" PRIu32 ")",
               (size_t)MAX_MFN_COUNT, untrusted_shmcmd.num_mfn);
      num_mfn = untrusted_shmcmd.num_mfn;
      if (untrusted_shmcmd.width > MAX_WINDOW_WIDTH ||
          untrusted_shmcmd.height > MAX_WINDOW_HEIGHT)
      {
          too_big_window_error("MFNDUMP", untrusted_shmcmd.width, untrusted_shmcmd.height);
      }
      ...
      read_data(g->vchan, (char *) &shm_args_mfns->mfns[0], mfns_len);
      if (num_mfn * 4096 <
          vm_window->image_width * vm_window->image_height * 4 + off) {
          errx(1, "handle_mfndump for window 0x%x(remote 0x%x)"
              " got too small num_mfn= 0x%x\n",
              (int) vm_window->local_winid,
              (int) vm_window->remote_winid, num_mfn);
      }
      qubes_xcb_send_xen_fd(g, vm_window, shm_args, shm_args_len);
      free(shm_args);
  ```

  What goes wrong:
  1. Unlike `MSG_WINDOW_DUMP`, `SHM_ARGS_TYPE_MFNS` causes dom0 Xorg (`shmoverride.c:101`) to map guest pages directly via `xc_map_foreign_pages(xc_hnd, shm_args->domid, PROT_READ, pfntable, count)` (`/dev/xen/privcmd`), **completely bypassing `/dev/xen/gntdev` limits and Xen grant maptrack limits**.
  2. Because there is no per-qube window limit, no per-qube mapped-page limit, no mapped-window check, and no duplicate-MFN/GFN rejection, an untrusted PV/PVH/HVM qube can create thousands of unmapped windows and send `MSG_MFNDUMP` repeating a single valid GFN/MFN of its own memory `98,304` times (`384 MiB` virtual per window).
  3. Each `384 MiB` foreign mapping allocates ~`768 KiB` of unswappable dom0 kernel L1 page tables in dom0 Xorg's `mm_struct` (plus an unmergeable `VM_PFNMAP` VMA). Creating ~3,000–4,000 unmapped windows (~1.2–1.5 GiB vchan traffic) allocates ~2.3–3.1 GiB of unswappable dom0 kernel page tables, exhausting default dom0 RAM (`dom0_mem=max:4096M`) and triggering the dom0 OOM killer (killing dom0 Xorg or `qubesd`). Alternatively, ~65,000 `1`-page unmapped `MSG_MFNDUMP` windows (~3 MiB vchan traffic) exhaust dom0 Xorg's `vm.max_map_count = 65530`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS configuration with GUI daemon in dom0 (`g->in_dom0 == true`), any compromised qube (even with minimal RAM), no user interaction. (Does not affect opt-in `sys-gui` because `handle_mfndump` exits when `!g->in_dom0`.)
  - Unverified assumptions: Exact Xen foreign-page per-page reference-count ceiling on a single GFN (if capped at e.g. 2^26 or similar, spreading across ~100–1000 distinct guest GFNs = 400 KiB–4 MiB of guest RAM trivially avoids any single-page refcount cap).

- **Decisive observation for a verification test (description only):**
  On a live dom0-GUI Qubes OS 4.3/4.4 host, have one test qube negotiate protocol 1.9, send `MSG_CREATE` + `MSG_MFNDUMP` for unmapped windows referencing its own valid GFNs, and record dom0 `VmPTE` (`/proc/$(pidof Xorg)/status`), `/proc/meminfo` (`PageTables`, `MemAvailable`), and Xorg VMA count (`/proc/$(pidof Xorg)/maps | wc -l`) before and after. Confirm that `MSG_MFNDUMP` is accepted despite protocol 1.9 and grows dom0 Xorg `VmPTE` / VMA count without bound until memory or `vm.max_map_count` exhaustion.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **New.** Checked `history.tsv` and `/srv/lanes/qubeswave/ref/`: `QubesOS/qubes-gui-daemon#199` addresses `shmoverride.c` when `privcmd` is absent (for `sys-gui`), and `ADV:43` notes only `shm_segsz_mfns` underflow in `shmoverride.c` (`count == 0 && off > 0`, which `handle_mfndump:4153` already rejects). Neither `history.tsv` nor `ref/tracker/` reports deprecated `MSG_MFNDUMP` remaining enabled in dom0 as a `privcmd` page-table/VMA exhaustion vector.

- **Comparison with `r43`:**
  **Present (identical).** `handle_mfndump()` in `r43/qubes-gui-daemon/gui-daemon/xside.c:3838-3908` is byte-for-byte identical to `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:handle_mfndump`: top hits were `xside.c:handle_window_dump` (`LEAD Q44-G-0011-01`), `xside.c:handle_window_dump_body`, `xside.c:handle_shmimage`, `xside.c:release_mapped_mfns`, `xside.c:handle_message`, `xside.c:qubes_xcb_send_xen_fd`, and `shmoverride/shmoverride.c:mmap_mfns` (checked: calls `xc_map_foreign_pages` with no global page cap).
  - `qubesidx.py query --tree r44 -k 8 "MSG_MFNDUMP xc_map_foreign_pages foreign page mapping unbounded window dump"`: confirmed `xside.c:handle_mfndump` and `shmoverride.c:mmap_mfns` are the only sites in `r44` using `xc_map_foreign_pages` on guest-triggered GUI messages.

- **Confidence:** **High.** Directly verified in `xside.c:4092-4162`, `xside.c:3994-3999`, and `shmoverride.c:89-111`.

---

## LEAD Q44-G-0011-03 | qubes-gui-daemon/gui-daemon/xside.c:3780 | restack_windows early break and post-map restacking in handle_map let an untrusted popup raise itself above active screen lockers

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM/DispVM/TemplateVM overlaying an active dom0/GuiVM screen locker).
  - `handle_message()` (`qubes-gui-daemon/gui-daemon/xside.c:4326-4329`) on `MSG_MAP`
  - `-> handle_map()` (`qubes-gui-daemon/gui-daemon/xside.c:3836-3894`)
  - `-> map_vm_window()` (`xside.c:3880`) -> `do_shm_update()` (`xside.c:3886`) -> `restack_windows()` (`xside.c:3780-3831`) -> `XRaiseWindow()` (`xside.c:3890`).

- **Attacker control, vulnerable code, and defect mechanics:**
  An untrusted qube controls when it sends `MSG_CREATE`, `MSG_MAP` (`override_redirect = 1`), and `MSG_UNMAP` for its popup windows.

  In `restack_windows()` (`qubes-gui-daemon/gui-daemon/xside.c:3802-3830`):
  ```c
      current_pos = -1;
      goal_pos = -1;
      for (i = 0; i < (int) children_count; i++) {
          if (children_list[i] == vm_window->local_winid) {
              current_pos = i;
              break;
          } else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
              goal_pos = i;
      }

      /* Reorder if needed */

      if (current_pos != -1 && goal_pos != -1) {
          Window to_restack[2];

          assert(current_pos > goal_pos);
          ...
          to_restack[0] = children_list[goal_pos];
          to_restack[1] = vm_window->local_winid;

          XRestackWindows(g->display, to_restack, 2);
      }

      XFree(children_list);
      return goal_pos;
  ```

  In `handle_map()` (`qubes-gui-daemon/gui-daemon/xside.c:3880-3892`):
  ```c
      map_vm_window(g, vm_window);

      if (vm_window->override_redirect) {
          /* force window update to draw colorful frame, even when VM have not
           * sent any content yet */
          do_shm_update(g, vm_window, 0, 0, vm_window->width, vm_window->height);
          if (restack_windows(g, vm_window) == -1) {
              // Ensure override redirect window is raised after mapping
              // But only if no screensaver is active
              XRaiseWindow(g->display, vm_window->local_winid);
          }
          XFlush(g->display);  // Ensure redraw and raise takes effect immediately
      }
  ```

  What goes wrong:
  1. `restack_windows()` traverses `children_list` bottom-to-top and executes `break;` as soon as it sees `vm_window->local_winid` (`3804-3806`). Whenever `vm_window` is already stacked below the active screen locker (either because it was created prior to locking, or because on a first `MSG_MAP` while locked `restack_windows()` moved it below the locker and `MSG_UNMAP` left its stacking position below the locker), the loop exits before inspecting the screen locker above it and returns `goal_pos == -1`.
  2. `handle_map()` (`3887-3890`) treats `restack_windows() == -1` as "no screensaver is active" and calls `XRaiseWindow(g->display, vm_window->local_winid)`, raising the untrusted qube's popup (up to 90% of the screen) **persistently above the active screen locker** — bypassing `should_keep_on_top()` even for recognized lockers such as `xscreensaver` (or `xfce4-screensaver` even when passed via `--screensaver-name`).
  3. On initial map of a newly created window, `handle_map()` calls `map_vm_window()` (`3880`) and `do_shm_update()` (`3886`) *before* `restack_windows()` (`3887`), briefly rendering the popup above the screen locker before restacking it.
  4. Minor defensive defect: `children_list` (`3784`) is uninitialized if `XQueryTree()` (`3790`) fails (return value unchecked).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any running untrusted qube and an active X11 screen locker (`xscreensaver` or `xfce4-screensaver`); zero user interaction required beyond locking the screen.
  - Unverified assumptions: None — confirmed by code inspection and prior bare-metal verification recorded in `ref/tracker` for PR `#201`.

- **Decisive observation for a verification test (description only):**
  With a recognized screen locker (`xscreensaver`, or `xfce4-screensaver` passed via `--screensaver-name`) active, have a test qube send `MSG_CREATE` (`override_redirect=1`), `MSG_MAP`, `MSG_UNMAP`, and a second `MSG_MAP`. Inspect the X11 stacking order (`xwininfo -root -tree`) and full-screen framebuffer capture after the second `MSG_MAP`: the qube's popup sits above the screen locker window and is visible on the locked screen.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already reported (unmerged in `r44` and `r43`).** Tracked in `ADV:43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup` and open upstream PR `QubesOS/qubes-gui-daemon#201` (commit 2).

- **Comparison with `r43`:**
  **Present (identical).** `restack_windows()` (`r43:xside.c:3526-3577`) and `handle_map()` (`r43:xside.c:3582-3640`) are byte-for-byte identical in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:restack_windows`: all top hits are inside `qubes-gui-daemon/gui-daemon/xside.c` (`check_window_references`, `process_xevent_reparent`, `fix_docked_xy`, `should_keep_on_top`, `moveresize_vm_window`, `map_vm_window`, `check_nonmanaged_window`). Checked `moveresize_vm_window` (`2101-2159`) and `map_vm_window` (`2089-2096`): neither calls `XRaiseWindow` or `XMapRaised`.
  - `qubesidx.py query --tree r44 -k 8 "XQueryTree restack override_redirect window above screensaver lock screen XRaiseWindow"`: confirmed `xside.c:restack_windows` and `handle_map` are the sole stacking/raise sites in `r44`.

- **Confidence:** **High.** Deterministic logic bug verified directly in source and corroborated by the existing live proof in `ref/tracker` for `QubesOS/qubes-gui-daemon#201`.

---

## LEAD Q44-G-0011-04 | qubes-gui-daemon/gui-daemon/xside.c:3746 | should_keep_on_top defaults only to xscreensaver and ignores non-override-redirect dom0 security prompts (xfce4-screensaver and qrexec-policy-agent)

- **Trust boundary & call chain:** `guest -> GuiVM` (compromised AppVM/DispVM/TemplateVM overlaying the default Qubes OS lock screen or focused dom0 qrexec confirmation dialog to spoof UI / hijack Enter approval).
  - `handle_message()` (`xside.c:4328`) -> `handle_map()` (`xside.c:3836,3887-3890`) -> `restack_windows()` (`xside.c:3780,3807`) -> `should_keep_on_top()` (`qubes-gui-daemon/gui-daemon/xside.c:3746-3775`), relying on `g->screensaver_names[]` initialized in `parse_cmdline()` (`xside.c:4923`).

- **Attacker control, vulnerable code, and defect mechanics:**
  An untrusted qube can trigger an `override_redirect=1` popup (up to 90% of screen area) at any time via `MSG_CREATE` + `MSG_MAP` (including right after initiating a `qrexec` call that opens a focused, target-preselected dom0 confirmation prompt, or while the desktop is locked with `xfce4-screensaver`).

  In `should_keep_on_top()` (`qubes-gui-daemon/gui-daemon/xside.c:3746-3775`):
  ```c
  static bool should_keep_on_top(Ghandles *g, Window window) {
      int ret;
      XWindowAttributes attr;
      XClassHint hint;
      bool result;
      int i;

      /* Check if the window has override_redirect attribute, and is mapped. */
      ret = XGetWindowAttributes(g->display, window, &attr);
      if (!(ret && attr.override_redirect && attr.map_state == IsViewable))
          return false;

      /* Check if this is a dom0 screensaver window by looking at window class.
       * (VM windows have a prefix, so this is not spoofable by a VM). */
      ret = XGetClassHint(g->display, window, &hint);
      if (!ret)
          return false;

      result = false;
      for (i = 0; i < MAX_SCREENSAVER_NAMES && g->screensaver_names[i]; i++) {
          if (strcmp(hint.res_name, g->screensaver_names[i]) == 0) {
              result = true;
              break;
          }
      }

      XFree(hint.res_name);
      XFree(hint.res_class);
      return result;
  }
  ```

  What goes wrong:
  1. `g->screensaver_names[0]` defaults solely to `"xscreensaver"` (`xside.c:4923`), omitting `"xfce4-screensaver"` (the default Qubes OS 4.3/4.4 Xfce screen locker). Under defaults, `should_keep_on_top()` always returns `false` for `xfce4-screensaver`, so `handle_map()` raises untrusted qube popups above the lock screen.
  2. Line 3755 requires `attr.override_redirect`, and lines 3765-3769 match only `g->screensaver_names[]`. Trusted dom0 managed windows that request `_NET_WM_STATE_ABOVE` — critically `qrexec-policy-agent` confirmation dialogs — are ignored (`return false`), so an untrusted qube's `override_redirect` popup is raised by `handle_map()` (`3890`) directly on top of the focused qrexec confirmation prompt, hiding the real prompt text while keyboard focus (and Enter approval) remains on the hidden prompt.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS 4.3/4.4 Xfce installation (uses `xfce4-screensaver` and `qrexec-policy-agent`). For qrexec prompt spoofing, an untrusted qube invokes an `ask` qrexec service (especially one with a preselected target) and maps an `override_redirect` popup over the prompt while the user presses Enter.
  - Unverified assumptions: None — confirmed in `xside.c:3746-3775`, `xside.c:4923`, and prior live verification in `ref/tracker`.

- **Decisive observation for a verification test (description only):**
  On default Qubes OS 4.3/4.4: (a) lock the screen with `xfce4-screensaver` and map an `override_redirect=1` window from an untrusted qube, observing it rendered above the lock screen; (b) trigger a dom0 `qrexec-policy-agent` confirmation dialog and map an `override_redirect=1` popup from the calling qube over the dialog's coordinates, observing the popup visually covering the focused prompt while Enter still confirms the hidden prompt.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already reported (unfixed in `r44` and `r43`).** The `xfce4-screensaver` default omission is tracked in `ADV:43` and open PR `QubesOS/qubes-gui-daemon#201`; the qrexec-prompt overlay is tracked in `ADV:90`, `ADV:91`, and upstream `qubes-issues#6768`.

- **Comparison with `r43`:**
  **Present (identical).** `should_keep_on_top()` (`r43:xside.c:3492-3521`) and `g->screensaver_names[0] = "xscreensaver"` (`r43:xside.c:4650`) are identical in `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:should_keep_on_top`: all top hits are inside `xside.c` (`force_on_screen`, `validate_override_redirect`, `map_vm_window`, `restack_windows`, `check_window_references`, `moveresize_vm_window`, `check_nonmanaged_window`).
  - `qubesidx.py query --tree r44 -k 8 "screensaver_names XGetClassHint override_redirect keep on top qrexec policy prompt"`: top hits were `xside.c:should_keep_on_top`, `xside.c:validate_override_redirect`, `xside.c:handle_wmclass` (verified `<vmname>:` prefix prevents VM spoofing of `screensaver_names`), `xside.c:evaluate_clipboard_policy*`, and `screen-layout-handler/watch-screen-layout-changes.c:main` (unrelated RandR watcher). No sibling copies of `should_keep_on_top` exist in other `r44` repos.

- **Confidence:** **High.** Directly verified in source (`xside.c:3746-3775`, `3887-3890`, `4923`) and corroborated by live evidence in `ref/tracker` (`ADV:43`, `ADV:90`, `ADV:91`).
