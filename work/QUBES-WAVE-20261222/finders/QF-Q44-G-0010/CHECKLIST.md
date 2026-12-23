# Bug-Class Checklist Sweep: Q44-G-0010

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:2567-3446` (tree `r44`, class `G`, 880 lines, 19 functions).
Comparison tree `r43`: byte-for-byte identical at `qubes-gui-daemon/gui-daemon/xside.c:2313-3192`.

## a. C memory and integer safety

- **`do_shm_update` (`xside.c:2573-2803`)**:
  - Checked `untrusted_x/y/w/h` narrowing from `struct msg_shmimage` (`int32_t`, `int32_t`, `uint32_t`, `uint32_t` in `handle_shmimage:3242-3243`) to `int`. Values `>= 0x80000000` become negative and are rejected at `xside.c:2585`.
  - Checked window-bounds clamping (`2602-2610`), `right`/`bottom` border clipping (`2646-2685`), and `XDrawRectangle` bounds (`2797-2801`). Because `MAX_WINDOW_WIDTH == 16384` and `MAX_WINDOW_HEIGHT == 6144`, `x + w`, `y + h`, `width - 1 - 2*i`, and `vm_window->x + x` cannot overflow `int` or `int16_t`/`uint16_t` arguments to `put_shm_image`.
  - Checked `g->screen_window` clamping algebra (`2718-2765`): if `x` becomes negative at line 2750 (`g->screen_window->image_width - vm_window->x < 0`), then `w` at line 2759 becomes `min(w, 0) == 0`, so `put_shm_image` at line 2784 is skipped. When `w > 0 && h > 0`, `src_x = vm_window->x + x >= 0`, `src_x + w <= g->screen_window->image_width`, and `dst_x = x` remains inside `[image_padding, right_allowed]`.
  - Noted non-security abort edge case: `xside.c:2595-2598` asserts `vm_window->x/y` in `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` / `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]`, while `process_xevent_configure:2369-2370` (outside chunk) assigns `vm_window->x/y` without clamping after `moveresize_vm_window:2122-2123` subtracts stale `_NET_FRAME_EXTENTS` on an unmapped window, which can trip `assert()` and abort only that qube's own `qubes-guid`.
- **`process_xevent_mapnotify` (`xside.c:2816-2853`)**:
  - **FINDING (LEAD Q44-G-0010-02)**: `struct msg_map_info map_info;` at `xside.c:2841` never initializes `map_info.transient_for` (4 bytes at offset 0). `write_message(g->vchan, hdr, map_info)` at `xside.c:2845` sends all 8 bytes verbatim over vchan to the untrusted guest, leaking 4 bytes of dom0/GuiVM stack residue.
  - Checked serial comparison at `xside.c:2822`: `(long)(ev->serial - vm_window->map_request_serial) >= 0` handles unsigned wraparound safely on 64-bit LP64.
- **`process_xevent_propertynotify` (`xside.c:2870-2939`)**:
  - Checked `struct msg_hdr` and `struct msg_window_flags` at `xside.c:2932-2936`: all fields initialized, no padding.
  - Checked error-path bug at `xside.c:2890-2896`: `return;` is mistakenly inside `if (g->log_level > 0)`. Verified `qubes_get_all_atom_properties` (`xside.c:640-665`) sets `*items = 0` and `*state_list = NULL` before returning `false`, so fall-through when `log_level == 0` performs 0 loop iterations and calls `XFree(NULL)` (no OOB/UAF; functional error-path bug only).
- **`process_xevent_xembed` (`xside.c:2943-2978`)**:
  - Checked `hdr`, `keys[32]` (filled by `XQueryKeymap`), and `struct msg_focus k` (`type`, `mode`, `detail` all set; 12 bytes, no padding) at `xside.c:2963-2975`. Clean.
- **`dock_window` (`xside.c:2980-3003`)**:
  - `data[2]` fully initialized; `XClientMessageEvent msg` zeroed via `memset` at `xside.c:2992`. Clean.
- **`ebuf_current_time_ms` / `ebuf_random_delay` / `ebuf_queue_xevent` / `ebuf_release_xevents` (`xside.c:3016-3089, 3182-3201`)**:
  - Checked integer arithmetic: `ebuf_max_delay` is bounded to `[0, 5000]` at `xside.c:5107`, so `maxval` at `3041` is in `[2, 5001]` (no division by zero), `lower_bound` at `3073` promotes cleanly to `int64_t` on LP64, `3082` guards `int64_t` addition overflow, and `ebuf_next_timeout` at `3199` is strictly in `[1, 5000]`.
  - Noted minor C defect at `xside.c:3043-3047`: `if (randsize != sizeof(uint32_t)) continue;` inside `do { ... } while (ebuf_rand_data.val > ...)` jumps to the `while` condition with uninitialized `ebuf_rand_data.val` if `getrandom(..., 4, 0)` ever fails. On Linux, `getrandom` of <= 256 bytes from urandom (flags=0) is never interrupted once initialized, and `ebuf_max_delay` defaults to 0 (disabled).
- **`handle_create` (`xside.c:3249-3307`)**:
  - Checked `untrusted_crt.{x, y, width, height}` clamping (`3268-3277`). Noted `VERIFY((int)untrusted_crt.width >= 0 && (int)untrusted_crt.height >= 0)` allows `0`, which later fails `XCreateWindow` with fatal `BadValue` (self-termination of that qube's `qubes-guid`), and returning from `VERIFY` on user Ignore leaks the `calloc`'d `vm_window`.
- **`handle_destroy` (`xside.c:3332-3361`)**:
  - Checked list removal (`l` and `l2`), `g->screen_window` clearing (`3347-3348`), `check_window_references` clearing `iter_window->transient_for = NULL`, `MSG_DESTROY` ack struct initialization (`3352-3356`), and `free(vm_window)` (`3360`). No UAF or double-free in `qubes-guid`.
- **`validate_utf8_char` (`xside.c:3365-3446`)**:
  - Verified no out-of-bounds read past NUL terminator: caller (`sanitize_string_from_vm:3453`) checks `*untrusted_s != 0` and invokes `validate_utf8_char` only when `*untrusted_s >= 0x80`; every advance `untrusted_c++` stops immediately and returns `0` upon encountering `0x00`.
  - **FINDING (LEAD Q44-G-0010-05)**: `case 0xF4:` (`xside.c:3428-3435`) omits `total_size = 4;`, returning `0` for valid `U+100000..U+10FFFF` characters (fail-closed functional bug); see section `d` for security-relevant control/Bidi acceptance.

## b. Shared memory and double-fetch

- **`do_shm_update` (`xside.c:2573-2803`)** and **`handle_shmimage` (`xside.c:3227-3244`)**:
  - Guest controls the pixel contents inside Xen grant-mapped SHM pages (`vm_window->shmseg` / `g->screen_window->shmseg`) and can mutate pixel bytes concurrently with reads by Xorg (`put_shm_image`) or `trayicon.c`.
  - Checked whether `do_shm_update` reads any metadata or lengths from shared guest pages: it does not; all dimensions (`width`, `height`, `image_width`, `image_height`) live in `qubes-guid` private heap (`struct windowdata`), and `put_shm_image` only blits pixels inside Xorg.
  - Checked `trayicon.c` (`fill_tray_bg_and_update`, `tint_tray_and_update`): copies SHM once into a local Xorg `Pixmap` via `put_shm_image`, then reads pixel colors from the private `Pixmap` copy via `XGetImage`, avoiding TOCTOU on guest pages during mask/tint loops. (However, allocating that full `image_width x image_height` Pixmap per `MSG_SHMIMAGE` creates the amplification DoS recorded in LEAD Q44-G-0010-01.)

## c. Path, filename and filesystem safety

- No file paths, filesystem calls, symlinks, or temp files are accessed anywhere in `xside.c:2567-3446`. Clean.

## d. Protocol framing and escaping

- **Vchan message framing (`handle_shmimage:3231`, `handle_create:3266`, `handle_destroy:3357`, `process_xevent_mapnotify:2845`, `process_xevent_propertynotify:2936`, `process_xevent_xembed:2969,2975`)**:
  - Checked all incoming vchan reads against `handle_message:4319-4347` `CHECK_LEN(...)` guards (`MSG_CREATE` = `sizeof(struct msg_create)`, `MSG_DESTROY` = `0`, `MSG_SHMIMAGE` = `sizeof(struct msg_shmimage)`). Exact fixed-size structs; no variable-length framing issue in this chunk.
  - Checked all outgoing `write_message` / `write_struct` calls in this chunk: `write_message` sets `hdr.untrusted_len = sizeof(y)`, and `handle_destroy:3355` sets `delete_id.untrusted_len = 0`. Only `process_xevent_mapnotify:2841-2845` leaves `map_info.transient_for` uninitialized (LEAD Q44-G-0010-02).
- **UTF-8 sanitization (`validate_utf8_char`, `xside.c:3365-3446`)**:
  - **FINDING (LEAD Q44-G-0010-05)**: `validate_utf8_char` checks only RFC 3629 UTF-8 byte structure and fails to reject C1 control characters (`U+0080..U+009F`, including `U+009B` CSI) and Unicode bidirectional override/embedding/isolate characters (`U+202A..U+202E` such as RLO `U+202E`, `U+2066..U+2069`), as well as line/paragraph separators (`U+2028..U+2029`). In `qubes-gui-daemon`, `allow_utf8_titles` defaults to `0` (`xside.c:4935`), making this opt-in (`gui-allow-utf8-titles`), whereas the identical copied function in `qubes-app-linux-split-gpg/src/gpg-common.c:145-226` runs unconditionally on untrusted client arguments. Meanwhile `qubes-linux-utils/qrexec-lib/unicode.c` (`libqubes-pure`, already linked by `qubes-guid`) implements an explicit display-safe code-point allowlist (`qubes_pure_code_point_safe_for_display`).

## e. Command and option injection (Shell/C/Python)

- No shell invocations, `exec*`, `system`, `popen`, or external command execution occur in `xside.c:2567-3446`. Clean. (Note: `VERIFY` at `handle_create:3268` invokes `ask_whether_verify_failed` outside the chunk, which passes fixed constant condition string `__STRING(...)` and trusted `g->vmname` via `execlp`/`execl` with no shell.)

## f. Policy, authorization and state machine

- **Override-redirect & colored border state machine (`do_shm_update:2617-2689`, `process_xevent_mapnotify:2816-2853`, `handle_create:3278-3306`)**:
  - Checked border enforcement in `do_shm_update`: `override_redirect` and `is_docked` are mutually exclusive (`handle_dock:3936` clears `override_redirect`, `validate_override_redirect:2286` returns `0` when `is_docked`). Border pixels `[0..image_padding-1]` and `[W-image_padding..W-1]` match `XDrawRectangle` (`2797-2801`) exactly, and `width <= image_padding * 2` fills the entire window with `frame_gc`.
  - Checked `process_xevent_mapnotify:2822-2845`: the serial comparison at `2822` prevents an older `MapNotify` from clearing `map_request_pending` (QSB-132 fix). However, when `vm_window->is_mapped == 0` and `attr.map_state == IsViewable` on a non-docked window, line 2829 falls into the tray `else` branch without unmapping or setting `is_mapped = 1`, leaving `qubes-guid` thinking the window is unmapped while it is `IsViewable` on Xorg (documented under LEAD Q44-G-0010-02; on default `xfwm4`, `local_frame_winid != 0` still blocks `override_redirect` escalation, though non-reparenting WMs lack that guard).
- **Window `transient_for` reference cleanup (`check_window_references:3313-3328`)**:
  - **FINDING (LEAD Q44-G-0010-04)**: `xside.c:3323` calls `XDeleteProperty(g->display, vm_window->local_winid, XA_WM_TRANSIENT_FOR)` on the window being destroyed rather than on `iter_window->local_winid`, then sets `iter_window->transient_for = NULL`. `iter_window` permanently retains a dangling `XA_WM_TRANSIENT_FOR` X11 property pointing to the destroyed XID, and subsequent `handle_map:3864` skips `XDeleteProperty` because `iter_window->transient_for` is already `NULL`.
- **Event buffering state machine (`process_xevent:3204-3222`, `ebuf_queue_xevent:3054-3089`, `ebuf_release_xevents:3182-3201`)**:
  - Verified `TAILQ_INIT` is called in `main:5239`, `process_xevent_core` never re-enters `ebuf_release_xevents` or `ebuf_queue_xevent`, and queued `XEvent`s reference XIDs checked via `CHECK_NONMANAGED_WINDOW` on release (no UAF after `handle_destroy`).

## g. Network and firewall

- Not applicable to `qubes-gui-daemon/gui-daemon/xside.c` (no network sockets, routing, or nftables/iptables rules). Clean.

## h. Error paths and resource exhaustion

- **Docked tray-icon SHM amplification (`do_shm_update:2771-2776`, `handle_shmimage:3232`)**:
  - **FINDING (LEAD Q44-G-0010-01)**: `handle_shmimage:3232` allows `MSG_SHMIMAGE` on any `vm_window->is_docked != 0` window (including unembedded/unresized `is_docked == 1`), and `do_shm_update:2771-2776` dispatches to `tint_tray_and_update` (default `TRAY_TINT` mode, `xside.c:4945`) or `fill_tray_bg_and_update` (`TRAY_BACKGROUND`) with no maximum tray-icon size check. Each 28-byte `MSG_SHMIMAGE` triggers a full `image_width x image_height` (up to `16384x6144` = 384 MiB, or 64 MiB at `4096x4096`) `XCreatePixmap` + full `put_shm_image` + synchronous `XGetImage` + per-pixel HLS conversion + `XPutImage` inside dom0's shared single-threaded Xorg server, enabling cross-qube GUI freeze/OOM DoS.
- **Unbounded window creation (`handle_create:3249-3307`)**:
  - **FINDING (LEAD Q44-G-0010-03)**: Despite `gui-daemon/guid.conf:67` documenting `# windows_count_limit = 500;`, `handle_create` enforces no limit on total windows created by an untrusted guest. Each 36-byte `MSG_CREATE` allocates a `struct windowdata`, two `genlist` entries, and an Xorg `Window` with 10-13 properties (plus full `_NET_WM_ICON` copy if `g->icon_data != NULL`), allowing a compromised qube to exhaust dom0's shared Xorg memory (up to ~2M XIDs per client).
