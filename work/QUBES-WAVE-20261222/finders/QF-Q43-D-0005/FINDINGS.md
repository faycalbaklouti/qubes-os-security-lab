# Security Leads — Chunk `Q43-D-0005`

Target: `qubes-gui-daemon/gui-daemon/xside.c:1787-2685` (`r43`).

---

## LEAD Q43-D-0005-01 | qubes-gui-daemon/gui-daemon/xside.c:2235 | `process_xevent_crossing()` calls `XQueryKeymap()` on unfocused `EnterNotify`, disclosing dom0 and cross-qube keystrokes

- **Trust boundary & call chain:** `guest (untrusted GUI AppVM/DispVM) -> dom0 / GuiVM (and focused higher-trust qubes such as VaultVM)`.
  - Attacker trigger chain: guest sends `MSG_CREATE` (`handle_message` `xside.c:4062` -> `handle_create` `xside.c:2995`), `MSG_MAP` with `override_redirect=1` (`handle_message` `xside.c:4070` -> `handle_map` `xside.c:3582` -> `validate_override_redirect` `xside.c:2006` -> `map_vm_window` `xside.c:1835`), and `MSG_CONFIGURE` (`handle_message` `xside.c:4078` -> `handle_configure_from_vm` `xside.c:2143` -> `moveresize_vm_window` `xside.c:1847`) to place or oscillate a small `override_redirect` window under the mouse pointer.
  - Leakage delivery chain: dom0 Xorg generates `EnterNotify` (`ev->focus == False`) -> `process_xevent()` (`xside.c:2950`, or delayed via `ebuf_release_xevents()` `xside.c:2928` when `events_max_delay > 0`) -> `process_xevent_core()` (`xside.c:2859-2862`) -> `process_xevent_crossing()` (`xside.c:2229-2259`) -> `XQueryKeymap(g->display, keys)` (`xside.c:2237`) -> `write_message(g->vchan, hdr, keys)` (`xside.c:2240`, `MSG_KEYMAP_NOTIFY`).

- **Attacker control, vulnerable code, and failure mode:**
  - Under Qubes OS defaults, `override_redirect` windows are permitted up to 90% of the work area (`disable_override_redirect = 0`, `override_redirect_protection = 1`). An untrusted qube controls the creation, mapping, unmapping, and screen coordinates of its `override_redirect` windows.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2229-2259`):
    ```c
    static void process_xevent_crossing(Ghandles * g, const XCrossingEvent * ev)
    {
        struct msg_hdr hdr;
        struct msg_crossing k;
        CHECK_NONMANAGED_WINDOW(g, ev->window);

        if (ev->type == EnterNotify) {
            char keys[32];
            XQueryKeymap(g->display, keys);
            hdr.type = MSG_KEYMAP_NOTIFY;
            hdr.window = 0;
            write_message(g->vchan, hdr, keys);
        }
        ...
        hdr.type = MSG_CROSSING;
        hdr.window = vm_window->remote_winid;
        k.type = ev->type;
        k.x = ev->x;
        k.y = ev->y;
        k.state = ev->state;
        k.mode = ev->mode;
        k.detail = ev->detail;
        k.focus = ev->focus;
        write_message(g->vchan, hdr, k);
    }
    ```
  - When a window is mapped, raised, or moved underneath a stationary mouse cursor in X11, Xorg delivers `EnterNotify` (`mode = NotifyNormal`, `focus = False`) to that window without changing X11 keyboard focus. `process_xevent_crossing()` does not check `ev->focus`, `ev->mode`, or whether the qube owns keyboard focus before calling `XQueryKeymap()`. Xorg's `XQueryKeymap` returns the live global 256-bit state of all physically depressed keys on the X server (except when another client holds an active `XGrabKeyboard`). The untrusted qube can therefore poll keycodes typed into a focused dom0 terminal, VaultVM, password manager, or browser while never taking keyboard focus; a 1x1 `override_redirect` window oscillated under the pointer hotspot is occluded by the cursor sprite itself. `MSG_CROSSING` also leaks `ev->state` (modifier bits) on unfocused crossings.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS 4.3 Xfce/Xorg session (`gui-override-redirect` unset/allowed, default `disable_override_redirect = 0`).
  - Target window (dom0 terminal, VaultVM app, qrexec/application window) does not hold an active X11 `XGrabKeyboard` (normal terminals, browsers, and password managers without grab do not grab the keyboard; screen lockers like `xfce4-screensaver` do grab the keyboard, during which Xorg zeroes `XQueryKeymap`).
  - Does not require root inside the guest if an ordinary X11 client inside the qube can map/move `override_redirect` windows via `qubes-gui-agent` (or directly via raw vchan if guest root).
  - Unverified in this source-only session: exact achievable polling rate vs typing speed without triggering noticeable cursor flicker, and behavior under Wayland/4.4 GuiVM (not in this chunk).

- **Decisive verification observation:**
  - Focus a dom0 window or a separate victim qube window (`vault`) and hold/press distinct physical keys while keyboard focus stays strictly on that target window (`XGetInputFocus` unchanged, `EnterNotify.focus == 0`, zero `FocusIn` or `MSG_KEYPRESS` sent to the attacker qube). Have an unfocused background attacker qube map or shift a small `override_redirect=1` window across the pointer coordinates. Verify that the attacker qube's vchan stream receives `MSG_KEYMAP_NOTIFY` packets whose 256-bit keymap contains the exact set bits for the keycodes pressed in dom0 or `vault` (and returns all zeros / no leak after patching `qubes-guid` to stop polling global `XQueryKeymap` on unfocused crossing events).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Not reported upstream and no QSB exists** in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/qubes-secpack/`.
  - **Previously recorded internally (unverified / unsubmitted):** matches `GUID-01` in `/srv/lanes/qubeswave/ref/tracker/work/EXP-INPUT-DIV-GUID-20261218/SUMMARY.md`, listed as unverified by a second model family in `/srv/lanes/qubeswave/ref/tracker/docs/audits/input-diversion-2026-12-18.md`. Still unfixed in both `r43` and `r44`.

