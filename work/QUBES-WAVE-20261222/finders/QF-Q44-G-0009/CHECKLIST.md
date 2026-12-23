# Bug-Class Sweep Checklist: Q44-G-0009 (`qubes-gui-daemon/gui-daemon/xside.c:1766-2566`)

Target tree: `r44` (`qubes-gui-daemon/gui-daemon/xside.c:1766-2566`, 801 lines, 19 functions).
Comparison tree: `r43` (`qubes-gui-daemon/gui-daemon/xside.c`).

## (a) C Memory & Integer Safety

- **`handle_cursor` (`xside.c:1767-1803`)**:
  - `_Static_assert(CURSOR_X11_MAX == CURSOR_X11 + XC_num_glyphs)` at `1767`.
  - `untrusted_msg.cursor` is `uint32_t`; `VERIFY(untrusted_msg.cursor < CURSOR_X11_MAX)` (`1779`) bounds `cursor_id = untrusted_msg.cursor & ~CURSOR_X11` to `[0, XC_num_glyphs - 1]` (`assert` at `1798`). `ask_whether_verify_failed()` (`154-225`) never returns 0, so `VERIFY` always exits the handler or terminates the process. `g->cursors` is allocated for `XC_num_glyphs` entries (`756-766`) with odd slots initialized to `None`. Clean.