- **Error path in `process_xevent_propertynotify:2890-2896`**:
  - Misplaced `return;` inside `if (g->log_level > 0)` causes fall-through when `log_level == 0`; safe against memory corruption due to `qubes_get_all_atom_properties` zeroing outputs, but erroneously unsets `vm_window->flags_set`.
- **Error path in `handle_create:3268`**:
  - `VERIFY` returns without `free(vm_window)` if user clicks "Ignore" (minor leak requiring user interaction).

## i. Historical QSB and duplicate check

Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-026 (2016)**, **QSB-034 (2017)**, **QSB-072 (2021)**, **QSB-073 (2021)**, **QSB-128 (2026)**, **QSB-132 (2026)**: Checked colored border enforcement in `do_shm_update` (QSB-034, QSB-128), `override_redirect` / `is_docked` mutual exclusion (QSB-072), `force_on_screen` on `handle_create` (QSB-073), and `map_request_serial` / `map_request_pending` in `process_xevent_mapnotify` (QSB-132). All prior border-bypass fixes in this chunk hold; the remaining `process_xevent_mapnotify` non-docked `IsViewable` `else`-branch desync is mitigated on default `xfwm4` by `local_frame_winid != 0`.
- **QSB-011 (2014)**, **QSB-013 (2015)**, **QSB-127 (2026)**: Clipboard handling is outside chunk `Q44-G-0010`.
- **Tracker `23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md` (H03-03)**: Already documents the 4-byte uninitialized `map_info.transient_for` stack leak in `process_xevent_mapnotify` (LEAD Q44-G-0010-02), noting it was not yet submitted upstream and remains unfixed in both `r44` and `r43`.
- **Tracker `43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md`**: Noted only a missing `NULL` check on `XGetImage()` in `trayicon.c`, NOT the docked tray-icon SHM Xorg amplification DoS (LEAD Q44-G-0010-01).
- **New (not in `history.tsv` or `ref/tracker/`)**: LEAD Q44-G-0010-01 (docked trayicon Xorg amplification DoS), LEAD Q44-G-0010-03 (unbounded `MSG_CREATE` missing `windows_count_limit`), LEAD Q44-G-0010-04 (`check_window_references` wrong-window `XDeleteProperty`), and LEAD Q44-G-0010-05 (`validate_utf8_char` C1/Bidi acceptance and `0xF4` missing `total_size = 4`).