- **`r44` tree check:**
  - **Same vulnerable code present in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:2483-2513` (`XQueryKeymap` at line `2491`).

- **Cross-repo variant check (`qubesidx.py` & tree grep):**
  - `qubesidx.py similar r43:process_xevent_crossing` top hits checked:
    1. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_xembed` (`2689-2724`, score `0.8299`) — **confirmed out-of-chunk sibling variant**: calls `XQueryKeymap(g->display, keys)` at `xside.c:2712` (`r44`: `2966`) on `XEMBED_FOCUS_IN`.
    2. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_focus` (`2281-2312`, score `0.8023`) — **confirmed in-chunk sibling variant** (see `LEAD Q43-D-0005-02`).
    3. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_keypress` (`1683-1701`, score `0.7919`), `process_xevent_motion` (`2263-2277`), `process_xevent_button` (`1725-1752`) — checked; do not call `XQueryKeymap`.
  - `qubesidx.py query "XQueryKeymap global keyboard state keymap notify leak unfocused window"` top hits checked: `xside.c:process_xevent_focus` (`0.7234`), `process_xevent_keypress`, `process_xevent_mapnotify`, `process_xevent_propertynotify`, `process_xevent_xembed`, `process_xevent_crossing`, `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:FocusStealingHelper._window_state_event` (`0.5915`, checked: unrelated GTK focus helper).
  - Full-tree grep for `XQueryKeymap` across `r43` and `r44` confirms only these 3 sites exist across all indexed repos (`xside.c:2237, 2298, 2712` in `r43`; `2491, 2552, 2966` in `r44`).

- **Confidence:** **high** — unconditional `XQueryKeymap()` call on unfocused `EnterNotify` is directly visible in source (`xside.c:2235-2241`), relies only on standard X11 crossing semantics and default Qubes `override_redirect` settings, and matches prior bare-metal reproduction notes in `EXP-INPUT-DIV-GUID-20261218`.

---

## LEAD Q43-D-0005-02 | qubes-gui-daemon/gui-daemon/xside.c:2297 | `process_xevent_focus()` calls live `XQueryKeymap()` on `FocusIn` without filtering `NotifyPointer` or queued `ebuf` delay

