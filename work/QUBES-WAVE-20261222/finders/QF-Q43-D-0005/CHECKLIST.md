# Bug-Class Sweep Checklist — Chunk `Q43-D-0005`

Target: `qubes-gui-daemon/gui-daemon/xside.c:1787-2685` (`r43`, 899 lines, 16 functions).
Parity check: byte-for-byte identical to `r44` at `qubes-gui-daemon/gui-daemon/xside.c:2041-2939`.

## a. C Memory & Integer Safety

- **Uninitialized cross-domain stack disclosure (`LEAD Q43-D-0005-04`)**: Checked every `write_message()` call in the chunk (`xside.c:1800, 2240, 2258, 2275, 2301, 2311, 2591, 2682`) and every protocol struct definition in `qubes-gui-common/include/qubes-gui-protocol.h:121-249`.
  - **Finding**: `process_xevent_mapnotify()` (`xside.c:2586-2591`) declares `struct msg_map_info map_info;` on the stack, assigns only `map_info.override_redirect = attr.override_redirect;`, leaves `map_info.transient_for` (bytes 0..3) uninitialized, and transmits all 8 bytes to the untrusted VM over vchan via `write_message(g->vchan, hdr, map_info)`.
  - **Clean**: `send_configure` (`1793-1800`, `struct msg_configure msg = {0};` no padding), `process_xevent_crossing` (`2236-2258`, all 7 fields of `msg_crossing` assigned, no padding), `process_xevent_motion` (`2269-2275`, all 4 fields of `msg_motion` assigned, no padding), `process_xevent_focus` (`2297-2311`, all 3 fields of `msg_focus` assigned, no padding), `process_xevent_propertynotify` (`2678-2682`, both fields of `msg_window_flags` assigned, no padding). `struct msg_hdr` has three contiguous `uint32_t` fields with no padding (`untrusted_len` set by `write_message` macro in `include/txrx.h:32-35`).
- **Uninitialized `x, y` on `XTranslateCoordinates` (`xside.c:2102`)**: `process_xevent_configure()` ignores the `Bool` return value of `XTranslateCoordinates()`. Checked `x11_error_handler()` (`xside.c:250-279`) and libX11 `XTranslateCoordinates`: under default `#define MAKE_X11_ERRORS_FATAL` (`xside.h:64`), `X_TranslateCoords` is not in the ignored `BadWindow` allowlist, so an X11 error terminates via `exit(1)`; when `rep.sameScreen == False`, libX11 still initializes `*dest_x` and `*dest_y` from the reply before returning `False`. Thus not exploitable for uninitialized stack disclosure under Qubes defaults (hardening gap if `MAKE_X11_ERRORS_FATAL` were disabled).
- **Integer arithmetic, signedness, and truncation**:
  - `validate_override_redirect()` (`xside.c:2044-2050`): computes `avail = (uint64_t)g->work_width * (uint64_t)g->work_height` and `desired = (uint64_t)vm_window->width * (uint64_t)vm_window->height`. `work_width`/`work_height` are validated `> 0` and `<= 1<<20` in `update_work_area()` (`xside.c:544-582`), and `width`/`height` are bounded by `MAX_WINDOW_WIDTH` (16384) / `MAX_WINDOW_HEIGHT` (6144), so `avail * 90 / 100` cannot overflow `uint64_t`.
  - `handle_configure_from_vm()` (`xside.c:2162-2172`): `untrusted_conf.width`/`height` are `uint32_t`, clamped to `MAX_WINDOW_WIDTH`/`MAX_WINDOW_HEIGHT`, checked with `VERIFY(width > 0 && height > 0)`; `untrusted_conf.x`/`y` are `int32_t`, clamped to `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` and `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]`.
  - `do_shm_update()` (`xside.c:2331-2548`): `uint32_t` `width`/`height` from `handle_shmimage()` (`2988-2989`) convert to `int`, so values `>= 0x80000000U` become negative and are rejected at `2331`. Clamping against `vm_window->width/height`, border `image_padding`, `vm_window->image_width/image_height`, and `g->screen_window->image_width/image_height` keeps `src_x, src_y, w, h` in `[0, 16384]`/`[0, 6144]` with no signed overflow and lossless conversion to `uint16_t`/`int16_t` in `put_shm_image()` (`xside.h:301-334`).
  - `force_on_screen()` (`xside.c:1933`): off-screen test reads `(y < 0 && w + h <= 0)` instead of `(y < 0 && y + h <= 0)`. Because `w >= 1, h >= 1` (`<= 16384, 6144`), `w + h <= 0` is always false; fail-safe functional bug (pulls top-offscreen windows onscreen instead of hiding borders).
