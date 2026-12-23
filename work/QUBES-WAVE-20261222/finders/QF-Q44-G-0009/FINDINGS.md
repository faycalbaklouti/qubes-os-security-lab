# Findings: Q44-G-0009 (`qubes-gui-daemon/gui-daemon/xside.c:1766-2566`)

## LEAD Q44-G-0009-01 | qubes-gui-daemon/gui-daemon/xside.c:2489 | Unfiltered XQueryKeymap() sent via MSG_KEYMAP_NOTIFY on unfocused EnterNotify leaks dom0 and cross-qube keystrokes

- **Trust boundary & call chain**:
  - Boundary: `guest (untrusted GUI AppVM/DispVM) -> GuiVM / dom0` (confidentiality break: cross-qube and dom0 keystroke readout).
  - Call chain: local X11 `EnterNotify` -> `process_xevent()` (`qubes-gui-daemon/gui-daemon/xside.c:3204-3222`, optionally deferred via `ebuf_queue_xevent()` `3216` -> `ebuf_release_xevents()` `3191`) -> `process_xevent_core()` (`xside.c:3114-3116`) -> `process_xevent_crossing()` (`xside.c:2483-2513`).
  - Attacker-controlled window triggers: VM `MSG_MAP` -> `handle_message()` (`4328`) -> `handle_map()` (`3836-3894`, `map_vm_window()` `3881`, `XRaiseWindow()` `3890`) and VM `MSG_CONFIGURE` -> `handle_message()` (`4336`) -> `handle_configure_from_vm()` (`2397-2478`) -> `moveresize_vm_window()` (`2476`).
- **Attacker control, vulnerable code, and failure mode**:
  - The untrusted VM controls window creation, mapping, `override_redirect=1` popup placement/sizing (including tiny windows down to `1x1` or windows up to 90% of work area), and repositioning via `MSG_CONFIGURE`. Mapping or shifting an `override_redirect=1` window (or having the pointer cross any unfocused normal window) generates a local X11 `EnterNotify` event with `ev->focus == False`, even while `dom0` or a higher-trust qube (`vault`) retains X11 keyboard focus.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2483-2495`):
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
    ```
  - On every `EnterNotify`, `process_xevent_crossing()` unconditionally calls `XQueryKeymap(g->display, keys)` on the dom0/GuiVM X server and writes all 32 bytes (256-bit bitmap of every physically depressed key on the X server) to `g->vchan` as `MSG_KEYMAP_NOTIFY`, without checking `ev->focus` and without masking bits to keys previously delivered to this qube. By repeatedly moving a small `override_redirect=1` window onto and off the pointer position via `MSG_CONFIGURE`, an unfocused untrusted qube can continuously sample the live physical keyboard state while the user types into `dom0` or `vault`. When opt-in `events_max_delay > 0` (`ebuf_max_delay`) is set, `EnterNotify` is delayed in `ebuf` (`3208-3217`) and `XQueryKeymap()` executes at dequeue time, sampling keys pressed *after* the pointer has already left the untrusted window.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Applies under Qubes OS defaults (stock `qubes-gui-daemon` in dom0/GuiVM with X11/Xorg and default `override_redirect` enabled). No special privileges or user interaction beyond typing while the untrusted GUI qube is running are required; the pointer only needs to lie within the work area where an `override_redirect=1` window can be placed (below any active `xfce4-screensaver` lock screen if restacked properly).
  - Unverified in this source-only pass: exact polling throughput and whether any XACE/SECURITY policy restricts `ProcQueryKeymap` in Qubes Xorg (standard Xorg returns full keymap to all local X clients including `qubes-guid`).
- **Decisive verification observation**:
  - Keep X11 keyboard focus on a dom0 or separate victim-qube window while holding a known alphanumeric key (no `FocusIn` or `MSG_KEYPRESS` sent to the observer qube). Trigger an `EnterNotify` on the unfocused observer qube's window (either by moving the pointer into an unfocused normal window or by mapping/shifting a small `override_redirect=1` popup onto the stationary pointer via `MSG_MAP`/`MSG_CONFIGURE`). Observe the raw vchan stream received by the observer qube: before a fix, `MSG_KEYMAP_NOTIFY` immediately precedes `MSG_CROSSING` (`EnterNotify`, `focus=0`) with the exact held keycode bit set in the 32-byte payload; after a fix (masking to keys sent to that qube or skipping `XQueryKeymap` when unfocused / no keys held for this qube), the victim keycode bit must remain 0.
- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - **Already reported in internal tracker (unfixed upstream, no public advisory/PR yet)**: matches `GUID-01` / `EXP-INPUT-DIV-XORG-X11-01` in `/srv/lanes/qubeswave/ref/tracker/docs/audits/input-diversion-2026-12-18.md` (and `work/EXP-INPUT-DIV-GUID-20261218/SUMMARY.md`), where cross-family verification was blocked by provider filters and no upstream fix or PR exists yet. Not in `history.tsv` as a QSB or PR.
- **Comparison with `r43`**:
  - **Present in `r43`**: identical code at `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:2229-2241`.
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:process_xevent_crossing` top hits: `process_xevent_xembed` (`xside.c:2943-2978`, score `0.8299`), `process_xevent_focus` (`xside.c:2535-2566`, score `0.8023`), `process_xevent_keypress` (`1937-1955`), `process_xevent_core` (`3092-3179`), `process_xevent_motion` (`2517-2531`), `process_xevent` (`3204-3222`), `process_xevent_mapnotify` (`2816-2853`).
  - `qubesidx.py query --tree r44 'XQueryKeymap MSG_KEYMAP_NOTIFY'` top hits: `process_xevent_keypress`, `process_xevent_focus`, `process_xevent_mapnotify`, `process_xevent_crossing`, `process_xevent_xembed`, `process_xevent_propertynotify`, `process_xevent_button`, `process_xevent_motion`.
  - Checked variants across entire `r44` tree (`grep XQueryKeymap`): exactly three sites exist, all in `qubes-gui-daemon/gui-daemon/xside.c`: `process_xevent_crossing` (`2491`, this lead), `process_xevent_focus` (`2552`, `LEAD Q44-G-0009-02`), and sibling `process_xevent_xembed` (`2966`, outside this chunk; sends unfiltered `XQueryKeymap()` on `XEMBED_FOCUS_IN`). No other repo in `r44` calls `XQueryKeymap`.
- **Confidence**: `high` — direct, unambiguous unconditional `XQueryKeymap()` transmission on unfocused `EnterNotify` visible in source with no guard or bitmasking, affecting default Qubes OS installations.

---

## LEAD Q44-G-0009-02 | qubes-gui-daemon/gui-daemon/xside.c:2550 | Unfiltered XQueryKeymap() sent via MSG_KEYMAP_NOTIFY on FocusIn leaks held cross-qube keys and post-FocusOut keys under ebuf

- **Trust boundary & call chain**:
  - Boundary: `guest (untrusted GUI AppVM/DispVM) -> GuiVM / dom0` (confidentiality break: cross-qube and dom0 keystroke state leak).
  - Call chain: local X11 `FocusIn` -> `process_xevent()` (`qubes-gui-daemon/gui-daemon/xside.c:3204-3222`, queued in `ebuf` at `3216` when `g->ebuf_max_delay > 0` -> `ebuf_release_xevents()` `3191`) -> `process_xevent_core()` (`xside.c:3119-3121`) -> `process_xevent_focus()` (`xside.c:2535-2566`).
- **Attacker control, vulnerable code, and failure mode**:
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2547-2556`):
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
    ```
  - Two distinct leaks occur from this call:
    1. **Focus-entry carryover (default config)**: When focus transfers from `dom0` or a higher-trust qube (`vault`) to an untrusted qube (including when the untrusted qube maps a new normal window under default Xfce focus-on-map behavior, or when the user switches windows), any physical key pressed in the prior window and still depressed at the moment `FocusIn` is processed is leaked in the 32-byte `MSG_KEYMAP_NOTIFY` bitmap, even though `KeyPress` was delivered only to the prior domain.
    2. **Deferred live keymap sampling under `ebuf` (`events_max_delay > 0`)**: `process_xevent()` (`3208-3217`) delays `FocusIn` in `ebuf_head`, but `XQueryKeymap()` is invoked inside `process_xevent_focus()` at dequeue time (`ebuf_release_xevents()` `3191`), not at event arrival. If focus has already moved away from the untrusted qube back to `dom0` or `vault` before the delayed `FocusIn` is released, `XQueryKeymap()` samples live keys being typed into `dom0`/`vault` after focus left the untrusted qube.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Carryover leak requires only a focus transition to the untrusted qube while a key pressed in dom0/another qube is still held (under default Xfce settings, mapping a new normal window from the untrusted qube transfers focus unless opt-in focus-stealing prevention is enabled and working).
  - Deferred post-`FocusOut` sampling requires opt-in `events_max_delay > 0` (`ebuf_max_delay`).
- **Decisive verification observation**:
  - (a) Hold a non-modifier key in a focused dom0 or victim-qube window and transfer focus to an observer qube window before releasing the key; check whether the observer qube receives `MSG_KEYMAP_NOTIFY` with that keycode bit set despite never receiving `MSG_KEYPRESS`. (b) With `events_max_delay > 0`, focus and quickly unfocus the observer qube with no keys pressed, then press a key in dom0 before the delay expires; check whether the dequeued `FocusIn` delivers `MSG_KEYMAP_NOTIFY` containing the dom0 keycode. After a fix masking `MSG_KEYMAP_NOTIFY` to keys tracked as delivered to that qube (and snapshotting/clearing across `ebuf`), the foreign keycode bit must remain 0.
- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - **Already reported in internal tracker (unfixed upstream, no public advisory/PR yet)**: part of `GUID-01` (`G1D` and `G1E`) in `/srv/lanes/qubeswave/ref/tracker/docs/audits/input-diversion-2026-12-18.md` and `work/EXP-INPUT-DIV-GUID-20261218/SUMMARY.md`; unverified by a second model family and unfixed upstream. Not in `history.tsv` as a QSB or PR.
- **Comparison with `r43`**:
  - **Present in `r43`**: identical code at `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:2281-2312`.
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:process_xevent_focus` top hits: `process_xevent_xembed` (`xside.c:2943-2978`, score `0.8424`), `process_xevent_keypress` (`1937-1955`), `process_xevent_crossing` (`2483-2513`, score `0.8023`), `process_xevent_button` (`1979-2006`), `process_xevent_motion` (`2517-2531`), `process_xevent_propertynotify` (`2870-2939`), `process_xevent` (`3204-3222`).
  - `qubesidx.py query --tree r44 'XQueryKeymap MSG_KEYMAP_NOTIFY'` returned the same event handlers; checked sibling `process_xevent_xembed` (`xside.c:2962-2969`), which exhibits the identical unfiltered `XQueryKeymap()` + `ebuf` delay pattern on `XEMBED_FOCUS_IN`.