- **Trust boundary & call chain:** `guest (untrusted GUI AppVM/DispVM) -> dom0 / GuiVM (and higher-trust qubes)`.
  - Call chain: dom0 Xorg delivers `FocusIn` (`ev->mode == NotifyNormal` or `NotifyWhileGrabbed`) -> `process_xevent()` (`xside.c:2950`; when `g->ebuf_max_delay > 0`, queued by `ebuf_queue_xevent()` `xside.c:2800` and later dispatched by `ebuf_release_xevents()` `xside.c:2928`) -> `process_xevent_core()` (`xside.c:2864-2867`) -> `process_xevent_focus()` (`xside.c:2281-2312`) -> `XQueryKeymap(g->display, keys)` (`xside.c:2298`) -> `write_message(g->vchan, hdr, keys)` (`xside.c:2301`).

- **Attacker control, vulnerable code, and failure mode:**
  - Under Qubes OS default Xfce configuration (focus-stealing prevention disabled by default), an untrusted qube can trigger `FocusIn` on demand by mapping a new normal window; under `PointerRoot` focus states, moving/mapping a window under the pointer also generates `FocusIn` with `ev->detail == NotifyPointer`. Additionally, when `events_max_delay > 0` (the optional `ebuf` anti-fingerprinting event buffer), `FocusIn` is deferred before `process_xevent_focus()` executes.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2295-2311`):
    ```c
        if (ev->mode != NotifyNormal && ev->mode != NotifyWhileGrabbed)
            return;

        if (ev->type == FocusIn) {
            char keys[32];
            XQueryKeymap(g->display, keys);
            hdr.type = MSG_KEYMAP_NOTIFY;
            hdr.window = 0;
            write_message(g->vchan, hdr, keys);
        }
        hdr.type = MSG_FOCUS;
        hdr.window = vm_window->remote_winid;
        k.type = ev->type;
        /* override NotifyWhileGrabbed with NotifyNormal b/c VM shouldn't care
         * about window manager details during focus switching
         */
        k.mode = NotifyNormal;
        k.detail = ev->detail;
        write_message(g->vchan, hdr, k);
    ```
  - Calling `XQueryKeymap()` queries the global physical keyboard bitmap at execution time instead of reporting only key states that were legitimately delivered to this qube:
    1. Any key physically pressed while dom0 or another qube held focus and still held at the moment `FocusIn` arrives is leaked in `MSG_KEYMAP_NOTIFY`.
    2. `ev->detail == NotifyPointer` is not excluded (if focus is on root/ancestor or `PointerRoot`, pointer entry triggers `FocusIn` + `XQueryKeymap`).
    3. When `events_max_delay > 0`, `XQueryKeymap()` runs at `ebuf_release_xevents()` dequeue time rather than event arrival time, so a delayed `FocusIn` polls keys typed into dom0 or another qube after focus has already moved away from the untrusted VM.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default `events_max_delay == 0`: leaking keys during `FocusIn` requires focus transfer to the untrusted VM (which is visible if triggered by mapping a new managed window, or occurs naturally on user focus switches) or `PointerRoot` focus for `NotifyPointer`.
  - Non-default `events_max_delay > 0` (`ebuf` enabled): allows post-focus-loss live keymap polling at dequeue time.
  - Unverified in this source-only session: whether `xfwm4` ever leaves X11 focus in `PointerRoot` during normal desktop states (e.g., WM restart or empty workspace).

- **Decisive verification observation:**
  - Two checks: (1) With `events_max_delay > 0`, give focus briefly to an attacker qube window, immediately return focus to a dom0/victim window, press keys in dom0/victim before the `ebuf` timer fires, and verify whether the attacker qube receives `MSG_KEYMAP_NOTIFY` containing those dom0/victim keycodes when `FocusIn` is dequeued. (2) With default `events_max_delay == 0`, hold a key in a focused dom0/victim window as focus switches to the attacker qube and observe the held pre-focus keycode appearing in `MSG_KEYMAP_NOTIFY` despite no `MSG_KEYPRESS` being sent for it.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Not reported upstream and no QSB exists.**
  - **Previously recorded internally as part of unverified `GUID-01`** (`ref/tracker/work/EXP-INPUT-DIV-GUID-20261218/SUMMARY.md` and `ref/tracker/docs/audits/input-diversion-2026-12-18.md`). Unfixed in both `r43` and `r44`.

- **`r44` tree check:**
  - **Same vulnerable code present in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:2535-2566` (`XQueryKeymap` at line `2552`).