- **Format strings / buffer sizes**:
  - `validate_override_redirect()` (`xside.c:2012-2023`): `snprintf(warning_msg, sizeof warning_msg, ..., g->vmname)` uses static format string, `warning_msg[1024]`, and `g->vmname[32]` (~520 bytes max). Clean.
  - All `fprintf(stderr, ...)` calls in `1787-2685` use constant format strings and integer/string arguments (`caller` is always a string literal). Clean.
- **Heap / property memory safety**:
  - `moveresize_vm_window()` (`xside.c:1863-1870`): `XGetWindowProperty` for `_NET_FRAME_EXTENTS` checks `ret == Success && nitems == desktop_coordinates_size` without checking `act_fmt == 32 && act_type == XA_CARDINAL` and without `XFree(frame_extents)` when `ret == Success && nitems != 4 && frame_extents != NULL`. Property is WM-owned (non-VM), so no VM-controlled heap OOB; noted as hardening/leak nit alongside `LEAD Q43-D-0005-03`.
  - `process_xevent_propertynotify()` (`xside.c:2636-2671`): `qubes_get_all_atom_properties()` (`xside.c:640-665`) initializes `*items = 0` and `*state_list = NULL` before returning `false`, so the misplaced `return;` inside `if (g->log_level > 0)` at `2638-2641` does not dereference or free uninitialized memory when `log_level == 0`.
- **Use-after-free / double-free / partial vchan I/O**:
  - No allocations freed except `XFree(frame_extents)` (`1870`) and `XFree(state_list)` (`2671`), both single-owner.
  - All vchan I/O goes through `read_struct` / `write_message` (`include/txrx.h`, `gui-common/txrx-vchan.c`), which loop to exact size or buffer in `double_buffer` and exit on vchan error.

## b. Shared Memory & Double-Fetch

- Checked `do_shm_update()` (`xside.c:2319-2549`), `put_shm_image()` (`xside.h:301-334`), and `trayicon.c` (`fill_tray_bg_and_update`, `tint_tray_and_update`).
- Pixel contents inside guest-granted SHM pages are untrusted and can change concurrently while Xorg reads them via `xcb_shm_put_image`. `do_shm_update()` never reads pixel values to make bounds or control decisions: it clips destination rectangles strictly inside `[image_padding, width - image_padding) x [image_padding, height - image_padding)` BEFORE calling `put_shm_image()` (`2392-2445`), and draws the forced colored border (`XDrawRectangle`, `2542-2547`) AFTER `put_shm_image()`, so guest concurrent SHM writes cannot overwrite the 2px colored border pixels (only the interior window content).
- `fill_tray_bg_and_update()` (`trayicon.c:48`) and `tint_tray_and_update()` (`trayicon.c:225`) both guard on `vm_window->shmseg == QUBES_NO_SHM_SEGMENT` and copy the SHM image once into a dom0 X11 `Pixmap` before reading pixels via `XGetImage`/`XGetPixel`, avoiding double-fetch of guest SHM pages during mask/tint computation.
- No QubesDB or XenStore reads occur in `xside.c:1787-2685`.

## c. Path, Filename & Filesystem Safety

- No filesystem operations (`open`, `stat`, `unlink`, path formatting, or temp files) exist in `xside.c:1787-2685`. Checked every function call in the range. Clean (N/A).

## d. Protocol Framing & Escaping

- Checked all vchan messages sent/received in the chunk:
  - Received: `MSG_CONFIGURE` (`handle_configure_from_vm`, `xside.c:2143-2224`), exact length enforced by `CHECK_LEN(sizeof(struct msg_configure), CONFIGURE)` in `handle_message` (`xside.c:4077`).
  - Sent: `MSG_CONFIGURE` (`1789-1801`), `MSG_KEYMAP_NOTIFY` (`2238-2240`, `2299-2301`), `MSG_CROSSING` (`2249-2258`), `MSG_MOTION` (`2269-2275`), `MSG_FOCUS` (`2303-2311`), `MSG_MAP` (`2586-2591`), `MSG_WINDOW_FLAGS` (`2678-2682`). All use fixed-size structs with no variable-length framing or string escaping.
- `validate_override_redirect()` (`2012-2023`) formats `g->vmname` into `warning_msg` passed to `show_message()`; `g->vmname` is dom0-provided VM name (validated alphanumeric/hyphen/underscore, `char[32]`). Clean.

