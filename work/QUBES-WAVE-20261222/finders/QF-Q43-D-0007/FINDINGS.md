# Findings — Chunk Q43-D-0007

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:3578-4461` (`r43`, class `R43D`, 25 functions)

## LEAD Q43-D-0007-01 | qubes-gui-daemon/gui-daemon/xside.c:3633 | Override-redirect popup raised above active dom0 lock screen on map/remap

- **Trust boundary:** `guest -> GuiVM` (compromised AppVM/DispVM/TemplateVM -> dom0/GuiVM display and lock screen UI).
- **Exact call chain:**
  1. `main()` event loop (`xside.c:5143`) reads vchan message -> `handle_message()` (`xside.c:4070`, case `MSG_MAP`)
  2. `handle_map()` (`xside.c:3582-3640`) maps the override-redirect window (`map_vm_window()` at `xside.c:3627`), draws it (`do_shm_update()` at `xside.c:3632`), then calls `restack_windows(g, vm_window)` at `xside.c:3633`
  3. `restack_windows()` (`xside.c:3526-3577`, immediately preceding this chunk) queries the root window stacking order bottom-to-top and breaks out of the loop as soon as it sees `vm_window->local_winid` (`xside.c:3550-3552`), returning `goal_pos == -1` whenever the screensaver sits above `vm_window->local_winid`
  4. `handle_map()` interprets `restack_windows(...) == -1` as "no screensaver is active" and executes `XRaiseWindow(g->display, vm_window->local_winid)` at `xside.c:3636`, placing the untrusted qube's override-redirect window on top of the active lock screen.
- **Attacker control, vulnerable code, and failure mode:**
  A compromised qube controls the lifecycle (`MSG_CREATE`, `MSG_MAP`, `MSG_UNMAP`) and pixel content of its override-redirect windows. If the qube creates an override-redirect window before the screen locks (or unmaps a window that was previously restacked below the lock screen; unmapping preserves X11 stacking order) and sends `MSG_MAP` while the screen locker is active, `vm_window->local_winid` is already below the locker in `children_list[]`. `restack_windows()` terminates at `vm_window->local_winid` without inspecting higher entries, returns `-1`, and `handle_map()` unconditionally calls `XRaiseWindow()`, elevating the qube popup above the screensaver. Even when the window was created above the locker, `map_vm_window()` runs before `restack_windows()`, briefly exposing the popup above the lock screen.

  Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:3627-3639`:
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
  Paired with `restack_windows()` (`xside.c:3549-3555`):
  ```c
      for (i = 0; i < (int) children_count; i++) {
          if (children_list[i] == vm_window->local_winid) {
              current_pos = i;
              break;
          } else if (goal_pos == -1 && should_keep_on_top(g, children_list[i]))
              goal_pos = i;
      }
  ```
  This enables UI spoofing over the dom0/GuiVM lock screen (e.g., displaying fake unlock/password prompts or covering the real lock screen up to 90% of the work area, or overlaying while the locker is active).
- **Preconditions under Qubes OS defaults:**
  Any running GUI qube while a configured screensaver (such as `xscreensaver` or `xfce4-screensaver`) is active in dom0/GuiVM. Note that under default Qubes OS 4.3 with `xfce4-screensaver`, a separate issue (`qubes-gui-daemon#201` patch 1) also exists because default `screensaver_names` only lists `"xscreensaver"`, not `"xfce4-screensaver"`, making lock-screen bypass even easier unless configured. Even when the locker's class name IS in `screensaver_names`, the `handle_map`/`restack_windows` early-break bug still raises pre-existing or re-mapped override-redirect popups directly above the lock screen.
