# Security Audit Findings: Q44-G-0010

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:2567-3446` (tree `r44`, 19 functions; byte-identical in `r43` at `xside.c:2313-3192`).

---

## LEAD Q44-G-0010-01 | qubes-gui-daemon/gui-daemon/xside.c:2771 | Docked tray-icon SHM amplification causes dom0/GuiVM shared Xorg DoS

- **Trust boundary and call chain**:
  - `guest (untrusted AppVM/DispVM) -> GuiVM/dom0 (qubes-guid and shared single-threaded Xorg server)`.
  - Call chain:
    1. `main` (`xside.c:5432`) -> `handle_message` (`xside.c:4320`) -> `handle_create` (`xside.c:3249`) creates a window up to `MAX_WINDOW_WIDTH x MAX_WINDOW_HEIGHT` (`16384 x 6144`).
    2. `handle_message` (`xside.c:4356`) -> `handle_dock` (`xside.c:3919-3945`) sets `vm_window->is_docked = 1` with no size restriction (even if no system tray embeds or resizes the window).
    3. `handle_message` (`xside.c:4368`) -> `handle_window_dump` (`xside.c:4218-4267`) attaches a guest grant-ref SHM image with `vm_window->image_width` up to `16384` and `vm_window->image_height` up to `6144` (384 MiB; or e.g. `4096 x 4096` = 64 MiB).
    4. `handle_message` (`xside.c:4346`) -> `handle_shmimage` (`xside.c:3227-3244`) -> `do_shm_update` (`xside.c:2573-2803`, line `2771-2776`) -> `tint_tray_and_update` (`gui-daemon/trayicon.c:232-280`, default `TRAY_TINT` mode) or `fill_tray_bg_and_update` (`gui-daemon/trayicon.c:45-129`, `TRAY_BACKGROUND` mode).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The untrusted guest controls `MSG_CREATE` dimensions (`width <= 16384`, `height <= 6144`), `MSG_DOCK`, `MSG_WINDOW_DUMP` dimensions (`image_width <= 16384`, `image_height <= 6144`) and grant refs, and the rate and rectangle `(x, y, width, height)` of 28-byte `MSG_SHMIMAGE` packets (`sizeof(struct msg_hdr) + sizeof(struct msg_shmimage)`).
  - Vulnerable code in `handle_shmimage` (`qubes-gui-daemon/gui-daemon/xside.c:3227-3244`):
    ```c
    static void handle_shmimage(Ghandles * g, struct windowdata *vm_window)
    {
        struct msg_shmimage untrusted_mx;

        read_struct(g->vchan, untrusted_mx);
        if (!vm_window->is_mapped && !vm_window->is_docked)
            return;
        ...
        do_shm_update(g, vm_window, untrusted_mx.x, untrusted_mx.y,
                  untrusted_mx.width, untrusted_mx.height);
    }
    ```
  - Vulnerable code in `do_shm_update` (`qubes-gui-daemon/gui-daemon/xside.c:2770-2778`):
    ```c
        if (w > 0 && h > 0) {
            if (vm_window->is_docked && g->trayicon_mode != TRAY_BORDER) {
                if (g->trayicon_mode == TRAY_BACKGROUND)
                    fill_tray_bg_and_update(g, vm_window, x, y, w, h);
                else if (g->trayicon_mode == TRAY_TINT)
                    tint_tray_and_update(g, vm_window, x, y, w, h);
                else
                    assert(0 && "Invalid trayicon_mode in do_shm_update");
            } else {
    ```
  - Downstream amplification in `tint_tray_and_update` (`qubes-gui-daemon/gui-daemon/trayicon.c:248-262`):
    ```c
        Pixmap pixmap =
            XCreatePixmap(g->display, vm_window->local_winid,
                    vm_window->image_width,
                    vm_window->image_height,
                    24);
        put_shm_image(g, pixmap, vm_window,
            0, 0,
            vm_window->image_width,
            vm_window->image_height,
            0, 0);
        XImage *image = XGetImage(g->display, pixmap, x, y, w, h,
                0xFFFFFFFF, ZPixmap);
    ```
  - Because `handle_shmimage:3232` allows updates as soon as `vm_window->is_docked == 1` (never embedded or resized by the tray) and `do_shm_update:2771` dispatches to `tint_tray_and_update` without bounding tray-icon dimensions or requiring `is_docked == 2`, every single 28-byte `MSG_SHMIMAGE` forces dom0's shared single-threaded Xorg server to allocate a `vm_window->image_width x vm_window->image_height x 4` Pixmap (up to 384 MiB at `16384x6144`, or 64 MiB at `4096x4096`), copy the entire SHM image into it via `put_shm_image`, synchronously transfer `w * h * 4` bytes over the X11 Unix socket in `XGetImage`, run floating-point `rgb_to_hls`/`hls_to_rgb` on every pixel in dom0 CPU, and transfer `w * h * 4` bytes back via `XPutImage`. Even if a system tray does embed and resize `vm_window->width/height` to `24x24`, `XCreatePixmap` and `put_shm_image` still allocate and copy the full `vm_window->image_width x vm_window->image_height` on every `1x1` `MSG_SHMIMAGE`. Repeating 28-byte `MSG_SHMIMAGE` messages wedges or OOMs dom0's shared Xorg server, disrupting GUI responsiveness for all qubes and dom0.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - `g->trayicon_mode` defaults to `TRAY_TINT` (`xside.c:4945`, `--help` at `xside.c:4595`). No special configuration is needed.
  - Unverified assumption: maximum single-window `image_width x image_height` achievable via `MSG_WINDOW_DUMP` depends on whether dom0's Xen `gntdev` (`IOCTL_GNTDEV_MAP_GRANT_REF`) allows repeating one read-only guest grant ref up to `MAX_GRANT_REFS_COUNT` (`98304` = 384 MiB) or requires distinct grant refs capped by the guest's `gnttab_max_frames` (typically 64 frames = 32,768 refs = 128 MiB, e.g., `8192x4096`, or `4096x4096` = 64 MiB). Even at 64 MiB (16,384 unique pages), amplification exceeds 2,000,000x per 28-byte packet.

- **Decisive verification observation**:
  - Measure dom0/GuiVM Xorg RSS, CPU utilization, and X11 round-trip latency for an unrelated qube while an untrusted test guest sends `MSG_CREATE`, `MSG_DOCK`, `MSG_WINDOW_DUMP` (e.g. `4096x4096` and `16384x6144`), and a burst of 28-byte `MSG_SHMIMAGE` messages; confirm whether Xorg allocates a full `image_width x image_height` pixmap per message and stalls or OOMs dom0 Xorg, and confirm whether `IOCTL_GNTDEV_MAP_GRANT_REF` accepts repeated grant refs.

- **Duplicate check**:
  - **New** (for cross-qube Xorg amplification DoS via `do_shm_update`/`handle_shmimage`/`tint_tray_and_update`). Not in `/srv/lanes/qubeswave/history.tsv`. Tracker advisory `43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md` noted only the missing `NULL` check on `XGetImage()` in `trayicon.c`, not this amplification DoS.

- **Other tree (`r43`) status**:
  - Same vulnerable code in `r43` (exact byte-for-byte match at `qubes-gui-daemon/gui-daemon/xside.c:2517-2524` and `2973-2990`, and identical `trayicon.c`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:do_shm_update` and `qubesidx.py similar r44:handle_shmimage`: top hits are `do_shm_update`, `handle_shmimage`, `process_xevent_expose`, `trayicon.c:tint_tray_and_update` (232-280), `trayicon.c:fill_tray_bg_and_update` (45-129), `xside.h:put_shm_image` (317-347), `handle_mfndump`, `handle_window_dump`. Both `tint_tray_and_update` (`TRAY_TINT`) and `fill_tray_bg_and_update` (`TRAY_BACKGROUND`) exhibit the identical full-`image_width x image_height` `XCreatePixmap` + `put_shm_image` + `XGetImage` + `XPutImage` amplification; `fill_tray_bg_and_update` additionally allocates `data_sz` on heap and creates a `mask` Bitmap per update.
  - `qubesidx.py query --tree r44 "docked tray icon pixmap shm update image allocation without size limit"`: checked top hits `trayicon.c:tint_tray_and_update`, `trayicon.c:fill_tray_bg_and_update`, `xside.h:put_shm_image`, `xside.c:handle_shmimage`, `xside.c:do_shm_update`, `qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch`, and `window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window`. No other repo has this Xorg pixmap amplification pattern.

- **Confidence**: `high` — default `TRAY_TINT` path is unconditionally reachable with zero races, exact code shows full `image_width x image_height` `XCreatePixmap` + full SHM copy + `XGetImage` + per-pixel HLS loop + `XPutImage` per 28-byte `MSG_SHMIMAGE` on shared single-threaded dom0 Xorg.

---

## LEAD Q44-G-0010-02 | qubes-gui-daemon/gui-daemon/xside.c:2841 | Uninitialized 4-byte dom0/GuiVM stack leak in process_xevent_mapnotify

- **Trust boundary and call chain**:
  - `dom0/GuiVM (qubes-guid) -> guest (untrusted AppVM/DispVM)` confidentiality leak (stack memory disclosure across vchan), plus secondary window-mapping state desync on non-docked windows.
  - Call chain (deterministic path):
    1. Untrusted guest sends `MSG_CREATE` (`handle_create`, `xside.c:3249`) and `MSG_DOCK` (`handle_dock`, `xside.c:3919` -> `dock_window`, `xside.c:2980`).
    2. Dom0 system tray embeds the window and sends `_XEMBED` `XEMBED_EMBEDDED_NOTIFY` -> `process_xevent_core` (`xside.c:3137`) -> `process_xevent_xembed` (`xside.c:2948-2952`) calls `XMapWindow(g->display, ev->window)` while leaving `vm_window->is_mapped == 0`.
    3. Local Xorg emits `MapNotify` -> `process_xevent` (`xside.c:3212-3213`, bypassing `ebuf`) -> `process_xevent_core` (`xside.c:3127`) -> `process_xevent_mapnotify` (`xside.c:2816-2853`).
  - Secondary race path (non-docked window): `MSG_MAP` followed rapidly by `MSG_UNMAP` while the window manager maps the window, so `MapNotify` arrives with `vm_window->is_mapped == 0` and `attr.map_state == IsViewable`.

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The guest triggers the `else` branch repeatedly on demand by creating and docking windows (or racing `MSG_MAP`/`MSG_UNMAP`) and reads the returned `MSG_MAP` payload (`struct msg_map_info`) from vchan.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2829-2846`):
    ```c
        if (attr.map_state != IsViewable && !vm_window->is_docked) {
            /* Unmap windows that are not visible on vmside.
             * WM may try to map non-viewable windows ie. when
             * switching desktops.
             */
            (void) XUnmapWindow(g->display, vm_window->local_winid);
            if (g->log_level > 1)
                fprintf(stderr, "WM tried to map 0x%x, revert\n",
                    (int) vm_window->local_winid);
        } else {
            /* Tray windows shall be visible always */
            struct msg_hdr hdr;
            struct msg_map_info map_info;
            map_info.override_redirect = attr.override_redirect;
            hdr.type = MSG_MAP;
            hdr.window = vm_window->remote_winid;
            write_message(g->vchan, hdr, map_info);
    ```
  - `struct msg_map_info` (`qubes-gui-common/include/qubes-gui-protocol.h:186-189`) is `{ uint32_t transient_for; uint32_t override_redirect; }`. `map_info.transient_for` (bytes `0..3`) is never initialized, and `write_message` (`include/txrx.h:32-35`) writes all `sizeof(map_info)` (8) bytes across vchan to the untrusted guest, disclosing 4 bytes of uninitialized dom0/GuiVM `qubes-guid` stack memory per `MapNotify`.
  - Secondary state-machine issue in the same `if/else`: when `vm_window->is_mapped == 0`, `!vm_window->is_docked`, and `attr.map_state == IsViewable`, execution enters the `else` branch commented `/* Tray windows shall be visible always */`, neither unmapping the window nor setting `vm_window->is_mapped = 1`, while line `2823` clears `vm_window->map_request_pending = false`. Under default `xfwm4`, `vm_window->local_frame_winid != 0` still prevents `validate_override_redirect:2294` from flipping `override_redirect` to `1`, but on a non-reparenting WM (`local_frame_winid == 0`) that guard is absent.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Default Qubes OS Xfce panel includes the `systray` plugin, so `MSG_CREATE` + `MSG_DOCK` deterministically enters `process_xevent_mapnotify`'s `else` branch.
  - Whether the 4 uninitialized bytes contain non-zero stack values (e.g., pointer fragments) depends on compiler code generation and prior stack frame contents in the built binary (per tracker advisory `23-MEDIUM`, a fresh build from upstream `main` leaked `0xbcb79b5a` in 5/5 docked maps whereas the Fedora 41 4.3.20 RPM happened to have zero in that slot in 10/10 maps despite emitting no store to offset 0).

- **Decisive verification observation**:
  - Build `qubes-guid` with Clang MemorySanitizer (`-fsanitize=memory`) or inspect `MSG_MAP` payloads received by a guest after `MSG_CREATE` + `MSG_DOCK`: pre-fix MSan reports uninitialized read of `map_info` bytes `0..3` in `write_message`, and non-zero stack bytes appear on the wire depending on stack history; zero-initializing `map_info = {0}` eliminates the MSan error and always sends `transient_for == 0`.

- **Duplicate check**:
  - **Already reported (not yet fixed upstream)** in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md` (H03-03, "A tray icon sends 4 bytes of dom0 stack to the qube"). Not fixed in `r44` or `r43`, and not yet submitted upstream per that advisory.

- **Other tree (`r43`) status**:
  - Same vulnerable code in `r43` (exact byte-for-byte match at `qubes-gui-daemon/gui-daemon/xside.c:2586-2591`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:process_xevent_mapnotify`: inspected `handle_map`, `map_vm_window`, `handle_unmap`, `process_xevent_xembed`, `process_xevent_propertynotify`, `process_xevent_crossing`, `process_xevent_focus`. Also inspected all 14 `write_message`/`real_write_message` call sites in `xside.c` (`1889`, `1912`, `1952`, `1994`, `2054`, `2494`, `2512`, `2529`, `2555`, `2565`, `2845`, `2936`, `2969`, `2975`): all other `write_message` call sites initialize every field of their message structs (e.g., `send_configure:2047` uses `struct msg_configure msg = {0};`).
  - `qubesidx.py query --tree r44 "uninitialized struct stack bytes sent over vchan write_message"`: checked `gui-common/txrx-vchan.c:real_write_message`, `include/txrx.h`, `vchan-socket-proxy.c:vchan_wr`, `libqrexec/txrx-vchan.c:write_vchan_all`, and `vchan/io.c:libvchan_write`; none introduce uninitialized padding in the transport wrappers themselves.

- **Confidence**: `high` — unambiguous C uninitialized local variable transmitted directly across the `dom0/GuiVM -> guest` vchan boundary, confirmed in source and corroborated by prior MSan/bare-metal tracker evidence, and still unfixed in both `r44` and `r43`.

---

## LEAD Q44-G-0010-03 | qubes-gui-daemon/gui-daemon/xside.c:3249 | Unbounded MSG_CREATE window creation exhausts shared dom0/GuiVM Xorg memory

- **Trust boundary and call chain**:
  - `guest (untrusted AppVM/DispVM) -> GuiVM/dom0 (qubes-guid and shared Xorg server)`.
  - Call chain: `main` (`xside.c:5432`) -> `handle_message` (`xside.c:4296-4320`, `case MSG_CREATE`) -> `handle_create` (`xside.c:3249-3307`) -> `mkwindow` (`xside.c:358-461`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The guest controls `untrusted_hdr.window` (any distinct 32-bit `XID` not yet in `g->remote2local`) and the number of 36-byte `MSG_CREATE` messages sent (`sizeof(struct msg_hdr) + sizeof(struct msg_create) = 12 + 24 = 36` bytes).
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:3249-3301`):
    ```c
    static void handle_create(Ghandles * g, XID window)
    {
        struct windowdata *vm_window;
        struct msg_create untrusted_crt;

        vm_window =
            (struct windowdata *) calloc(1, sizeof(struct windowdata));
        if (!vm_window) {
            perror("calloc(vm_window in handle_create)");
            exit(1);
        }
        vm_window->shmseg = QUBES_NO_SHM_SEGMENT;
        read_struct(g->vchan, untrusted_crt);
        /* sanitize start */
        VERIFY((int) untrusted_crt.width >= 0
               && (int) untrusted_crt.height >= 0);
        ...
        vm_window->remote_winid = window;
        if (!list_insert(g->remote2local, window, vm_window)) {
            fprintf(stderr, "list_insert(g->remote2local) failed\n");
            exit(1);
        }
        vm_window->transient_for = NULL;
        vm_window->local_winid = mkwindow(&ghandles, vm_window);
        ...
        if (!list_insert
            (g->wid2windowdata, vm_window->local_winid, vm_window)) {
            fprintf(stderr, "list_insert(g->wid2windowdata failed\n");
            exit(1);
        }
    ```
  - Although `qubes-gui-daemon/gui-daemon/guid.conf:67` documents `# windows_count_limit = 500;`, `xside.c` never parses or enforces any window count cap. Every 36-byte `MSG_CREATE` allocates a `Window` plus 10–13 X11 properties inside dom0's shared Xorg server (`mkwindow:372-453`), including a full copy of `g->icon_data` (`_NET_WM_ICON`) whenever `qubes-guid` is started with a PNG path (`-i /...`). Because Xorg allows up to ~2,097,151 client XIDs (`0x1fffff`) with no per-client byte quota, a compromised qube can send tens or hundreds of thousands of `MSG_CREATE` messages (a few MiB over vchan) to exhaust dom0's shared Xorg memory (and cause O(N^2) CPU scans in `list_lookup`), risking OOM-killing dom0 Xorg and taking down GUI sessions for all qubes.
  - Secondary minor bugs in `handle_create:3268`: `VERIFY((int) untrusted_crt.width >= 0 && (int) untrusted_crt.height >= 0)` allows `0` (causing fatal X11 `BadValue` in `XCreateWindow`, unlike `handle_configure_from_vm:2422`'s `> 0`), and `VERIFY`'s early `return;` on user "Ignore" leaks `vm_window`.

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Reachable by any GUI-enabled qube under default Qubes OS settings without user interaction.
  - Unverified assumptions: (1) whether `qvm-start-daemon` in default Qubes 4.3/4.4 launches `qubes-guid` with an absolute PNG path for `-i` (populating `g->icon_data`, e.g., ~64 KiB per window in Xorg, making 50,000 windows ~3.2 GiB in Xorg) versus an icon theme name (where each window still consumes several KiB in Xorg across 10+ properties and `WindowRec`, requiring more windows to exhaust dom0 RAM); (2) how quickly `list_lookup`'s O(N^2) scan in `qubes-guid` throttles window creation rate vs Xorg memory growth before reaching Xorg's per-client XID cap.

- **Decisive verification observation**:
  - Monitor dom0 Xorg RSS and `qubes-guid` RSS while a test guest sends a stream of distinct-ID `MSG_CREATE` messages (checking default `-i` flags used by `qvm-start-daemon` in dom0); observe whether Xorg memory grows unboundedly past 500 windows into hundreds of MiB / GiB and triggers dom0 memory pressure or OOM before `qubes-guid` stops accepting `MSG_CREATE`.

- **Duplicate check**:
  - **New**. Not found in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **Other tree (`r43`) status**:
  - Same vulnerable code in `r43` (exact byte-for-byte match at `qubes-gui-daemon/gui-daemon/xside.c:2995-3053`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:handle_create`: checked `mkwindow`, `handle_destroy`, `mkghandles`, `handle_map`, `handle_configure_from_vm`, `map_vm_window`, `handle_window_dump`.
  - `qubesidx.py query --tree r44 "unbounded window resource creation list_insert without count limit"`: checked `qubes-gui-daemon/common/list.c:list_insert`, `qubes-core-qubesdb/daemon/db-daemon.c:add_client` (which DOES enforce `count >= MAX_CLIENTS` at lines 99-103), and `qubes-app-linux-split-gpg/src/gpg-common.c:add_fd_to_list` (which DOES enforce `*list_count >= MAX_FDS - 1` at lines 75-77). Unlike those sibling daemons, `qubes-gui-daemon` lacks any window count cap.

- **Confidence**: `medium` — the missing `windows_count_limit` and unbounded Xorg resource allocation per `MSG_CREATE` are 100% present in source, while the practical time-to-OOM in default dom0 depends on the exact `-i` icon argument passed by `qvm-start-daemon` and Xorg per-window memory overhead vs `list_lookup` O(N^2) throughput.

---

## LEAD Q44-G-0010-04 | qubes-gui-daemon/gui-daemon/xside.c:3323 | check_window_references deletes XA_WM_TRANSIENT_FOR on destroyed parent instead of child window

- **Trust boundary and call chain**:
  - `guest (untrusted AppVM/DispVM) -> GuiVM/dom0 (qubes-guid and dom0 Xorg/WM)`.
  - Call chain:
    1. Guest creates windows `A` and `B` (`MSG_CREATE` -> `handle_create`, `xside.c:3249`).
    2. Guest maps window `B` with `transient_for = A` (`MSG_MAP` -> `handle_map`, `xside.c:3855-3862`), setting `B->transient_for = A` and `XSetTransientForHint(g->display, B->local_winid, A->local_winid)`.
    3. Guest destroys window `A` (`MSG_DESTROY` -> `handle_message:4324` -> `handle_destroy:3337` -> `check_window_references:3313-3328`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The guest controls creation, `transient_for` linkage, and destruction order of its windows.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:3313-3328`):
    ```c
    static void check_window_references(Ghandles * g, struct windowdata *vm_window)
    {
        struct genlist *iter;

        list_for_each(iter, g->wid2windowdata) {
            struct windowdata *iter_window = iter->data;
            if (iter_window->transient_for == vm_window) {
                fprintf(stderr, "Window 0x%x is still set as transient_for "
                        "for a 0x%x window, but VM tried to destroy it\n",
                        (int)vm_window->local_winid, (int)iter_window->local_winid);
                XDeleteProperty(g->display, vm_window->local_winid,
                        XA_WM_TRANSIENT_FOR);
                iter_window->transient_for = NULL;
            }
        }
    }
    ```
  - Line `3323` calls `XDeleteProperty` on `vm_window->local_winid` (the parent window `A` that `handle_destroy:3339` is about to destroy with `XDestroyWindow`) instead of `iter_window->local_winid` (the child window `B` on which `XA_WM_TRANSIENT_FOR` was set). It then clears `iter_window->transient_for = NULL`. Consequently: (a) `B->local_winid` keeps a stale `XA_WM_TRANSIENT_FOR` X11 property pointing to the destroyed XID `A->local_winid` in dom0's Xorg/WM, and (b) even if `B` is later unmapped and remapped with `transient_for = 0`, `handle_map:3864` (`if (vm_window->transient_for) XDeleteProperty(...)`) will never delete the stale property because `B->transient_for` is already `NULL`.
  - Note on security limits: `iter_window->transient_for = NULL` prevents any use-after-free in `qubes-guid`, and X11 assigns disjoint client XID ranges per client connection so the dangling XID can never alias a dom0 or other-qube window. Security impact would arise only if a dom0 window manager mishandles a permanently dangling `WM_TRANSIENT_FOR` XID (e.g., stacking/focus anomaly or crash).

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - Deterministically reachable from any GUI qube under default Qubes OS settings.
  - Unverified assumption: whether `xfwm4` or another supported dom0 WM exhibits any crash, focus/stacking bug, or misbehavior when a live window permanently carries a stale `WM_TRANSIENT_FOR` pointing to a destroyed (or later same-client-recycled) XID.

- **Decisive verification observation**:
  - Create windows `A` and `B` from a guest, map `B` with `transient_for = A`, destroy `A`, then inspect `xprop -id <B_local_winid> WM_TRANSIENT_FOR` in dom0 (and re-check after unmapping and remapping `B` with `transient_for = 0`); pre-fix `WM_TRANSIENT_FOR` remains set to `<A_local_winid>`, whereas after changing `vm_window->local_winid` to `iter_window->local_winid` at line 3323 the property is removed.

- **Duplicate check**:
  - **New**. Not found in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **Other tree (`r43`) status**:
  - Same vulnerable code in `r43` (exact byte-for-byte match at `qubes-gui-daemon/gui-daemon/xside.c:3059-3074`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:check_window_references`: checked `handle_destroy`, `check_nonmanaged_window`, `map_vm_window`, `handle_map`, `restack_windows`, `process_xevent_mapnotify`, `handle_unmap`. In `handle_map:3864-3866`, `XDeleteProperty` properly passes `vm_window->local_winid` (the child itself).
  - `qubesidx.py query --tree r44 "transient_for XDeleteProperty cleanup on window destroy"`: checked `check_window_references`, `handle_destroy`, `process_xevent_propertynotify`, `cleanup`, `handle_unmap`; no other repo duplicates `XA_WM_TRANSIENT_FOR` property cleanup.

- **Confidence**: `low` — the bug at `xside.c:3323` is 100% certain, but security impact across the trust boundary is rated low because `iter_window->transient_for` is nulled (no UAF in `qubes-guid`) and X11 client XID spaces cannot collide across qubes/dom0.

---

## LEAD Q44-G-0010-05 | qubes-gui-daemon/gui-daemon/xside.c:3365 | validate_utf8_char allows C1 controls and Unicode Bidi overrides and misparses 0xF4

- **Trust boundary and call chain**:
  - `guest (untrusted AppVM/DispVM) -> GuiVM/dom0 (qubes-guid, dom0 WM titlebars/panels/logs)` (and in sibling repo `qubes-app-linux-split-gpg`: `client AppVM -> VaultVM`).
  - Call chain in `qubes-gui-daemon`: `handle_message` (`xside.c:4349`, `MSG_WMNAME`) -> `handle_wmname` (`xside.c:3489-3490`) -> `sanitize_string_from_vm` (`xside.c:3450-3467`, when `g->allow_utf8_titles != 0`) -> `validate_utf8_char` (`xside.c:3365-3446`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The untrusted guest controls all 127 non-NUL bytes of `struct msg_wmname.data`.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:3383-3445`):
    ```c
        if (*untrusted_c <= 0x7F) {
            return 1;
        } else if (*untrusted_c >= 0xC2 && *untrusted_c <= 0xDF) {
            total_size = 2;
            tails_count = 1;
        } else switch (*untrusted_c) {
            ...
            case 0xE1: case 0xE2: case 0xE3: case 0xE4:
            ...
                total_size = 3;
                tails_count = 2;
                break;
            ...
            case 0xF4:
                untrusted_c++;
                if (*untrusted_c >= 0x80 && *untrusted_c <= 0x8F)
                    tails_count = 2;
                else
                    return 0;
                break;
            default:
                return 0;
        }

        while (tails_count-- > 0) {
            untrusted_c++;
            if (!(*untrusted_c >= 0x80 && *untrusted_c <= 0xBF))
                return 0;
        }
        return total_size;
    ```
  - Two distinct defects:
    1. **Control / Bidi character acceptance**: `sanitize_string_from_vm` is documented to `/* replace non-printable characters with '_' */` and blocks ASCII controls (`0x00..0x1F`, `0x7F`), but for multi-byte UTF-8 (`*untrusted_s >= 0x80`), `validate_utf8_char` checks only RFC 3629 UTF-8 syntax. It permits C1 control characters (`U+0080..U+009F`, encoded `0xC2 0x80..0x9F`, including `U+009B` CSI and `U+0085` NEL), Unicode bidirectional override/embedding/isolate controls (`U+202A..U+202E` such as RLO `U+202E`, `U+2066..U+2069`, `U+200E`/`U+200F`), and line/paragraph separators (`U+2028..U+2029`). When `allow_utf8_titles` is enabled, a guest can place Bidi overrides in `_NET_WM_NAME`/`WM_NAME` to visually reorder window title text (obscuring `[vmname]` prefixes in `prefix_titles` mode or in WMs/taskbars that concatenate qube name and title in one text run) or inject C1 terminal control characters into dom0 tools/logs that inspect window titles. Note that `qubes-guid` already links `-lqubes-pure` (`gui-daemon/Makefile:36`, `#include <qubes/pure.h>` at `xside.c:70`), which provides `qubes_pure_code_point_safe_for_display()` / `qubes_pure_sanitize_string_safe_for_display()` specifically to reject unsafe Unicode control/Bidi code points.
    2. **Missing `total_size = 4;` in `case 0xF4:` (`xside.c:3428-3435`)**: `total_size` stays `0`, so every valid `U+100000..U+10FFFF` character returns `0` and is replaced with `____` (fail-closed functional bug, no security impact).

- **Preconditions under Qubes OS defaults and unverified assumptions**:
  - In `qubes-gui-daemon`, `g->allow_utf8_titles` defaults to `0` (`xside.c:4935`, `guid.conf:53`), so this code path requires the user to opt in via `gui-allow-utf8-titles` (and title-prefix spoofing on Xfce additionally depends on `prefix_titles` or a panel/switcher rendering qube name and title in a single bidirectional run, since `xfwm4` draws `[vmname]` separately from `_QUBES_VMNAME`).
  - However, in the cross-repo sibling `qubes-app-linux-split-gpg/src/gpg-common.c:145-248`, the identical `validate_utf8_char` is called **unconditionally by default** (`sanitize_string_from_vm` has no `allow_utf8` toggle) on untrusted client arguments inside the VaultVM.

- **Decisive verification observation**:
  - With `allow_utf8_titles = true`, send `MSG_WMNAME` containing `U+202E` (`\xE2\x80\xAE`) and `U+009B` (`\xC2\x9B`) and inspect the resulting `_NET_WM_NAME` property on `local_winid` via `xprop` (and check rendered title/taskbar in dom0); pre-fix both sequences pass unmodified while `qubes_pure_code_point_safe_for_display` rejects them. Also send a valid `U+100000` (`\xF4\x80\x80\x80`) sequence and observe it being corrupted to `____` due to missing `total_size = 4`.

- **Duplicate check**:
  - **New** for `qubes-gui-daemon/gui-daemon/xside.c:validate_utf8_char`. Not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` (tracker `36-LOW` covered Qt RichText/Bidi in `qubes-manager`, and `07-LOW` covered other `split-gpg` bugs, not `validate_utf8_char` C1/Bidi/`0xF4`).

- **Other tree (`r43`) status**:
  - Same vulnerable code in `r43` (exact byte-for-byte match at `qubes-gui-daemon/gui-daemon/xside.c:3111-3192`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:validate_utf8_char:3365` and `qubesidx.py query --tree r44 "validate utf8 string sanitization control characters bidi override"`:
    - **CONFIRMED SIBLING VARIANT**: `qubes-app-linux-split-gpg/src/gpg-common.c:145-226` (`validate_utf8_char`, score `0.9575`) is a verbatim copy with BOTH the missing C1/Bidi filtering (enabled by default in `sanitize_string_from_vm:230-248` on untrusted client args!) AND the missing `total_size = 4;` in `case 0xF4:` (`gpg-common.c:209-215`).
    - **ALREADY-FIXED REFERENCE IMPLEMENTATION**: `qubes-linux-utils/qrexec-lib/unicode.c:24-113,310-368` (`validate_utf8_char_and_return_len`, `validate_utf8_char_safe_for_display`, `qubes_pure_sanitize_string_safe_for_display`) fixes both issues using `qubes_pure_code_point_safe_for_display()` and `case 0xF1 ... 0xF4: total_size = 4;`.

- **Confidence**: `low` (for `qubes-gui-daemon` under defaults, because `allow_utf8_titles` is opt-in and `xfwm4` separates `_QUBES_VMNAME`; higher relevance for opt-in `allow_utf8_titles` users and for the default-on sibling copy in `qubes-app-linux-split-gpg/src/gpg-common.c`).