- **Cross-repo variant check (`qubesidx.py` & tree grep):**
  - `qubesidx.py similar r43:process_xevent_focus` top hits checked:
    1. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_xembed` (`2689-2724`, score `0.8424`) — **confirmed sibling** (`XQueryKeymap` at `2712`, `r44`: `2966`).
    2. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_crossing` (`2229-2259`, score `0.8023`) — **confirmed sibling** (`LEAD Q43-D-0005-01`).
    3. `qubes-gui-daemon/gui-daemon/xside.c:process_xevent_keypress` (`1683-1701`, score `0.8131`), `process_xevent_button` (`1725-1752`, score `0.7874`) — checked; do not call `XQueryKeymap`.
  - `qubesidx.py query "XQueryKeymap global keyboard state keymap notify leak unfocused window"` top hits checked (same query as Lead 01; full-tree grep confirms no other `XQueryKeymap` sites in `r43` or `r44`).

- **Confidence:** **medium** — the unfiltered `XQueryKeymap()` call and delayed `ebuf` dequeue timing are clear in source (`xside.c:2297-2302, 2937, 2954-2967`), while standalone exploitability under default `events_max_delay == 0` is narrower than `LEAD Q43-D-0005-01` because it requires a `FocusIn` transition rather than silent pointer crossing.

---

## LEAD Q43-D-0005-03 | qubes-gui-daemon/gui-daemon/xside.c:1863 | `moveresize_vm_window()` subtracts stale `_NET_FRAME_EXTENTS` on `override_redirect` windows (panel overlap, colored-border clipping, and unclamped `vm_window->x` abort)

- **Trust boundary & call chain:** `guest (untrusted GUI AppVM/DispVM) -> dom0 / GuiVM (UI spoofing / window border & panel isolation)`.
  - Call chain:
    1. Guest creates a window (`MSG_CREATE`), maps it normally (`MSG_MAP` with `override_redirect=0`, so `xfwm4` frames it and attaches `_NET_FRAME_EXTENTS = [L, R, T, B]`), then withdraws it (`MSG_UNMAP` -> `handle_unmap` `xside.c:3644` -> `XWithdrawWindow` `xside.c:3657`, causing `xfwm4` to unframe it and clear `local_frame_winid = 0` while leaving `_NET_FRAME_EXTENTS` on `local_winid`).
    2. Guest remaps the same window with `override_redirect=1` (`handle_message` `xside.c:4070` -> `handle_map` `xside.c:3582` -> `validate_override_redirect` `xside.c:2006` -> `force_on_screen` `xside.c:1910` -> `moveresize_vm_window` `xside.c:1847`) or configures it (`handle_message` `xside.c:4078` -> `handle_configure_from_vm` `xside.c:2143` -> `force_on_screen` `xside.c:2216` -> `moveresize_vm_window` `xside.c:2222`).
    3. Subsequent `ConfigureNotify` enters `process_xevent_configure()` (`xside.c:2075-2128`), which calls `force_on_screen()` (`2121`) and `moveresize_vm_window()` (`2128`) again, re-subtracting the same stale extents.
    4. Secondary self-DoS chain: with off-screen `x = -MAX_WINDOW_WIDTH` (`-16384`), `process_xevent_configure()` (`2116`) stores `vm_window->x = -16384 - L < -MAX_WINDOW_WIDTH`, and `MSG_SHMIMAGE` (`handle_shmimage` `xside.c:2988` -> `do_shm_update` `xside.c:2341`) aborts `qubes-guid` at `assert(vm_window->x >= -MAX_WINDOW_WIDTH)`.

- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted qube controls window lifecycle transitions (`MSG_MAP(OR=0)` -> `MSG_UNMAP` -> `MSG_MAP(OR=1)`) and target coordinates (`MSG_CONFIGURE`), while `xfwm4`'s `clientUnframe()` does not delete `_NET_FRAME_EXTENTS` when withdrawing a window.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1860-1876`):
    ```c
        if (!vm_window->is_docked) {
            /* we have window content coordinates, but XMoveResizeWindow requires
             * left top *border* pixel coordinates (if any border is present). */
            ret = XGetWindowProperty(g->display, vm_window->local_winid,
                    g->frame_extents, 0, desktop_coordinates_size,
                    False, XA_CARDINAL, &act_type, &act_fmt, &nitems, &bytesleft,
                    (unsigned char**)&frame_extents);
            if (ret == Success && nitems == desktop_coordinates_size) {
                x = vm_window->x - frame_extents[0];
                y = vm_window->y - frame_extents[2];
                XFree(frame_extents);
            } else {
                /* assume no border */
                x = vm_window->x;
                y = vm_window->y;
            }
        }
    ```
  - Because `moveresize_vm_window()` does not guard the `_NET_FRAME_EXTENTS` lookup with `!vm_window->override_redirect && vm_window->local_frame_winid != 0`, it subtracts the stale left (`frame_extents[0]`, typically 2–4 px) and top (`frame_extents[2]`, typically 24–28 px) WM frame dimensions from an unframed `override_redirect` window AFTER `force_on_screen()` clamped it to `(work_x, work_y)`.
  - On default Xfce (top panel `work_y = 28..31`), the popup is placed at `(-L, work_y - T)`, overlapping the dom0 top panel (defeating `force_on_screen`'s work-area boundary) and clipping its 2px left colored border off-screen (on configurations with `work_y == 0` / bottom panel, both left and top 2px colored borders are clipped off-screen). Because `process_xevent_configure()` uses the same `moveresize_vm_window()` helper to pull the window back on screen, the window stays stuck at the shifted coordinates.
  - In addition, `moveresize_vm_window()` omits `act_fmt == 32 && act_type == XA_CARDINAL` validation and leaks `frame_extents` if `ret == Success && nitems != 4 && frame_extents != NULL` (WM-owned property).
  - Separately, for an off-screen popup at `x = -16384, w = 100`, `force_on_screen()` allows the off-screen exception (`x < 0 && x + w <= 0`), `moveresize_vm_window()` places it at `-16384 - L`, `process_xevent_configure()` stores unclamped `vm_window->x = -16384 - L`, and `do_shm_update:2341` hits `assert(vm_window->x >= -MAX_WINDOW_WIDTH)` (aborting only the attacker's own per-VM `qubes-guid`, i.e., self-DoS rather than cross-qube DoS).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS 4.3 Xfce (`xfwm4`) with `override_redirect` enabled (default).
  - Guest must first map a window as a normal framed window and withdraw it (`MSG_UNMAP`) so `xfwm4` leaves `_NET_FRAME_EXTENTS` on `local_winid`, then reuse that same `remote_winid` with `MSG_MAP(override_redirect=1)` (requires guest control over vchan / custom GUI agent or X11 client reusing an unmapped window ID with `CWOverrideRedirect`).
  - Note on severity: on default top-panel Xfce, 3 of the 4 colored border sides remain visible (`ADV:23` rated this LOW-MEDIUM / outside QSB bar); bottom-panel (`work_y == 0`) hiding 2 of 4 sides is inferred from source and not live-tested here.

- **Decisive verification observation:**
  - Have a test qube create a window, map it with `override_redirect=0` (confirming `xfwm4` sets `_NET_FRAME_EXTENTS = [L, R, T, B]` on `local_winid`), send `MSG_UNMAP` and wait for unframing (`local_frame_winid == 0`), then send `MSG_MAP(override_redirect=1)` and `MSG_CONFIGURE` at `(0, 0)` (or `(work_x, work_y)`). Inspect actual X11 geometry of `local_winid` in dom0: pre-fix it lands at `(work_x - L, work_y - T)` overlapping the top panel and clipping the left 2px colored border off-screen, whereas post-fix (guarding `_NET_FRAME_EXTENTS` on `!vm_window->override_redirect && vm_window->local_frame_winid != 0`) it stays at `(work_x, work_y)` with all 4 border sides visible. Also confirm that configuring the reused window at `x = -16384, w = 100` followed by `MSG_SHMIMAGE` no longer triggers `do_shm_update:2341` `SIGABRT`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Already documented internally (not sent upstream, still unfixed):** matches `ADV:23` (`H03-02`) in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`. No QSB or upstream PR fixes it (QSB-132 / `qubes-gui-daemon#193` fixed the minimized-window state confusion but did not add the `!override_redirect` guard in `moveresize_vm_window()`). The chained `process_xevent_configure` -> `do_shm_update:2341` `assert()` self-DoS is an additional consequence not listed in `ADV:23`.

- **`r44` tree check:**
  - **Same vulnerable code present in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:2101-2159` (`XGetWindowProperty(..., g->frame_extents, ...)` at lines `2117-2124`).

- **Cross-repo variant check (`qubesidx.py` & tree grep):**
  - `qubesidx.py similar r43:moveresize_vm_window` top hits checked: `map_vm_window` (`1835-1842`), `handle_configure_from_vm` (`2143-2224`), `fix_docked_xy` (`1806-1829`), `process_xevent_configure` (`2075-2139`), `handle_map` (`3582-3640`), `force_on_screen` (`1910-2004`). None of the others read `_NET_FRAME_EXTENTS`; `process_xevent_configure` propagates the shifted coordinate into `vm_window->x/y` without clamping.
  - `qubesidx.py query "XGetWindowProperty _NET_FRAME_EXTENTS override_redirect border offset moveresize"` top hits checked: `moveresize_vm_window`, `force_on_screen`, `fix_docked_xy`, `do_shm_update`, `validate_override_redirect`, `update_work_area` (`473-583`, checked: properly validates `act_fmt == 32 && act_type == XA_CARDINAL` and frees `scratch`).
  - Full-tree grep for `_NET_FRAME_EXTENTS` across `r43` and `r44` confirms `moveresize_vm_window` is the sole consumer.

- **Confidence:** **high** — missing `!vm_window->override_redirect` guard is directly evident in source (`xside.c:1860-1870`), confirmed unfixed in `r43` and `r44`, and previously reproduced under Xvfb in `ADV:23`.

---

## LEAD Q43-D-0005-04 | qubes-gui-daemon/gui-daemon/xside.c:2587 | `process_xevent_mapnotify()` sends uninitialized `map_info.transient_for` (4 bytes of dom0 stack) to untrusted qube

- **Trust boundary & call chain:** `dom0 / GuiVM -> guest (untrusted GUI AppVM/DispVM)` (cross-boundary memory disclosure of 4 uninitialized dom0 stack bytes per docked `MapNotify`).
  - Call chain:
    1. Guest sends `MSG_CREATE` (`handle_create` `xside.c:2995`, leaving `vm_window->is_mapped = 0`) followed by `MSG_DOCK` (`handle_message` `xside.c:4100` -> `handle_dock` `xside.c:3665` -> `dock_window` `xside.c:2726`, setting `vm_window->is_docked = 1`).
    2. Dom0 Xfce panel `systray` embeds the window and sends `_XEMBED` `XEMBED_EMBEDDED_NOTIFY` -> `process_xevent_xembed()` (`xside.c:2694-2698`) calls `XMapWindow(g->display, ev->window)` while `vm_window->is_mapped == 0`.
    3. Dom0 Xorg delivers `MapNotify` -> `process_xevent()` (`xside.c:2958`) -> `process_xevent_core()` (`xside.c:2873`) -> `process_xevent_mapnotify()` (`xside.c:2562-2599`) -> `write_message(g->vchan, hdr, map_info)` (`xside.c:2591`).

- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted GUI qube can trigger the `else` branch of `process_xevent_mapnotify()` repeatedly by creating and docking tray-icon windows via `MSG_CREATE` + `MSG_DOCK` (or via a late `MapNotify` on a non-docked window that is still `IsViewable` right after `MSG_UNMAP` clears `is_mapped`).
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2585-2591`):
    ```c
        } else {
            /* Tray windows shall be visible always */
            struct msg_hdr hdr;
            struct msg_map_info map_info;
            map_info.override_redirect = attr.override_redirect;
            hdr.type = MSG_MAP;
            hdr.window = vm_window->remote_winid;
            write_message(g->vchan, hdr, map_info);
    ```
  - `struct msg_map_info` (`qubes-gui-common/include/qubes-gui-protocol.h:169-172`) is `{ uint32_t transient_for; uint32_t override_redirect; }` (8 bytes). Because `map_info` is an uninitialized stack variable and only `map_info.override_redirect` is assigned, bytes `0..3` (`map_info.transient_for`) contain 4 uninitialized bytes from `qubes-guid`'s dom0 stack frame, which `write_message` (`include/txrx.h:32-35`) sends verbatim to the untrusted VM over vchan.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS 4.3 Xfce desktop includes `systray` in `xfce4-panel`, so `MSG_DOCK` reaches `process_xevent_xembed` -> `process_xevent_mapnotify` by default.
  - Whether the 4 leaked stack bytes contain non-zero residue vs zero depends on compiler codegen/optimization and prior stack frame contents (per `ADV:23`, an upstream `main` build leaked non-zero bytes in 5/5 runs and Clang MSan deterministically flags the uninitialized read, whereas the shipped `4.3.20` RPM binary happened to have `0` in that stack slot across 10 runs despite the same unwritten slot).

- **Decisive verification observation:**
  - Build `qubes-guid` with Clang MemorySanitizer (`-fsanitize=memory`) or inspect the raw 8-byte `MSG_MAP` payload received by a guest over vchan after sending `MSG_CREATE` + `MSG_DOCK` on a system with a running XEMBED system tray. Pre-fix, MSan reports an uninitialized read of `map_info` offset `0..3` at `xside.c:2591` (and depending on prior stack contents, non-zero stack bytes appear in `transient_for`); post-fix (`struct msg_map_info map_info = {0};`), MSan passes and `transient_for` is deterministically `0`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Already documented internally (not sent upstream, still unfixed):** matches `ADV:23` (`H03-03`) in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`. No QSB or upstream PR has landed to fix it.

- **`r44` tree check:**
  - **Same vulnerable code present in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:2839-2845` (`struct msg_map_info map_info;` at line `2841`).

- **Cross-repo variant check (`qubesidx.py` & tree grep):**
  - `qubesidx.py similar r43:process_xevent_mapnotify` top hits checked: `handle_map` (`3582-3640`), `map_vm_window` (`1835-1842`), `handle_unmap` (`3644-3660`), `process_xevent_xembed` (`2689-2724`), `process_xevent_propertynotify` (`2616-2685`), `process_xevent_crossing` (`2229-2259`), `process_xevent_focus` (`2281-2312`).
  - `qubesidx.py query "uninitialized struct stack bytes sent over vchan write_message msg_map_info"` top hits checked: `gui-common/txrx-vchan.c:real_write_message`, `include/txrx.h`, `qubes-core-qubesdb/daemon/db-cmds.c:handle_vchan_data`, `qubes-core-qrexec/libqrexec/remote.c:send_exit_code`.
  - Audited all 13 `write_message(` call sites in `qubes-gui-daemon/gui-daemon/xside.c` (`1698, 1740, 1800, 2240, 2258, 2275, 2301, 2311, 2591, 2682, 2715, 2721` plus `real_write_message` at `1658`): every other `write_message` site initializes all struct fields (and all protocol structs have no internal padding); line `2591` is the sole uninitialized vchan write in `xside.c`.

- **Confidence:** **high** — indisputable C undefined behavior / uninitialized stack variable transmission visible directly at `xside.c:2587-2591` (`r44:2841-2845`), though real-world security severity is low (4 bytes of stack residue without a memory corruption primitive).
