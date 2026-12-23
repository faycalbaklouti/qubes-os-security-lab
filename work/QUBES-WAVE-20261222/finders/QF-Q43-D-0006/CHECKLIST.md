# Bug-Class Sweep Checklist — Chunk Q43-D-0006

Chunk: `Q43-D-0006` (`r43`, class `R43D`)
File: `qubes-gui-daemon/gui-daemon/xside.c:2686-3577` (892 lines, 21 functions)
Comparison tree: `r44` `qubes-gui-daemon/gui-daemon/xside.c:2940-3831` (byte-for-byte identical across all 892 lines)

---

## a. C Memory & Integer Safety

- **Buffer overflows / underflows & NUL termination**:
  - `validate_utf8_char` (`xside.c:3111-3192`) and `sanitize_string_from_vm` (`xside.c:3196-3213`): Callers (`handle_wmname:3227`, `handle_wmclass:3277,3279`) force NUL termination at the last byte of fixed-size struct fields (`data[127]`, `res_class[63]`, `res_name[63]`). Every multi-byte branch of `validate_utf8_char` checks that each continuation byte is in `0x80..0xBF` (or narrower) before advancing further, so `0x00` terminates validation immediately without out-of-bounds read.
  - Functional bug (fails closed): `validate_utf8_char` `case 0xF4:` (`xside.c:3175-3181`) omits `total_size = 4;`, so valid `U+100000..U+10FFFF` sequences return `0` and are replaced with `'_'` by `sanitize_string_from_vm`. Already recorded in tracker (`entry-points-2026-12-17.md`, `audit/phase1/gui-daemon.md`).
  - `handle_wmname` (`xside.c:3221-3241`): `buf` has size `128 + 32 + 3 = 163` bytes; `"[%s] %s"` writes at most `1 + 31 + 2 + 127 + 1 = 162` bytes via `snprintf`. The `U+2026` replacement (`xside.c:3230-3234`) guards `name_len > 3` before comparing and overwriting the final 3 bytes with `"..."` (3 bytes + NUL). Safe.
  - `handle_wmclass` (`xside.c:3262-3282`): `res_class`/`res_name` buffers are `64 + 32 + 3 = 99` bytes; `"%s:%s"` writes at most `31 + 1 + 63 + 1 = 96` bytes via `snprintf`. Safe.
  - `handle_wmflags` (`xside.c:3393-3416`): `Atom state_list[10]` receives at most 3 entries (`wm_state_maximized_vert`, `wm_state_maximized_horz`, `wm_state_demands_attention`). Safe.
- **Integer overflow / truncation / signedness**:
  - `ebuf_current_time_ms` (`xside.c:2762-2769`): 64-bit `int64_t` millisecond calculation (`spec.tv_sec * 1000LL + spec.tv_nsec / 1000000LL`). No overflow.
  - `ebuf_random_delay` (`xside.c:2772-2797`): Guards `lower_bound >= upper_bound` before computing `maxval = upper_bound - lower_bound + 1` (with `upper_bound <= 5000` enforced at `xside.c:4819`). Rejection sampling at `xside.c:2793` avoids modulo bias. Minor bug: if `getrandom()` fails on the first iteration (`xside.c:2790-2792`), `continue` jumps to the `while (...)` condition testing uninitialized `ebuf_rand_data.val`; not guest-triggerable (`events_max_delay` defaults to 0 and Linux 4-byte urandom reads do not fail post-boot except on signal).
  - `ebuf_queue_xevent` (`xside.c:2819-2831`): `min(max(g->ebuf_prev_release_time - current_time, 0), g->ebuf_max_delay)` promotes to `int64_t` on LP64 and stays in `[0, ebuf_max_delay]`; overflow guard at `xside.c:2827` prevents `current_time + random_delay` signed overflow.
  - `handle_shmimage` (`xside.c:2973-2990`): Passes `uint32_t width`/`height` to `do_shm_update` `int` parameters; values `>= 0x80000000` become negative and are rejected at `xside.c:2331`, and remaining values are clamped to `[0, vm_window->width/height]` (`<= 16384`/`6144`).
  - `handle_create` (`xside.c:3014-3023`): `VERIFY((int)untrusted_crt.width >= 0 && (int)untrusted_crt.height >= 0)` rejects values `>= 0x80000000` before clamping to `MAX_WINDOW_WIDTH`/`MAX_WINDOW_HEIGHT`; `x`/`y` clamped to `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` / `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]`. Note: `width == 0 || height == 0` passes `VERIFY` and triggers X11 `BadValue` self-exit of that VM's own `qubes-guid` (self-DoS only).
  - `handle_wmhints` (`xside.c:3306-3356`): Unsigned `uint32_t` fields are checked against `MAX_WINDOW_WIDTH` (16384) / `MAX_WINDOW_HEIGHT` (6144) before assignment to `int` fields of zeroed `XSizeHints`. `width_inc`/`height_inc == 0` and `min > max` are accepted, but `xfwm4` clamps resize increments to `>= 1` and ignores inverted min/max.
  - **LEAD (`Q43-D-0006-02`)**: `restack_windows` (`xside.c:3536`) calls `XQueryTree(g->display, g->root_win, ...)` where the X11 protocol reply field `xQueryTreeReply.nChildren` (`/usr/include/X11/Xproto.h:483`) is `CARD16` (16-bit), while `handle_create` (`xside.c:2995-3053`) allows an untrusted qube to create `>= 65,536` unmapped direct children of `g->root_win`.