- **Decisive verification observation:**
  With a screensaver window whose `res_name` is in `g->screensaver_names` mapped on top of the X11 root stack, create an override-redirect qube window below it (or map/unmap it once after locking so it sits below the locker), then send `MSG_MAP` from the qube. Observe via `XQueryTree` on the root window that the qube's `local_winid` moves above the screensaver window (and appears visibly on top of the locked screen). After fixing `restack_windows` to scan the entire stack and restacking before `map_vm_window`, observe that `local_winid` remains strictly below the screensaver window on both initial map and subsequent unmap/remap cycles.
- **Duplicate check:**
  **Already reported / open PR (not yet merged).** Matches tracker advisory `advisories/02-outside-threat-model-worth-fixing/43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md`, `proofs/QubesOS__qubes-gui-daemon__201-rebase/patch/0002-Keep-qube-popups-below-the-lock-screen-when-they-are.patch`, upstream `QubesOS/qubes-issues#10465`, and open PR `QubesOS/qubes-gui-daemon#201`. Not fixed in `r43` yet.
- **Status in `r44`:**
  **Same vulnerable code present** in `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:3887-3891` (`handle_map`) and `3803-3809` (`restack_windows`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:handle_map` and `r44:qubes-gui-daemon/gui-daemon/xside.c:handle_map`: top hits (`map_vm_window`, `process_xevent_mapnotify`, `handle_unmap`, `handle_dock`, `moveresize_vm_window`, `handle_configure_from_vm`, `handle_create`) checked; none of the other paths call `XRaiseWindow`, though `moveresize_vm_window` (`r43` L1904) calls `map_vm_window` on override-redirect transitions (only when unsetting override-redirect, so WM frames it).
  - `qubesidx.py query "XRaiseWindow restack screensaver override_redirect lock screen"` (both `r43` and `r44`): checked hits including `should_keep_on_top` (`r44` L3746), `restack_windows` (`r44` L3780), `RPCConfirmationWindow._new_focus_stealing_helper` / `_show` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:531-539`, related to already-tracked ADV-90/91 qrexec prompt cover), and `watch-screen-layout-changes.c:main`. No other `XRaiseWindow` call exists in `qubes-gui-daemon`.
- **Confidence:** `high` — deterministic logic bug directly visible in source (`restack_windows` breaks on `local_winid` before scanning higher stack entries, and `handle_map` raises on `-1` return), already confirmed on live Qubes OS 4.3.2 in tracker proof `QubesOS__qubes-gui-daemon__201-rebase`.

---

## LEAD Q43-D-0007-02 | qubes-gui-daemon/gui-daemon/xside.c:3750 | Unbounded per-VM grant mappings and Xorg SHM VMAs via MSG_WINDOW_DUMP enable cross-qube GUI DoS

- **Trust boundary:** `guest -> GuiVM` / `guest -> dom0` (compromised AppVM/DispVM -> shared dom0/GuiVM `Xorg` server, Xen `gntdev` driver, and dom0 Xen grant maptrack table affecting all other qubes).
- **Exact call chain:**
  1. `main()` (`xside.c:5143`) -> `handle_message()` (`xside.c:4062` `MSG_CREATE` to allocate arbitrarily many windows; `xside.c:4110` `MSG_WINDOW_DUMP`, or `xside.c:4086` `MSG_MFNDUMP` in dom0)
  2. `handle_window_dump()` (`xside.c:3964-4013`) -> `handle_window_dump_body()` (`xside.c:3950`) -> `handle_window_dump_body_grant_refs()` (`xside.c:3910-3948`, allowing up to `MAX_GRANT_REFS_COUNT = 98304` grant refs per window, even for an unmapped 1x1 window)
  3. `qubes_xcb_send_xen_fd()` (`xside.c:3719-3799`) opens a new `/dev/xen/gntdev` fd (`xside.c:3750`), issues `ioctl(dup_fd, IOCTL_GNTDEV_MAP_GRANT_REF, gref)` (`xside.c:3766`) for all `s->count` refs, and passes `dup_fd` to the shared `Xorg` process via `xcb_shm_attach_fd_checked()` (`xside.c:3780`)
  4. Inside the shared `Xorg` server (`shmoverride/shmoverride.c:195-204, 115-123`), `mmap_grant_refs()` maps all `count` pages (`MAP_SHARED`) as a persistent VMA held until the guest chooses to unmap/destroy the window or `qubes-guid` exits.