- **`is_special_keypress` (`xside.c:1808-1922`)**:
  - `int len` (`1812`) receives `expected <= MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (64 MiB = `67,108,864`) from `get_qubes_clipboard_image` (`1131-1181`) or `ftell`/`fread` size from `get_qubes_clipboard` (`1048-1114`). No integer overflow in `len + sizeof(img)` (`1885`).
  - Wrap-safe 32-bit X11 timestamp comparison `clipboard_file_xevent_time - (uint32_t)ev->time < (1U<<31)` (`1855`).
  - `free(data)` (`1892, 1914`) executes only when `len > 0`, matching allocation paths in `get_qubes_clipboard*`.
  - **Defect (`LEAD Q44-G-0009-04`)**: `write_data(g->vchan, data, len)` (`1891`) passes up to 32 MiB (default) / 64 MiB (max) into `double_buffer_append()` (`gui-common/double-buffer.c:54`), where `BUFFER_SIZE_MAX` is `10,000,000` (10 MB), triggering blocking `xmessage` and `exit(1)` killing the target qube's `qubes-guid`.
- **`moveresize_vm_window` (`xside.c:2101-2159`)**:
  - `XGetWindowProperty` (`2117-2124`) checks `ret == Success && nitems == desktop_coordinates_size` without checking `act_type == XA_CARDINAL && act_fmt == 32`, and omits `XFree(frame_extents)` when `ret == Success && nitems != desktop_coordinates_size` (minor leak / type-safety omission on trusted WM property).
  - Subtracting stale `frame_extents[0]`/`frame_extents[2]` from `vm_window->x`/`vm_window->y` (`2122-2123`) when `x == -MAX_WINDOW_WIDTH` or `y == -MAX_WINDOW_HEIGHT` can push `vm_window->x`/`y` past `+-MAX_WINDOW_WIDTH/HEIGHT` on the resulting `ConfigureNotify`, tripping `do_shm_update`'s `assert()` (`2595-2598`) (part of `LEAD Q44-G-0009-02`).
- **`force_on_screen` (`xside.c:2164-2258`)**:
  - Checks `work_width >= 2 * border_width`, `work_height >= 2 * border_width` (`2170-2174`), `width <= MAX_WINDOW_WIDTH`, `height <= MAX_WINDOW_HEIGHT` (`2176-2180`). All callers pass `border_width = override_redirect_padding = 0`, and `update_work_area` bounds `work_* <= 1<<20`. No signed integer overflow in `x + w`, `border_x + (max_width - (int)vm_window->width)`, or `y` equivalents.
  - Line `2190` contains typo `(y < 0 && w + h <= 0)` instead of `(y < 0 && y + h <= 0)`; since valid X11 windows have `w, h >= 1`, `w + h <= 0` is never true, so top-offscreen windows are clamped onto the screen (fail-safe functional bug, no security bypass).
- **`validate_override_redirect` (`xside.c:2260-2325`)**:
  - Uses `uint64_t` for `avail = work_width * work_height` (max `2^40`) and `desired = width * height` (max `~10^8`); `avail * 90` cannot overflow `uint64_t` (`2298-2302`).
  - `snprintf(warning_msg, sizeof warning_msg, ..., g->vmname)` (`2267-2277`) uses a constant format string into a 1024-byte buffer with 31-char max `g->vmname`.
- **`handle_configure_from_vm` (`xside.c:2397-2478`)**:
  - Clamps `uint32_t width/height` to `MAX_WINDOW_WIDTH`/`MAX_WINDOW_HEIGHT` (`2416-2419`), enforces `VERIFY(width > 0 && height > 0)` (`2422`), clamps `int32_t x/y` to `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` / `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]` (`2423-2426`).
- **Format strings**: All `fprintf`/`snprintf` calls (`1788, 1824, 1859, 1887, 1898, 1966, 1996, 2034, 2075, 2136, 2142, 2192, 2251, 2267, 2306, 2334, 2356, 2378, 2406`) use compile-time constant format strings.
- **Struct padding / cross-domain stack leaks**:
  - Checked all outbound vchan structs serialized in chunk: `msg_hdr` (12B, 3x `uint32_t`), `msg_keypress` (20B, 5x 32-bit), `msg_button` (20B, 5x 32-bit), `msg_configure` (20B, zero-initialized `{0}` at `2047`), `msg_crossing` (28B, 7x 32-bit), `msg_motion` (16B, 4x 32-bit), `msg_focus` (12B, 3x 32-bit), `msg_clipboard_image` (8B, designated initializer at `1877`), and `keys[32]` (`2490, 2551`, filled by `XQueryKeymap`). Zero padding holes and all fields initialized.

## (b) Shared Memory & Double-Fetch

- No direct Xen grant-page or X11 SHM pixel-buffer dereferences occur inside `xside.c:1766-2566`.
- **Shared lock contention with X11 SHM (`LEAD Q44-G-0009-03`)**: `is_special_keypress` (`1822, 1842-1917`) uses the same system-wide `/run/qubes/appviewer.lock` (`inter_appviewer_lock`) that `qubes_xcb_send_xen_fd` (`3991`) uses to protect `g->shm_args` when attaching window SHM segments for every running qube. Holding this lock across untimed `run_clipboard_rpc` `waitpid()`, GuiVM `policy.EvalGUI`, and `write_data`/`double_buffer_append` `xmessage` allows a compromised qube to freeze SHM window attachment and clipboard operations for all other qubes.
- **Clipboard file TOCTOU (`1842-1917`)**: `get_clipboard_xevent_timestamp`, `clipboard_holds_image`, `evaluate_clipboard_policy`, and `get_qubes_clipboard*` all execute under `inter_appviewer_lock(g, 1)`, preventing inter-process races on clipboard files and metadata.
- **Stale X11 property (`LEAD Q44-G-0009-02`)**: `moveresize_vm_window` (`2117-2124`) reads `_NET_FRAME_EXTENTS` left by the WM on a withdrawn window and applies it after the window becomes unframed (`override_redirect=1`).

## (c) Path, Filename & Filesystem Safety

- No VM-supplied filenames, paths, or symlinks are handled in `xside.c:1766-2566`. All files touched directly or via callees (`QUBES_CLIPBOARD_FILENAME`, `.image`, `.metadata`, `.source`, `/run/qubes/appviewer.lock`) are hardcoded paths under `/var/run/qubes` or `/run/qubes`. Clean.

## (d) Protocol Framing & Escaping

- Inbound vchan handlers in chunk (`handle_cursor` at `1770`, `handle_configure_from_vm` at `2397`) have exact message lengths checked in `handle_message` via `CHECK_LEN` (`4374`, `4335`) before `read_struct`.
- Outbound `MSG_CLIPBOARD_DATA_IMAGE` (`1883-1891`) sets `hdr.untrusted_len = len + sizeof(img)` matching `real_write_message(hdr, img)` + `write_data(data, len)`; however, `write_data` hits `BUFFER_SIZE_MAX` (`10 MB`) for valid images >10 MB (`LEAD Q44-G-0009-04`).
- Outbound legacy `MSG_CLIPBOARD_DATA` (`1907-1911`) correctly places `len` in `hdr.window` for protocol < 1.2 and `remote_winid` otherwise.
- No shell, regex, glob, XML, or desktop-file escaping occurs in chunk; `validate_override_redirect` passes `g->vmname` into a libnotify notification string (`2267-2277`).

## (e) Command & Option Injection

- `VERIFY()` (`1779, 1782, 2422`) calls `ask_whether_verify_failed()` (`154-225`), which uses `execlp`/`execl` with fixed binaries (`kdialog`, `zenity`, `qvm-kill`) and compile-time condition strings plus dom0-trusted `g->vmname`.
- `is_special_keypress` (`1822, 1896`) calls `fetch/paste_qubes_clipboard_using_qrexec` -> `run_clipboard_rpc` (`1184-1255`), which uses `execl` with `-d <domid>` (dom0) or `-- <vmname>` (GuiVM) — properly terminated, no shell.
- `double_buffer_append()` (`double-buffer.c:56, 67`), reachable from `is_special_keypress` (`1891, 1912`), invokes `system("/usr/bin/xmessage ...")` with a hardcoded string (no injection, but blocks synchronously while holding `inter_appviewer_lock`, see `LEAD Q44-G-0009-03`).

## (f) Policy, Authorization & State Machine

- **Unfiltered dom0 `XQueryKeymap()` sent over vchan (`LEAD Q44-G-0009-01`)**:
  - `process_xevent_crossing` (`2489-2495`) calls `XQueryKeymap(g->display, keys)` and transmits all 256 physical key states as `MSG_KEYMAP_NOTIFY` on every `EnterNotify`, without checking `ev->focus` or masking to keys previously sent to this qube. Under default click-to-focus Xfce, an untrusted qube can trigger `EnterNotify` on a stationary pointer (e.g., via a small `override_redirect=1` popup or unfocused normal window) while `dom0` or a higher-trust qube (`vault`) retains keyboard focus.
  - `process_xevent_focus` (`2550-2556`) similarly transmits the unfiltered global `XQueryKeymap()` bitmap on `FocusIn`, leaking keys pressed in dom0/another qube and still held across focus entry.
  - With `ebuf_max_delay > 0` (`3208-3217`), both `EnterNotify` and `FocusIn` are queued and run `XQueryKeymap()` at dequeue time, sampling live dom0/victim keystrokes pressed *after* pointer/focus already left the untrusted qube.
- **Override-redirect frame-extents bypass (`LEAD Q44-G-0009-02`)**:
  - `validate_override_redirect` (`2260-2325`) and `map_vm_window` (`2089-2096`) correctly enforce QSB-072/073/132 transition locking (`is_mapped || map_request_pending || local_frame_winid`), docked exclusion, disable flag, and 90% work-area cap.
  - However, once a previously framed window is withdrawn (`local_frame_winid == 0`) and remapped with `override_redirect=1`, `moveresize_vm_window` (`2114-2129`) still reads stale `_NET_FRAME_EXTENTS` and subtracts `frame_extents[0]`/`frame_extents[2]`, pushing the popup past `force_on_screen` limits (hiding left/top colored borders off-screen and covering the dom0 top panel).
- **Clipboard policy (`is_special_keypress:1864-1870`)**: Distinguishes text vs image clipboard (`clipboard_holds_image`) and enforces `evaluate_clipboard_policy(g, is_image)` before pasting.
- **Docked tray focus (`process_xevent_button:2000-2005`)**: Calls `XSetInputFocus` only when the user physically clicks (`ButtonPress`) a docked tray icon (known functional UX issue `qubes-issues#10206`, no unassisted focus steal).