## e. Command & Option Injection (Shell/C/Python)

- No `system()`, `popen()`, `exec*()`, shell invocation, or environment-variable handling occurs in `xside.c:1787-2685`. (`show_message()` at `2064` is called with constant `"WARNING"` and `warning_msg` containing only dom0 `g->vmname`.) Clean.

## f. Policy, Authorization & State Machine

- **Cross-boundary keyboard state disclosure (`LEAD Q43-D-0005-01` & `LEAD Q43-D-0005-02`)**:
  - `process_xevent_crossing()` (`xside.c:2235-2241`): calls `XQueryKeymap(g->display, keys)` on every `EnterNotify` without checking `ev->focus`, keyboard focus ownership, or `ev->mode`, sending the live 256-bit global physical keyboard state bitmap (`MSG_KEYMAP_NOTIFY`) to the untrusted VM. Because `override_redirect` popups are allowed by default (`disable_override_redirect = 0`), a background untrusted qube can map/move a tiny (1x1) `override_redirect` window under the pointer while dom0 or VaultVM holds keyboard focus, polling physical keycodes without stealing focus.
  - `process_xevent_focus()` (`xside.c:2295-2302`): calls live `XQueryKeymap(g->display, keys)` on `FocusIn` without excluding `ev->detail == NotifyPointer` and executes at delayed dequeue time when `events_max_delay > 0` (`ebuf_release_xevents`, `xside.c:2928-2967`), leaking keys pressed in dom0 or another qube during focus transitions or after focus has already left the VM. (Sibling out-of-chunk call site: `process_xevent_xembed` at `xside.c:2712`.)