- **Confidence**: `high` — clearly visible in source (`xside.c:2550-2556` and `3208-3217`) with direct, deterministic impact on focus transitions and `ebuf` dequeue.

---

## LEAD Q44-G-0009-03 | qubes-gui-daemon/gui-daemon/xside.c:2114 | moveresize_vm_window() subtracts stale _NET_FRAME_EXTENTS on override_redirect=1 windows, bypassing force_on_screen bounds

- **Trust boundary & call chain**:
  - Boundary: `guest (untrusted GUI AppVM/DispVM) -> GuiVM / dom0` (UI spoofing / colored border off-screen clipping and dom0 panel overlap; plus `qubes-guid` self-abort via `do_shm_update` `assert`).
  - Call chain:
    1. Setup: VM `MSG_CREATE(override_redirect=0)` -> `MSG_MAP(override_redirect=0)` (dom0 WM frames `local_winid` and sets `_NET_FRAME_EXTENTS = [left, right, top, bottom]`) -> VM `MSG_UNMAP` -> `handle_unmap()` (`3898-3914`, `XWithdrawWindow()`; WM reparents `local_winid` back to `root_win`, `process_xevent_reparent()` sets `local_frame_winid = 0`, while `_NET_FRAME_EXTENTS` remains on `local_winid`).
    2. Trigger: VM `MSG_MAP(override_redirect=1)` -> `handle_map()` (`3870-3878`) -> `validate_override_redirect()` (`2260-2325`, returns `1` because `is_mapped == 0`, `map_request_pending == false`, `local_frame_winid == 0`) -> `force_on_screen()` (`2164-2258`) -> `moveresize_vm_window()` (`2101-2159`), OR VM `MSG_CONFIGURE` -> `handle_configure_from_vm()` (`2465-2476`) -> `force_on_screen()` -> `moveresize_vm_window()`, OR `ConfigureNotify` -> `process_xevent_configure()` (`2374-2382`) -> `force_on_screen()` -> `moveresize_vm_window()`.