## (g) Network & Firewall

- Not applicable: `qubes-gui-daemon/gui-daemon/xside.c` handles local X11 display and Xen vchan GUI protocol only; it contains no network interfaces, firewall rules, routing, conntrack, or DNS logic.

## (h) Error Paths & Resource Exhaustion

- **Global `inter_appviewer_lock` starvation (`LEAD Q44-G-0009-03`)**: `is_special_keypress` (`1822, 1842-1917`) holds `/run/qubes/appviewer.lock` across untimed `qrexec_clipboard` RPC `waitpid()`, GuiVM `policy.EvalGUI`, and `write_data`/`double_buffer_append` `xmessage`.
- **Target `qubes-guid` termination on >10 MB clipboard image paste (`LEAD Q44-G-0009-04`)**: `is_special_keypress` (`1881-1892`) sends up to 32 MiB (default) / 64 MiB (max) images through `double_buffer_append` (`BUFFER_SIZE_MAX = 10,000,000`), terminating the destination qube's `qubes-guid`.
- **Unchecked `XTranslateCoordinates` return (`process_xevent_configure:2353`)**: Does not check boolean return before using `x, y`; managed windows are created on `g->root_win` (same screen), so failure occurs only if the window is already gone (fatal X11 error).
- **Dead docked branch in `moveresize_vm_window` (`2130-2134`)**: Translates `root_win -> local_winid` instead of parent, unreachable because docked windows are blocked from `moveresize_vm_window` by callers (`2437, 3853, 2286`).
- **Missing `XFree` on malformed `_NET_FRAME_EXTENTS` (`moveresize_vm_window:2121-2129`)**: Leaks Xlib buffer if `ret == Success && nitems != 4`.
- **`dump_mapped` (`1959-1974`)**: Guarded by `#ifdef DEBUG`, not built by `gui-daemon/Makefile`.