- **Attacker control, vulnerable code, and failure mode:**
  A single untrusted guest can create an unbounded number of unmapped `1x1` windows (`handle_create` has no window count cap) and send `MSG_WINDOW_DUMP` for each window. Each `MSG_WINDOW_DUMP` can specify up to `MAX_GRANT_REFS_COUNT` (98,304) grant references (or up to `xen_gntdev.limit`, typically 65,536 per fd), and can even alias a single guest-owned page up to 64 times per grant ref so minimal guest RAM expands 64x in dom0/Xorg grant maptrack slots. Because `qubes_xcb_send_xen_fd()` tracks neither the number of active SHM segments nor the cumulative count of mapped grant pages for a qube, one compromised qube can:
  - exhaust the shared `Xorg` process's `vm.max_map_count` VMA limit or file-descriptor/MIT-SHM resource pool across many windows, preventing other qubes from attaching window buffers or crashing `Xorg`;
  - exhaust dom0's Xen grant maptrack table (`gnttab_max_maptrack_frames`) or dom0 kernel `gntdev` tracking allocations (`struct gntdev_grant_map`, page arrays, Xen maptrack entries), causing grant mapping failures across dom0 (vchan, blkback, netback, and other qubes' GUI daemons).

  Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:3749-3785`:
  ```c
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
      const xcb_void_cookie_t cookie =
          check_xcb_void(
              xcb_shm_attach_fd_checked(g->cb_connection, vm_window->shmseg,
                                        dup_fd, true),
              "xcb_shm_attach_fd_checked");
      xcb_aux_sync(g->cb_connection);
      error = xcb_request_check(g->cb_connection, cookie);
      inter_appviewer_lock(g, 0);
  ```
  Note also that `handle_window_dump` only checks `img_data_size >= width * height * 4`, never checking an upper bound relative to `width * height * 4`, so an unmapped `1x1` window can attach up to 65,536 (or 98,304) grant pages. In dom0, `MSG_MFNDUMP` (`handle_mfndump` -> `qubes_xcb_send_xen_fd` with `SHM_ARGS_TYPE_MFNS`) likewise has no per-VM limit on cumulative foreign-page VMAs in `Xorg`.
- **Preconditions under Qubes OS defaults:**
  Any running GUI qube with a live vchan connection to dom0/GuiVM `qubes-guid` (default for all AppVMs and DispVMs). Exact cross-qube exhaustion threshold depends on dom0 `gnttab_max_maptrack_frames`, `xen_gntdev.limit`, and Xorg `vm.max_map_count` / `RLIMIT_NOFILE` on a given Qubes OS 4.3.2 host (the prior tracker proof confirmed 64x aliasing and unbounded per-qube growth up to 8,192 pages from 128 guest pages without pushing to full table exhaustion).
- **Decisive verification observation:**
  From an unprivileged test qube, create N unmapped `1x1` windows and send `MSG_WINDOW_DUMP` with grant-ref arrays (e.g., aliasing a small pool of guest grants 64x per ref, or creating thousands of 1-page segments). Measure `/proc/$(pidof Xorg)/maps` (gntdev VMA count and mapped page total), `/proc/$(pidof Xorg)/limits` / `vm.max_map_count`, and Xen maptrack/gntdev errors when a second independent qube attempts to open a new window or create a vchan connection. Confirm whether an untrusted qube can break another qube's GUI or vchan mapping before hitting its own `qubes-guid` exit.
- **Duplicate check:**
  **Already identified in tracker (held, no upstream PR opened yet).** Matches `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/` (`README.md`, `patch-main.diff`, `patch-r43.diff`), which noted the issue is held pending full cross-qube exhaustion demonstration. Not in `history.tsv` QSBs or `submissions.md`.
- **Status in `r44`:**
  **Same vulnerable code present** in `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:3973-4053` (`qubes_xcb_send_xen_fd`), `4164-4202` (`handle_window_dump_body_grant_refs`), and `4218-4267` (`handle_window_dump`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:qubes_xcb_send_xen_fd`: checked top hits including `handle_mfndump` (`r44` L4092, shares same lack of cumulative per-VM SHM VMA cap in dom0), `handle_window_dump` (`r44` L4218), `release_mapped_mfns` (`r44` L3963), `shmoverride.c:try_init`/`descfunc`, and `qubes-vmm-xen-stubdom-linux/helpers/add-fd.c:main` (local stubdom helper, not guest-controlled fd count).
  - `qubesidx.py query "IOCTL_GNTDEV_MAP_GRANT_REF gntdev map grant refs unbounded per-VM limit"` (`r43` and `r44`): checked `shmoverride.c:mmap_grant_refs` (`r44` L115), `shm_segsz_grant_refs` (`r44` L133), `mmap_mfns` (`r44` L91), `assign_off` (`r44` L425), and `qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch`. `shmoverride.c` enforces only the per-request `MAX_GRANT_REFS_COUNT` / `MAX_MFN_COUNT` cap, with no per-domid cumulative cap.