- **Stale `_NET_FRAME_EXTENTS` applied to `override_redirect` windows (`LEAD Q43-D-0005-03`)**:
  - `moveresize_vm_window()` (`xside.c:1860-1876`) subtracts `_NET_FRAME_EXTENTS` whenever `!vm_window->is_docked`, ignoring `vm_window->override_redirect` and `vm_window->local_frame_winid`. Because `xfwm4` leaves `_NET_FRAME_EXTENTS` attached after unframing, a window mapped normally, withdrawn (`MSG_UNMAP`), and remapped as `override_redirect=1` (`MSG_MAP`) is shifted by `(-frame_extents[0], -frame_extents[2])` past the `force_on_screen()` work-area clamp, overlapping the dom0 top panel and pushing its left colored border (and top border when `work_y == 0`) off-screen. `process_xevent_configure()` (`2120-2128`) cannot correct this because its corrective `moveresize_vm_window()` subtracts the same stale extents again.
  - Additionally, shifting an off-screen OR window at `x = -MAX_WINDOW_WIDTH` (`-16384`) to `-16384 - frame_extents[0]` causes `process_xevent_configure()` (`2116`) to store an unclamped `vm_window->x < -MAX_WINDOW_WIDTH`, tripping `assert(vm_window->x >= -MAX_WINDOW_WIDTH)` at `do_shm_update:2341` (self-DoS of attacker's own per-VM `qubes-guid`).
- **Override-redirect state machine (`map_vm_window`, `validate_override_redirect`, `handle_configure_from_vm`, `process_xevent_mapnotify`)**:
  - Checked QSB-132 fix (`map_request_pending`, `map_request_serial`, `local_frame_winid`, `XWithdrawWindow`).
  - `handle_configure_from_vm()` (`2174, 2211-2222`) ignores untrusted `override_redirect`, only allowing `validate_override_redirect()` to drop `override_redirect` from `1 -> 0` if resized >90% of work area, unmapping before changing `CWOverrideRedirect` when mapped (`1894-1904`).
  - Subtlety noted at `process_xevent_mapnotify:2568-2569`: `(long)(ev->serial - vm_window->map_request_serial) >= 0` compares against X11 `ev->serial` (the X server's last processed request on `g->display`, not the causal `XMapWindow` request), so an earlier `MapNotify` generated after a subsequent `XMapWindow` can clear `map_request_pending` early; however, `handle_unmap()` (`3657`) always sends `XWithdrawWindow()` (synthetic `UnmapNotify`), which prevents the window from remaining framed after a subsequent `MSG_MAP(OR=1)`.
- **`process_xevent_propertynotify()` state-sync bug (`xside.c:2636-2641`)**:
  - Misplaced `return;` inside `if (g->log_level > 0)` causes a failed `_NET_WM_STATE` query under `log_level == 0` to clear `fullscreen_maximize_requested` and send `MSG_WINDOW_FLAGS` unsetting all flags to the VM. Non-security reliability bug only (WM still controls true dom0 window state).
- **Border repaint on window shrink (`do_shm_update`, `mkwindow`)**:
  - Verified `mkwindow()` (`xside.c:372-379`) leaves default `bit_gravity = ForgetGravity`, so shrinking an `override_redirect` window via `MSG_CONFIGURE` generates `Expose` events -> `process_xevent_expose()` -> `do_shm_update()` repainting all 4 border sides.

## g. Network & Firewall

- Not applicable: `qubes-gui-daemon/gui-daemon/xside.c` handles X11/vchan GUI forwarding and contains no networking, routing, DNS, conntrack, or firewall rules.

## h. Error Paths & Resource Exhaustion

- Checked error paths across all 16 functions:
  - `force_on_screen()` (`1916-1925`): `abort()` on invariant violation (`work_width < 2*border_width` or `width > MAX_WINDOW_WIDTH`); `work_width` is dom0-owned (`update_work_area:576`), `width/height` clamped in `handle_create`/`handle_configure_from_vm`.
  - `moveresize_vm_window()` (`1858`): `assert(!(vm_window->is_docked && apply_override_redirect))` is unreachable from VM because `handle_configure_from_vm` returns early at `2183` when `is_docked`.
  - `moveresize_vm_window()` (`1867-1875`): minor memory leak of `frame_extents` if `XGetWindowProperty` returns `Success` with `nitems != 4` and non-NULL buffer (WM-owned property, not VM-amplifiable).
  - `do_shm_update()` (`2341-2344`): `assert(vm_window->x >= -MAX_WINDOW_WIDTH)` reachable via stale `_NET_FRAME_EXTENTS` + unclamped `process_xevent_configure` (crashes only that VM's own `qubes-guid`; no cross-qube persistent DoS, `inter_appviewer_lock` not held here).
  - `process_xevent_propertynotify()` (`2638-2641`): misplaced `return;` inside `if (g->log_level > 0)` (no crash/leak, state desync only).
  - No lock or FD leaks (`inter_appviewer_lock` is not acquired in this chunk).

## i. Historical QSB & Duplicate Check

Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-026 (2016)**, **QSB-072 (2021)**, **QSB-073 (2021)**, **QSB-128 (2026 / `qubes-issues#11316`)**, **QSB-132 (2026 / `qubes-gui-daemon#193`)**:
  - QSB-128 (`do_shm_update` skipping 2px border on 1x1 SHM) is **fixed** in `r43` and `r44` (`do_border` computed at `2392-2445` before clamping to `image_width`/`image_height` at `2457-2514`).
  - QSB-132 (minimized window `override_redirect` state confusion) is **fixed** in `r43` and `r44` (`map_request_pending` + `local_frame_winid` checks in `validate_override_redirect:2040-2042`, `XWithdrawWindow` in `handle_unmap:3657`).
- **Internal tracker duplicates (unsubmitted, still unfixed in `r43` and `r44`)**:
  - `LEAD Q43-D-0005-01` & `LEAD Q43-D-0005-02` (`XQueryKeymap` in `process_xevent_crossing` / `process_xevent_focus`): match unverified internal finding `GUID-01` in `ref/tracker/work/EXP-INPUT-DIV-GUID-20261218/` (noted as lacking second-family verification in `ref/tracker/docs/audits/input-diversion-2026-12-18.md`); **no QSB, no upstream issue/PR, unfixed in both `r43` and `r44`**.
  - `LEAD Q43-D-0005-03` (stale `_NET_FRAME_EXTENTS` in `moveresize_vm_window`): matches `ADV:23` (`H03-02`) in `ref/tracker/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`; **not sent upstream, unfixed in both `r43` and `r44`**. (The chained `process_xevent_configure` -> `do_shm_update:2341` `assert` self-DoS is an additional consequence not noted in `ADV:23`.)
  - `LEAD Q43-D-0005-04` (uninitialized `map_info.transient_for` in `process_xevent_mapnotify`): matches `ADV:23` (`H03-03`); **not sent upstream, unfixed in both `r43` and `r44`**.
- **Non-security items previously noted**:
  - `force_on_screen:1933` `w + h <= 0` typo: previously noted as fail-safe in `ref/tracker/docs/audits/input-diversion-2026-12-18.md`.
  - `process_xevent_propertynotify:2638-2641` misplaced `return;`: not previously recorded in `history.tsv` or `ref/tracker/` (non-security reliability bug).