- **Format strings**:
  - Checked all `fprintf` and `snprintf` calls across `xside.c:2686-3577`: all format strings are compile-time string literals. Minor cosmetic `%d` with `uint32_t` in `handle_wmhints:3313,3326,3337,3348` and `handle_shmimage:2981`.
- **Uninitialized memory / cross-domain leaks**:
  - `process_xevent_xembed` (`xside.c:2709-2721`): `hdr` (`type`, `window`, `untrusted_len` set by `write_message`), `k` (`type`, `mode`, `detail`), and `keys[32]` (filled by `XQueryKeymap`) have no padding bytes or uninitialized fields.
  - `handle_destroy` (`xside.c:3099-3104`): `delete_id` uses designated initializers for all 3 `uint32_t` fields.
  - `dock_window` (`xside.c:2738`), `handle_wmhints` (`xside.c:3299`), `handle_wmflags` (`xside.c:3442`): properly `memset` X11 structs to 0 before use.
  - Minor local uninitialized risk: `handle_wmname` (`xside.c:3219,3246-3254`) does not initialize `text_prop` or check `Xutf8TextListToTextProperty()` return value (with `XUTF8StringStyle` on sanitized ASCII/UTF-8, only OOM fails, not guest-triggerable); `restack_windows` (`xside.c:3530-3536`) leaves `children_list` and `children_count` uninitialized and does not check `XQueryTree()` return value (if `_XReply` fails without terminating, `XQueryTree` returns 0 without setting `*children = NULL`).
- **Use-after-free / double-free**:
  - `handle_destroy` (`xside.c:3078-3107`): Calls `check_window_references` (`xside.c:3059-3074`) to clear all `iter_window->transient_for` pointers referencing `vm_window`, removes `vm_window` from both `remote2local` and `wid2windowdata`, clears `g->screen_window` if matching, detaches SHM via `release_mapped_mfns`, sends `MSG_DESTROY` ack before `free(vm_window)`. `ebuf_head` stores `XEvent` by value (only `Window` XID, re-looked up via `CHECK_NONMANAGED_WINDOW` on release), so destroying a window while events are buffered does not cause UAF.
  - `ebuf_release_xevents` (`xside.c:2928-2947`): Copies `XEvent` by value before calling `process_xevent_core` (which never mutates `ebuf_head`), then removes and frees `current_ebuf_entry`. No UAF.
- **Partial read/write on vchan**:
  - `read_struct` / `write_struct` / `write_message` wrap `read_data` / `write_data` (`gui-common/txrx-vchan.c`), which loop until the full byte count is transferred or exit on EOF; `handle_message` (`xside.c:4051-4118`) enforces exact `CHECK_LEN` for every fixed-size message handler in this chunk (`MSG_CREATE`, `MSG_DESTROY`, `MSG_SHMIMAGE`, `MSG_WMNAME`, `MSG_WMCLASS`, `MSG_WINDOW_HINTS`, `MSG_WINDOW_FLAGS`).

## b. Shared Memory & Double-Fetch