- **Attacker control, vulnerable code, and failure mode**:
  - The untrusted VM controls the window lifecycle (`MSG_CREATE` -> `MSG_MAP(0)` -> `MSG_UNMAP` -> `MSG_MAP(1)`) and target coordinates `(x, y)` via `MSG_CONFIGURE`.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:2114-2129`):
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
  - `moveresize_vm_window()` checks only `!vm_window->is_docked` and does not check `!vm_window->override_redirect` (or `vm_window->local_frame_winid != 0`). Because an `override_redirect=1` window is unframed and direct child of `g->root_win`, subtracting stale `frame_extents[0]` (left border, e.g. 4-5 px) and `frame_extents[2]` (titlebar height, e.g. 24-30 px) shifts the popup *outside* the work area enforced by `force_on_screen()`:
    - When `force_on_screen()` clamps the popup to `(work_x, work_y)` (e.g. `(0, 26)` under default Xfce), `XMoveResizeWindow()` places it at `(-left, work_y - top)` (e.g. `(-4, -2)` or `(-4, 2)`), clipping the left (and potentially top) 2px colored Qubes borders off-screen and covering up to `top` pixels of the dom0 top panel.
    - When Xorg reports `ConfigureNotify` at the shifted coordinates, `process_xevent_configure()` (`2374-2382`) re-clamps to `(work_x, work_y)` and calls `moveresize_vm_window()` again, which subtracts the same stale extents again and leaves the window pinned at the out-of-bounds coordinates.
    - Additionally, if the VM configures an off-screen position `x = -MAX_WINDOW_WIDTH` or `y = -MAX_WINDOW_HEIGHT`, subtracting positive `frame_extents` moves the window past `-MAX_WINDOW_WIDTH`/`-MAX_WINDOW_HEIGHT`; `process_xevent_configure()` (`2369-2370`) stores the unclamped coordinates into `vm_window->x`/`y`, causing the next `do_shm_update()` (`2595-2598`) to abort `qubes-guid` via `assert()`.
    - Note also two minor hygiene issues in the same block: `act_type == XA_CARDINAL && act_fmt == 32` is not verified before reading `long *frame_extents`, and `XFree(frame_extents)` is skipped when `ret == Success && nitems != desktop_coordinates_size`.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires default Qubes OS Xfce (`xfwm4`) or another reparenting WM that sets `_NET_FRAME_EXTENTS` on managed windows and does not delete `_NET_FRAME_EXTENTS` when unframing/withdrawing a window (`handle_unmap()` calls `XWithdrawWindow()`, which does not delete `_NET_FRAME_EXTENTS` either).
  - Unverified in this source-only pass: whether the latest `xfwm4` shipped in Qubes R4.4 still leaves `_NET_FRAME_EXTENTS` intact after `XWithdrawWindow()` (confirmed on Qubes 4.3.2 / `xfwm4-4.18` per tracker `ADV:23`).
- **Decisive verification observation**:
  - From an untrusted qube, create a window with `override_redirect=0`, map it so dom0's WM frames it and attaches `_NET_FRAME_EXTENTS`, withdraw it with `MSG_UNMAP` until `local_frame_winid == 0`, then remap with `override_redirect=1` and configure position `(0, 0)`. Inspect the actual X11 geometry of the dom0 window via `XGetGeometry`/`XTranslateCoordinates`: before a fix, the window sits at `(work_x - left, work_y - top)` overlapping the dom0 top panel and extending to negative `x` (hiding the left colored border); after fixing `moveresize_vm_window()` to skip `_NET_FRAME_EXTENTS` when `vm_window->override_redirect || !vm_window->local_frame_winid`, the window must remain at `(work_x, work_y)`.
- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - **Already tracked in internal tracker, NOT fixed upstream**: documented in `history.tsv` line 164 (`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic`, finding `H03-02`, `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`). Per `work/DOCS-REFRESH-20261218-0912/docs.patch:1282`, merged PR `QubesOS/qubes-gui-daemon#193` (QSB-132) fixed changing `override_redirect` while still inside a WM frame, but did **not** patch `moveresize_vm_window()`'s stale `_NET_FRAME_EXTENTS` subtraction for withdrawn-then-remapped windows; `H03-02` was not sent upstream.
- **Comparison with `r43`**:
  - **Present in `r43`**: identical code at `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:1860-1875`.
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:moveresize_vm_window` top hits: `map_vm_window` (`2089-2096`), `handle_configure_from_vm` (`2397-2478`), `fix_docked_xy` (`2060-2083`), `process_xevent_configure` (`2329-2393`), `handle_map` (`3836-3894`), `process_xevent_reparent` (`2022-2040`), `force_on_screen` (`2164-2258`).
  - `qubesidx.py query --tree r44 '_NET_FRAME_EXTENTS subtracted from window coordinates override_redirect'` top hits: `validate_override_redirect`, `moveresize_vm_window`, `force_on_screen`, `fix_docked_xy`, `map_vm_window`, `do_shm_update`, `handle_configure_from_vm`, `process_xevent_reparent`.
  - Checked all references to `frame_extents`/`_NET_FRAME_EXTENTS` across `r44`: `moveresize_vm_window()` (`xside.c:2118-2124`) is the sole consumer in the entire tree.
- **Confidence**: `high` — the missing `!vm_window->override_redirect` / `local_frame_winid` guard in `moveresize_vm_window()` is unambiguous in both `r44` and `r43` and corroborated by `ADV:23`.

---

## LEAD Q44-G-0009-04 | qubes-gui-daemon/gui-daemon/xside.c:1842 | is_special_keypress() holds global inter_appviewer_lock across untimed qrexec clipboard RPCs, GuiVM policy prompts, and blocking xmessage

- **Trust boundary & call chain**:
  - Boundary: `guest (untrusted AppVM / standalone HVM / Windows qube) -> dom0 / GuiVM` (cross-boundary persistent DoS freezing window SHM attachment and global clipboard across all other qubes).
  - Call chain:
    - Paste path: user `Ctrl+Shift+V` -> `process_xevent_core()` (`3097`) -> `process_xevent_keypress()` (`1943`) -> `is_special_keypress()` (`1808-1922`) -> `inter_appviewer_lock(g, 1)` (`1842`) -> while holding lock:
      1. `evaluate_clipboard_policy(g, is_image)` (`1867`) -> in GuiVM (`!g->in_dom0`), `evaluate_clipboard_policy_domU()` (`1590-1629`, blocks on `policy.EvalGUI`);
      2. `paste_qubes_clipboard_using_qrexec(g, ev->time)` (`1896`) -> `run_clipboard_rpc(g, CLIPBOARD_PASTE)` (`1184-1255`, `waitpid(pid, &status, 0)` with no timeout on `qrexec-client` to the untrusted guest);
      3. `real_write_message()` / `write_data()` (`1889-1891`, `1912-1913`) -> `double_buffer_append()` (`gui-common/double-buffer.c:54-70`, calls blocking `system("/usr/bin/xmessage -button OK:2 ...")` on buffer overflow).
    - Copy path (`qrexec_clipboard` mode): user `Ctrl+Shift+C` -> `is_special_keypress()` (`1822`) -> `fetch_qubes_clipboard_using_qrexec(g)` (`1258-1285`) -> `inter_appviewer_lock(g, 1)` (`1271`) -> `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`1272`, untimed `waitpid()`).
    - Victim lock waiter: any other qube's `qubes-guid` receiving `MSG_WINDOW_DUMP` / `MSG_MFNDUMP` -> `qubes_xcb_send_xen_fd()` (`xside.c:3991`) -> `inter_appviewer_lock(g, 1)` (`flock(LOCK_EX)` on `/run/qubes/appviewer.lock`, `3949-3960`), or any other qube/dom0 clipboard operation.