## (i) Historical QSB & Duplicate Check

Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-011 / QSB-013 / QSB-127** (clipboard truncation, timing, stale copy injection): Mitigations present and intact in `is_special_keypress` (`1842-1863`) and `handle_clipboard_data*`.
- **QSB-026 / QSB-072 / QSB-073 / QSB-128 / QSB-132** (`override_redirect` border and managed-window state confusion; `QubesOS/qubes-gui-daemon#193` merged 2026-12-17): Managed-to-override-redirect transition lock is present in `validate_override_redirect` (`2294-2296`) and `map_vm_window` (`2089-2096`), but stale `_NET_FRAME_EXTENTS` in `moveresize_vm_window` (`2114-2129`) remains unfixed in both `r44` and `r43` (tracked as `ADV:23` / `H03-02`, not submitted upstream).
- **`GUID-01` / `EXP-INPUT-DIV-XORG-X11-01`** (`tracker/docs/audits/input-diversion-2026-12-18.md`, unverified by second model family, not yet fixed or submitted upstream): Unfiltered `XQueryKeymap()` -> `MSG_KEYMAP_NOTIFY` in `process_xevent_crossing` (`2489-2495`) and `process_xevent_focus` (`2550-2556`), plus sibling `process_xevent_xembed` (`2962-2969`), present in both `r44` and `r43`.
- **`entry-points-2026-12-17.md`** ("A qube can hold the shared GUI lock", tracker-only, not yet fixed or submitted upstream): Global `inter_appviewer_lock` held across untimed `qrexec_clipboard` RPC and `write_data`/`xmessage` in `is_special_keypress` (`1822, 1842-1917`), present in both `r44` and `r43`.
- **`QubesOS/qubes-gui-daemon#190`** (open PR): `BUFFER_SIZE_MAX` (`10 MB`) vs 32/64 MiB clipboard images pasted in `is_special_keypress` (`1881-1892`), present in `r44` only (protocol 1.9 not in `r43`).