- **Confidence:** `medium` — unbounded per-VM grant/VMA growth in shared dom0 Xorg and 64x grant aliasing are directly confirmed by code and prior tracker evidence, while full cross-qube maptrack or Xorg `max_map_count` exhaustion under live Qubes OS 4.3.2 default limits remains to be measured end-to-end.

---

## LEAD Q43-D-0007-03 | qubes-gui-daemon/gui-daemon/xside.c:4433 | Heap buffer overflow in setuid-root `parse_cmdline_prop()` for `-p` cardinal properties (local dom0/GuiVM only)

- **Trust boundary:** `local group-qubes user in dom0 or GuiVM -> root` (setuid-root `/usr/bin/qubes-guid` before `setuid(getuid())` drop at `xside.c:5078`). **Not reachable from an untrusted guest VM** under Qubes OS defaults (outside the `guest -> dom0` threat model; in default dom0, group `qubes` already has passwordless sudo, though in a hardened dom0 or `sys-gui*` without passwordless sudo it crosses the local privilege boundary).
- **Exact call chain:**
  1. `main()` (`xside.c:4947`) -> `parse_cmdline()` records `-p`/`--prop` strings into `g->extra_props[i].raw_option`
  2. `main()` (`xside.c:5063`, **before** `setgid`/`setuid` privilege drop at `xside.c:5074-5081`) -> `mkghandles()` (`xside.c:729`)
  3. `parse_cmdline_prop()` (`xside.c:4384-4461`) parses `NAME=c:v1,v2,...` and writes `long` (8 bytes on x86_64) elements into a buffer sized `nelements * 4`.