- **Attacker control, vulnerable code, and failure mode**:
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1821-1825, 1842, 1867-1917`):
    ```c
        if (g->qrexec_clipboard) {
            int ret = fetch_qubes_clipboard_using_qrexec(g);
            if (g->log_level > 0)
                fprintf(stderr, "secure copy: %s\n", ret?"success":"failed");
        }
    ```
    ```c
        inter_appviewer_lock(g, 1);
        ...
        if (!evaluate_clipboard_policy(g, is_image)) {
            inter_appviewer_lock(g, 0);
            return 1;
        }
        ...
                    real_write_message(g->vchan, (char *) &hdr, sizeof(hdr),
                            (char *) &img, sizeof(img));
                    write_data(g->vchan, data, len);
                    free(data);
        ...
        } else if (g->qrexec_clipboard) {
            int ret = paste_qubes_clipboard_using_qrexec(g, ev->time);
        ...
            get_qubes_clipboard(g, &data, &len, ev->time);
            if (len > 0) {
                ...
                real_write_message(g->vchan, (char *) &hdr, sizeof(hdr),
                        data, len);
                free(data);
            }
        }
        inter_appviewer_lock(g, 0);
    ```
  - `/run/qubes/appviewer.lock` is a single system-wide exclusive `flock()` shared by both the clipboard files AND X11 shared-memory window attachment (`qubes_xcb_send_xen_fd()` at `xside.c:3991`).
  - A compromised `qrexec_clipboard` qube (Windows qube, or a standalone HVM that advertises Windows clipboard features via `qubes.FeaturesRequest`/`qubes.NotifyTools`) can stall its `qubes.ClipboardCopy` or `qubes.ClipboardPaste` qrexec handler indefinitely when the user presses `Ctrl+Shift+C` or `Ctrl+Shift+V`. Because `run_clipboard_rpc()` waits in `waitpid(pid, &status, 0)` with no timeout while `inter_appviewer_lock` is held, **every other qube's `qubes-guid`** blocks indefinitely in `flock()` as soon as it attaches window SHM (creating or resizing a window) or performs a clipboard operation.
  - Even for ordinary Linux qubes (`qrexec_clipboard == 0`), `is_special_keypress()` holds `inter_appviewer_lock` across `real_write_message()`/`write_data()` (`1889-1891, 1912-1913`), long after `get_qubes_clipboard*()` has already read and cleared the clipboard files. If a compromised destination qube stops draining its vchan so `double_buffer_append()` exceeds `BUFFER_SIZE_MAX` (or on `r44`, a >10 MB image paste triggers `size > BUFFER_SIZE_MAX`), `double_buffer_append()` blocks synchronously in `system("/usr/bin/xmessage ...")` while holding `/run/qubes/appviewer.lock`.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires user to press `Ctrl+Shift+C` or `Ctrl+Shift+V` in the compromised qube.
  - For the indefinite RPC stall: requires `g->qrexec_clipboard == 1` (default for Windows/QWT qubes, or achievable on standalone HVMs via `qubes.FeaturesRequest`/`qubes.NotifyTools`).
  - For the Linux vchan `xmessage` stall: requires `/usr/bin/xmessage` to be installed in dom0/GuiVM (if absent, `system()` returns immediately and `exit(1)` releases the lock) and either a destination qube stalling its vchan reads until `double_buffer` hits `BUFFER_SIZE_MAX`, or a >10 MB clipboard image paste on `r44` (`LEAD Q44-G-0009-05`).
- **Decisive verification observation**:
  - In a qube with `qrexec_clipboard` enabled whose `qubes.ClipboardCopy` or `qubes.ClipboardPaste` service blocks without closing stdout/stdin, press `Ctrl+Shift+C` (or `Ctrl+Shift+V`), then attempt to open or resize a window in an unrelated healthy qube. Before a fix, the healthy qube's `qubes-guid` hangs in `flock()` at `qubes_xcb_send_xen_fd()` (`xside.c:3991`) and its new window does not render until the stalled qube/RPC is killed. Similarly, in normal mode with `xmessage` present and `double-buffer` full during `Ctrl+Shift+V`, verify whether `/run/qubes/appviewer.lock` remains held while `xmessage` is open. After releasing `inter_appviewer_lock` before `write_data`/`run_clipboard_rpc` (or separating the clipboard lock from the SHM lock and bounding RPC execution), unrelated qubes must continue creating windows without blocking.
- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - **Already tracked in internal tracker, NOT fixed upstream**: documented in `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md` lines 81-89 ("A qube can hold the shared GUI lock", rated `bug:low`, tracker-only, not submitted as an upstream PR or issue). Not in `history.tsv` as a QSB or PR.
- **Comparison with `r43`**:
  - **Present in `r43`**: same lock scope in `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:1595, 1615-1663` (and `fetch_qubes_clipboard_using_qrexec()` / `paste_qubes_clipboard_using_qrexec()`).
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:is_special_keypress` top hits: `process_xevent_keypress` (`1937-1955`), `paste_qubes_clipboard_using_qrexec` (`1288-1319`), `handle_clipboard_data` (`1332-1452`), `get_qubes_clipboard` (`1048-1114`), `fetch_qubes_clipboard_using_qrexec` (`1258-1285`), `handle_clipboard_data_image` (`1457-1586`), `get_qubes_clipboard_image` (`1131-1181`).
  - `qubesidx.py query --tree r44 'holding global lock flock across blocking waitpid or vchan write'` top hits: `txrx-vchan.c:wait_for_vchan_or_argfd_once`, `db-cmds.c:vchan_write_nonblock`, `inter_appviewer_lock` (`xside.c:3949-3960`), `libvchan_wait`, `libvchan_write`.
  - Checked every `inter_appviewer_lock` caller across `r44`: `fetch_qubes_clipboard_using_qrexec` (`1271-1283`, sibling untimed `run_clipboard_rpc` caller), `handle_clipboard_data` (`1397-1450`, local file I/O only — clean of RPC/vchan waits), `handle_clipboard_data_image` (`1536-1584`, local file I/O only — clean), `is_special_keypress` (`1842-1917`, this lead), and `qubes_xcb_send_xen_fd` (`3991-4039`, victim SHM caller).