- `handle_shmimage` (`xside.c:2973-2990`): Does not touch guest SHM pages directly; validates mapped/docked state and delegates to `do_shm_update` (`xside.c:2319-2550`), which clamps rectangle coordinates and instructs Xorg via `xcb_shm_put_image` to copy from guest-backed grant pages into the X11 window while redrawing the colored border outside the guest image region (QSB-128 fix already present in `r43`).
- `handle_destroy` (`xside.c:3089`): Calls `release_mapped_mfns()` (`xcb_shm_detach`) before freeing `vm_window`.
- **Cross-qube X11 TOCTOU (`LEAD Q43-D-0006-03`)**: `restack_windows` (`xside.c:3536-3555`) -> `should_keep_on_top` (`xside.c:3492-3521`) enumerates all direct children of `g->root_win` (including other qubes' windows) and calls `XGetWindowAttributes(g->display, window, &attr)` on each. Because `XGetWindowAttributes` sends two X11 requests (`X_GetWindowAttributes` then `X_GetGeometry`), if another qube destroys `window` between the two requests, `X_GetGeometry` returns `BadDrawable`, which libX11's async handler does not swallow when `X_GetWindowAttributes` succeeded, and `x11_error_handler` (`xside.c:250-277`) does not ignore, fatally terminating the victim qube's `qubes-guid`.

## c. Path, Filename & Filesystem Safety

- No filesystem or path operations exist in `xside.c:2686-3577`. (Not applicable; checked every line of the chunk.)

## d. Protocol Framing & Escaping

- `sanitize_string_from_vm` (`xside.c:3196-3213`): Under default settings (`allow_utf8_titles = 0`, `xside.c:4662` and `guid.conf:52`; always `0` for `handle_wmclass:3278,3280`), strictly allows only printable ASCII `0x20..0x7E`, replacing control bytes (`CR`, `LF`, `ESC`, `DEL`, etc.) and non-ASCII bytes with `'_'`.
- Opt-in caveat (not default): When `allow_utf8_titles = 1`, `validate_utf8_char` (`xside.c:3111-3192`) accepts all valid RFC 3629 UTF-8 code points `>= U+0080`, including C1 controls (`U+0080..U+009F`) and Unicode BiDi override/isolate characters (`U+202A..U+202E`, `U+2066..U+2069`). Noted in tracker (`EXP-U38` `P02u`), not reachable under Qubes OS defaults.
- `handle_wmclass` (`xside.c:3281-3282`): Unconditionally prefixes both `res_class` and `res_name` with `"%s:"` (`g->vmname`), preventing an untrusted VM from forging a dom0 `WM_CLASS` such as `"xscreensaver"` or `"xfce4-screensaver"` to match `should_keep_on_top` (`xside.c:3512`).
- `handle_wmname` (`xside.c:3238-3253`): Sets both legacy `WM_NAME`/`WM_ICON_NAME` and `_NET_WM_NAME`/`_NET_WM_ICON_NAME` (`UTF8_STRING`) using sanitized `buf`.

## e. Command & Option Injection (Shell / C / Python)

- No `system()`, `popen()`, `exec*()`, or shell invocation exists inside `xside.c:2686-3577`. (`VERIFY` at `xside.c:3014,3380` calls `ask_whether_verify_failed` at `xside.c:154`, which uses `execlp`/`execl` with fixed literal arguments and validated `g->vmname`.)

## f. Policy, Authorization & State Machine

- **LEAD (`Q43-D-0006-01`, known open PR #201 / ADV:43 / ADV:90 / ADV:91 — unmerged in both `r43` and `r44`)**:
  - `restack_windows` (`xside.c:3549-3555, 3576`) breaks out of the bottom-to-top `children_list` scan as soon as `children_list[i] == vm_window->local_winid`, returning `goal_pos = -1` whenever `vm_window` is already stacked below an active screen locker (e.g., created before screen lock, or remapped via `MSG_UNMAP` + `MSG_MAP` after a first `MSG_MAP` pushed it below the locker). `handle_map` (`xside.c:3633-3637`) treats `-1` as "no screensaver active" and calls `XRaiseWindow()`, raising the untrusted qube's override-redirect window above the active lock screen.
  - `should_keep_on_top` (`xside.c:3500-3516`) checks only `attr.override_redirect && attr.map_state == IsViewable` against `g->screensaver_names` (default `"xscreensaver"` at `xside.c:4650`, omitting Qubes 4.3's default `xfce4-screensaver` and excluding non-override-redirect dom0 dialogs such as the qrexec policy prompt).
- `handle_wmflags` (`xside.c:3372-3488`): Enforces `g->allow_fullscreen` (`0` by default) on both unmapped (`xside.c:3398-3410`) and mapped (`xside.c:3453-3471`) paths by converting fullscreen requests into maximize requests; unmapped path cannot set `WINDOW_FLAG_FULLSCREEN` directly without `g->allow_fullscreen`. Minor functional bug at `xside.c:3476`: checks `msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION` instead of `flags_all & WINDOW_FLAG_DEMANDS_ATTENTION`, making unsetting `DEMANDS_ATTENTION` on mapped windows a no-op.
- `handle_create` (`xside.c:3024-3052`): Enforces `validate_override_redirect` and `force_on_screen` for override-redirect windows; ignores untrusted `parent` (`xside.c:3026`).
- `check_window_references` (`xside.c:3059-3074`): Functional bug at `xside.c:3069` passes `vm_window->local_winid` (the window being destroyed) instead of `iter_window->local_winid` to `XDeleteProperty(..., XA_WM_TRANSIENT_FOR)`, leaving a stale `WM_TRANSIENT_FOR` X11 property on `iter_window` while clearing `iter_window->transient_for = NULL`. Already documented in tracker (`entry-points-2026-12-17.md`, `audit/phase1/gui-daemon.md` F8); no cross-boundary security impact (`xfwm4` treats an unknown transient-for XID as none, and `iter_window` belongs to the same qube).
- `dock_window` / `dock_all_windows` / `process_xevent_xembed` (`xside.c:2689-2759`): `handle_dock` (`xside.c:3673-3685`) rejects mapped windows and clears `override_redirect` before docking; `process_xevent_xembed` only acts on `CHECK_NONMANAGED_WINDOW` matches from local X11 `_XEMBED` ClientMessages.

## g. Network & Firewall

- Not applicable: `xside.c` is a local X11/vchan GUI daemon with no networking or firewall rules.

## h. Error Paths & Resource Exhaustion

- **LEAD (`Q43-D-0006-02`, NEW)**: `handle_create` (`xside.c:2995-3053`) enforces **no limit** on the number of windows a VM can create (`guid.conf:67` documents `# windows_count_limit = 500;`, but `windows_count` was removed from `Ghandles` in 4.1.20 and never enforced). An untrusted qube can create tens of thousands (`>= 65,536`) of unmapped direct children of `g->root_win`:
  1. Forces every other qube's `qubes-guid` to execute `O(N)` synchronous `XGetWindowAttributes()` round trips in `restack_windows()`/`should_keep_on_top()` whenever any other qube maps an override-redirect popup (menu/tooltip), freezing other qubes' GUIs and saturating dom0 Xorg CPU.
  2. At `>= 65,536` root children, triggers X11's `xQueryTreeReply.nChildren` 16-bit `CARD16` overflow in `XQueryTree(g->display, g->root_win, ...)` (libX11 reads only `(uint16_t)nChildren * 4` bytes, desynchronizing the X11 stream and crashing victim `qubes-guid` and dom0 X11 clients, or hitting fatal `exit(1)` on `BadAlloc`), and at `65,537` (`nChildren == 1`) omits active screensavers from `children_list`.
  3. Consumes unbounded dom0 Xorg memory (amplified up to 64 KiB/window when `-i /path/to/icon.png` loads `g->icon_data`).
- **LEAD (`Q43-D-0006-03`, NEW)**: `should_keep_on_top` (`xside.c:3500`) calls `XGetWindowAttributes()` on other qubes' windows; the unhandled `X_GetGeometry` `BadDrawable` error path in `x11_error_handler` (`xside.c:250-277`) causes fatal `exit(1)` of a victim qube's `qubes-guid` if the target window is destroyed between the two pipelined requests.
- `handle_create` (`xside.c:3000-3015`): Allocates `vm_window` before `VERIFY(...)`, leaking ~120 bytes if the dom0 user clicks "Ignore" on the verification alert dialog (already recorded as non-security F7 in `fuzzing-qemu-qrexec-gui-2026-12-13.md`).
- `ebuf_queue_xevent` (`xside.c:2800-2835`): Unbounded `malloc` queue while opt-in `events_max_delay > 0` (off by default; bounded by 5 s window; only affects that VM's `qubes-guid`).

## i. Historical QSB & Duplicate Check

Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-026, QSB-072, QSB-073, QSB-128, QSB-132** (`qubes-gui-daemon#193`): Override-redirect border bypasses and managed->OR state confusion. Fixes (`do_shm_update` border calculation before image clamp, `validate_override_redirect` checking `is_mapped || map_request_pending || local_frame_winid`, `XWithdrawWindow` in `handle_unmap`) are present in `r43`.
- **ADV:43 / `QubesOS/qubes-gui-daemon#201`** (open, unmerged in `r43` and `r44`): Covers `LEAD Q43-D-0006-01` (`restack_windows` early break + `screensaver_names` missing `xfce4-screensaver`).
- **ADV:90 / ADV:91 / `QubesOS/qubes-issues#6768`**: Covers `should_keep_on_top` allowing override-redirect popups over focused non-OR dom0 qrexec confirmation prompts.
- **ADV:23 / `fuzzing-qemu-qrexec-gui-2026-12-13.md` (F5, F7) / `entry-points-2026-12-17.md` / `audit/phase1/gui-daemon.md` (F8)**: Already record `handle_create` VERIFY-ignore leak (F7), `check_window_references` wrong-window `XDeleteProperty` (F8), `validate_utf8_char` `0xF4` fail-closed bug, and `EXP-U38` `P02u` opt-in UTF-8 display-safety gap.
- **NEW (0 prior hits in `history.tsv` or `ref/tracker/`)**:
  - `LEAD Q43-D-0006-02`: Unbounded `handle_create` root-window flooding -> cross-qube `restack_windows` `O(N)` DoS + `XQueryTree` `CARD16 nChildren` overflow/desync crash + lock-screen check bypass.
  - `LEAD Q43-D-0006-03`: Unhandled `X_GetGeometry` `BadDrawable` error inside `should_keep_on_top`'s `XGetWindowAttributes()` call allowing cross-qube `qubes-guid` fatal `exit(1)` crash race.