- **Attacker control, vulnerable code, and failure mode:**
  A local caller in group `qubes` running setuid-root `/usr/bin/qubes-guid` (`-rwsr-x--- root:qubes`) controls `-p NAME=c:1,2,3,...`. On 64-bit platforms (`sizeof(long) == 8`, which Xlib `XChangeProperty` with `format == 32` requires), `value_c = malloc(nelements * 4)` allocates half the needed space. The loop writes `nelements` 8-byte `long` values via `value_c[i] = strtoul(...)`, writing `4 * nelements` caller-controlled bytes past the end of the heap chunk while running with `euid == 0`. Furthermore, `mkwindow()` (`xside.c:447-451`) subsequently passes `value_c` with `format = 32` and `nelements` to `XChangeProperty`, reading past the allocation as well. Two secondary hygiene defects sit in the same function: unchecked `strdup(value)` (`xside.c:4409`) and `malloc(sizeof(Atom))` (`xside.c:4415`), and `assert(i == nelements)` (`xside.c:4449`) which aborts on consecutive, leading, or trailing commas (since `strtok` skips consecutive delimiters while the comma counter counts every `','`).

  Vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:4423-4453`:
  ```c
          } else if (strcmp(type, "c") == 0) {
              char *value_tok;
              long *value_c;
              int nelements, i;

              nelements = 1;
              for (i = 0; value[i] != '\0'; i++)
                  if (value[i] == ',')
                      nelements++;

              value_c = malloc(nelements * 4);
              if (!value_c) {
                  fprintf(stderr, "Out of memory\n");
                  exit(1);
              }
              i = 0;
              while ((value_tok = strtok(value, ","))) {
                  errno = 0;
                  value_c[i] = strtoul(value_tok, NULL, 0);
                  if (errno) {
                      perror("strtoul");
                      exit(1);
                  }
                  i++;
                  value = NULL;
              }
              assert(i == nelements);
              g->extra_props[prop_num].type = XA_CARDINAL;
              g->extra_props[prop_num].format = 32;
              g->extra_props[prop_num].data = (char*)value_c;
              g->extra_props[prop_num].nelements = nelements;
  ```
- **Preconditions under Qubes OS defaults:**
  Requires local code execution as a member of group `qubes` in dom0 or a GuiVM (`sys-gui*`). Not triggerable by an untrusted guest VM. Default Qubes installations only pass `s:` string properties (KDE) and grant group `qubes` passwordless sudo in dom0, so this is a local memory-safety/hardening defect rather than a default-install QSB.
- **Decisive verification observation:**
  Invoke `qubes-guid` (built with ASan or under a local test harness calling `parse_cmdline_prop`) with `-p TEST=c:1,2,3,4,5,6,7,8` on x86_64. Observe an immediate ASan heap-buffer-overflow write of size 8 at offset 32 of a 32-byte allocation (`nelements * 4`) at `xside.c:4441`. Changing `malloc(nelements * 4)` to `calloc((size_t)nelements, sizeof(*value_c))` eliminates the overflow.
- **Duplicate check:**
  **Already reported / open PR (not yet merged).** Matches tracker advisory `advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md`, `QubesOS/qubes-issues#11330`, and open PR `QubesOS/qubes-gui-daemon#191`.
- **Status in `r44`:**
  **Same vulnerable code present** in `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:4694-4713`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:parse_cmdline_prop`: checked `parse_cmdline` (`r44` L4772), `parse_cmdline_config_path` (`r44` L4620), `parse_vm_config` (`r44` L5008), `qubes_get_all_atom_properties` (`r44` L640), `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:parse_options`, `qubes-core-qrexec/libqrexec/exec.c:parse_qubes_rpc_command`, and `qubes-app-linux-split-gpg/src/gpg-common.c:parse_options`.
  - `qubesidx.py query "XChangeProperty XA_CARDINAL format 32 malloc long size"` (`r43` and `r44`) plus `rg XChangeProperty` across `r43/qubes-gui-daemon`: checked `mkwindow` (`xside.c:386-451`, note `L398-400` passes `&g->pid` of type `pid_t` (4 bytes) to `XChangeProperty(..., 32, ..., 1)` — outside this chunk, reads 4 adjacent bytes of `Ghandles` struct in `mkwindow`), `dock_window` (`xside.c:2728`, uses `long data[2]` correctly), `png.c:load_png` (uses `unsigned long *` correctly), and `icon-receiver:_unpack_int32_array`. No other `malloc(n * 4)` for `long *` found in this chunk.
- **Confidence:** `high` — unambiguous 64-bit heap buffer overflow in `xside.c:4433-4441` (note low security priority under Qubes threat model because only local `root:qubes` CLI input reaches it).