- **Confidence**: `high` — lock acquisition/release boundaries across `run_clipboard_rpc()` `waitpid()`, `evaluate_clipboard_policy()`, and `write_data()`/`double_buffer_append()` are directly visible in source and shared with `qubes_xcb_send_xen_fd()`.

---

## LEAD Q44-G-0009-05 | qubes-gui-daemon/gui-daemon/xside.c:1891 | Pasting a >10 MB protocol 1.9 clipboard image exceeds double-buffer BUFFER_SIZE_MAX and terminates target qubes-guid

- **Trust boundary & call chain**:
  - Boundary: `guest (untrusted source AppVM) -> GuiVM / dom0 -> victim target AppVM's qubes-guid` (cross-qube GUI denial of service: pasting an image placed in the global clipboard by a source qube terminates the destination qube's `qubes-guid` and destroys all of its displayed windows).
  - Call chain: untrusted source qube supplies a valid RGBA image of size `> 10,000,000` bytes (up to `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 33,554,432` bytes / 32 MiB) via `MSG_CLIPBOARD_DATA_IMAGE` -> `handle_clipboard_data_image()` (`xside.c:1457-1586`) -> user presses `Ctrl+Shift+V` in victim target qube -> `process_xevent_keypress()` (`1943`) -> `is_special_keypress()` (`1873-1894`) -> `get_qubes_clipboard_image()` (`1881`) -> `write_data(g->vchan, data, len)` (`1891`) -> `double_buffer_append(buf, size)` (`gui-common/double-buffer.c:50-59`).
- **Attacker control, vulnerable code, and failure mode**:
  - An untrusted source qube (when copied from) controls the RGBA image dimensions up to `4096x4096` and byte length up to `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (`33,554,432` bytes = 32 MiB by default; up to `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = 67,108,864` bytes = 64 MiB).
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1877-1893`):
    ```c
                struct msg_clipboard_image img = {
                    .width = image_width,
                    .height = image_height,
                };
                get_qubes_clipboard_image(g, &data, &len, image_width, image_height, ev->time);
                if (len > 0) {
                    hdr.type = MSG_CLIPBOARD_DATA_IMAGE;
                    hdr.window = remote_winid;
                    hdr.untrusted_len = len + sizeof(img);
                    if (g->log_level > 0)
                        fprintf(stderr, "secure paste: image %ux%u\n",
                            image_width, image_height);
                    real_write_message(g->vchan, (char *) &hdr, sizeof(hdr),
                            (char *) &img, sizeof(img));
                    write_data(g->vchan, data, len);
                    free(data);
                }
    ```
  - And callee `qubes-gui-daemon/gui-common/double-buffer.c:34, 54-59`:
    ```c
    #define BUFFER_SIZE_MAX 10000000
    ...
        if ((unsigned)size > BUFFER_SIZE_MAX) {
            fprintf(stderr, "double_buffer_append: req_size=%d\n", size);
            ignore = system
                ("/usr/bin/xmessage -button OK:2 'Suspiciously large buffer, terminating...'");
            exit(1);
        }
    ```
  - Whenever `len > 10,000,000` (e.g., any RGBA image larger than ~1582x1582 or a 2560x1440 screenshot, well below the default 32 MiB limit), `write_data()` passes the entire buffer in a single `double_buffer_append()` call, tripping `(unsigned)size > BUFFER_SIZE_MAX` (`10,000,000`), invoking blocking `xmessage` while holding `inter_appviewer_lock`, and calling `exit(1)` — terminating the target qube's `qubes-guid` so all of the target qube's GUI windows disappear.
- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Applies on `r44` defaults whenever both source and destination qubes negotiate protocol 1.9 (`QUBES_GUID_MIN_CLIPBOARD_IMAGE`), the user copies an image > 10,000,000 bytes (default limit is 33,554,432 bytes) from a source qube (`Ctrl+Shift+C`), and pastes it into a destination qube (`Ctrl+Shift+V`) where clipboard policy allows image paste.
- **Decisive verification observation**:
  - Copy a valid RGBA image larger than 10,000,000 bytes and <= 33,554,432 bytes (e.g. `2560x1600`, 16,384,000 bytes) from qube A (`Ctrl+Shift+C`), then paste into qube B (`Ctrl+Shift+V`). Before a fix, qube B's `qubes-guid` logs `double_buffer_append: req_size=16384000` and exits with status 1, closing all of qube B's windows. After raising `BUFFER_SIZE_MAX` (or chunking writes cleanly without holding `inter_appviewer_lock`), qube B's `qubes-guid` stays alive and delivers the image.
- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - **Already reported (open upstream PR, not yet merged in `r44`)**: matches `history.tsv` line 372: `QubesOS/qubes-gui-daemon#190` (`[open/bug:mid] gui-common: raise BUFFER_SIZE_MAX to fit clipboard images`).
- **Comparison with `r43`**:
  - **Not present in `r43`**: protocol 1.9 (`MSG_CLIPBOARD_DATA_IMAGE`) and image paste handling in `is_special_keypress()` were introduced in `r44` and do not exist in `/srv/lanes/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c`.
- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:is_special_keypress` returned the clipboard helpers (`handle_clipboard_data_image`, `get_qubes_clipboard_image`, `handle_clipboard_data`, `get_qubes_clipboard`).
  - `qubesidx.py query --tree r44 'clipboard image write_data double_buffer_append BUFFER_SIZE_MAX'` top hits: `get_qubes_clipboard_image` (`xside.c:1131-1181`), `handle_clipboard_data_image` (`1457-1586`), `double_buffer_append` (`gui-common/double-buffer.c:50-84`), `get_qubes_clipboard` (`1048-1114`).
  - Checked all `BUFFER_SIZE_MAX` definitions and `write_data`/`real_write_message` calls across `r44`: `gui-common/double-buffer.c:34` is the sole definition, and `is_special_keypress:1891` is the only outbound message exceeding 10 MB (text clipboard max is `256,000` bytes).
- **Confidence**: `high` — deterministic constant mismatch (`DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 33,554,432` > `BUFFER_SIZE_MAX = 10,000,000`) directly visible in `r44` source and already corroborated by open PR `#190`.
