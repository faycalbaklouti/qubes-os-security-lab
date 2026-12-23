# Second-Pass Bug-Class Checklist — Q43-D-0009

Chunk: `Q43-D-0009` (`trees/r43/qubes-gui-daemon/gui-daemon/xside.h:1-360`, 360 lines, 1 function: `put_shm_image`).

## a. C Memory & Integer Safety
- **Checked:**
  - `xside.h:278-305`: `ASSERT_HEIGHT_UNSIGNED`, `ASSERT_WIDTH_UNSIGNED`, `ASSERT_HEIGHT`, `ASSERT_WIDTH`, `#pragma GCC poison _w _h`. Each macro evaluates its argument once into a `__typeof__` temporary, enforces unsignedness at compile time (`static_assert((__typeof__(h))(-1) > 1)`), and poisons `_w`/`_h` to prevent macro-hygiene shadowing.
  - `xside.h:307-337`: `put_shm_image()` casts `vm_window->image_width` and `vm_window->image_height` (`int`) to `uint16_t`, and accepts `uint16_t src_x, src_y, w, h` and `int16_t dst_x, dst_y`. Verified against all 4 call sites (`xside.c:2526`, `xside.c:2530`, `trayicon.c:83`, `trayicon.c:252`) and upstream sanitization (`handle_mfndump` at `xside.c:3869-3905`, `handle_window_dump` at `xside.c:3989-4008`, `do_shm_update` at `xside.c:2327-2536`).
    - `MAX_WINDOW_WIDTH` (`16384`) and `MAX_WINDOW_HEIGHT` (`6144`) (`qubes-gui-common/include/qubes-gui-protocol.h:102-103`) are both `<= INT16_MAX (32767)` and `<= UINT16_MAX (65535)`.
    - Backing segment size checks `num_mfn * 4096 < image_width * image_height * 4 + off` (`xside.c:3899-3900`, max `402,657,279 < INT_MAX`) and `img_data_size < (size_t)(image_width * image_height * 4)` (`xside.c:4001-4003`, max `402,653,184 < INT_MAX`) cannot overflow.
    - In `do_shm_update` (`xside.c:2449-2516`), clamping guarantees that whenever `w > 0 && h > 0` (the gate for all 4 call sites):
      - Per-window SHM (`xside.c:2526`): `0 <= x < image_width <= 16384`, `0 <= y < image_height <= 6144`, `1 <= w <= image_width - x`, `1 <= h <= image_height - y`.
      - Screen-window SHM (`xside.c:2530`): `0 <= x <= 16384`, `0 <= y <= 6144`, `0 <= vm_window->x + x < screen_window->image_width <= 16384`, `0 <= vm_window->y + y < screen_window->image_height <= 6144`, `1 <= w <= screen_window->image_width - (vm_window->x + x)`, `1 <= h <= screen_window->image_height - (vm_window->y + y)`. (If line `xside.c:2496` or `2501` ever clamps `x` or `y` to a negative value, lines `2505`/`2509` force `w <= 0` or `h <= 0`, preventing `put_shm_image` from being called.)
      - Tray icon paths (`trayicon.c:83, 252`): called only when `w > 0 && h > 0` and `vm_window->shmseg != QUBES_NO_SHM_SEGMENT`, so `1 <= image_width <= 16384` and `1 <= image_height <= 6144`, matching `XCreatePixmap(..., image_width, image_height, 24)`.
    - No integer truncation, sign-wrap, buffer overflow, format string, UAF, double-free, or cross-domain uninitialized-padding leak (`struct windowdata`, `struct _global_handles`, `struct clipboard_metadata`, `struct extra_prop`, `struct ebuf_entry`, `union ebuf_rand` are strictly dom0/GuiVM-internal and never transmitted raw over vchan).
  - `xside.h:207, 343`: `char vmname[32]` matches Qubes 31-byte maximum qube name + NUL (enforced at `xside.c:4548`).
  - `xside.h:358`: `QUBES_NO_SHM_SEGMENT ((xcb_shm_seg_t)-1)` (`0xFFFFFFFFU`) cannot collide with any valid 29-bit X11 XID, and `qubes_xcb_send_xen_fd` (`xside.c:3730`) aborts if `xcb_generate_id` returns it.
- **Result:** Clean.

## b. Shared Memory & Double-Fetch
- **Checked:**
  - `xside.h:127-129, 202-204, 307-337`: `put_shm_image()` submits `xcb_shm_put_image` referencing `vm_window->shmseg` (backed by Xen MFNs or grant refs mapped `PROT_READ` into dom0/GuiVM Xorg via `shmoverride.c:103, 121`).
  - All geometry/bounds parameters (`image_width`, `image_height`, `src_x`, `src_y`, `w`, `h`, `dst_x`, `dst_y`, `shmseg`) reside in dom0/GuiVM private heap memory (`struct windowdata`), never inside guest-shared pages.
  - Concurrent guest writes to mapped grant/MFN pages during `xcb_shm_put_image` or subsequent `XGetImage` can only alter pixel color values (already attacker-controlled), not pointers, lengths, or bounds; Xen retains page references while mapped via `gntdev`, preventing guest-induced SIGBUS.
  - Xlib/XCB request ordering between `XCreatePixmap` (`trayicon.c:78, 247`), `put_shm_image` (`xcb_shm_put_image`), and `XGetImage` (`trayicon.c:87, 256`) is preserved on the shared `XGetXCBConnection(g->display)` connection (`xside.c:685`) via libX11/libxcb socket handoff.
- **Result:** Clean.

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `xside.h:27-37, 96`: All path constants (`GUID_CONFIG_FILE`, `GUID_CONFIG_DIR`, `QUBES_CLIPBOARD_FILENAME`, `QREXEC_CLIENT_PATH`, `QREXEC_CLIENT_VM_PATH`, `QVM_KILL_PATH`, `KDIALOG_PATH`, `ZENITY_PATH`, `QUBES_RELEASE`, `QUBES_POLICY_EVAL_SIMPLE_SOCKET`) are fixed absolute paths in dom0/GuiVM (`/etc/qubes/...`, `/var/run/qubes/...`, `/usr/bin/...`, `/usr/lib/qubes/...`, `/etc/qubes-rpc/...`). No untrusted guest path components or relative paths are constructed in `xside.h`.
- **Result:** Clean.

## d. Protocol Framing & Escaping
- **Checked:**
  - `xside.h:40-43`: `QUBES_POLICY_ACCESS_ALLOWED` (`"result=allow\n"`), `QUBES_POLICY_ACCESS_DENIED` (`"result=deny\n"`), and `*_LEN` (`sizeof ... - 1`, excluding NUL).
  - `xside.h:46-52, 96-97`: `QREXEC_PRELUDE_CLIPBOARD_PASTE` (`"policy.EvalSimple+qubes.ClipboardPaste dom0 keyword adminvm"`), sent with `sizeof(...)` including its terminating NUL at `xside.c:1447`, matching `qubes-core-qrexec`'s `policy.EvalSimple` wire format (`qrexec/tests/qrexec_policy_daemon.py:303`). (In `r44`, this macro splits into `_TEXT`/`_IMAGE` variants for clipboard image support.)
  - `xside.h:320-335`: `xcb_shm_put_image` passes hardcoded `depth = 24`, `format = XCB_IMAGE_FORMAT_Z_PIXMAP`, `send_event = 0`, `offset = 0`, matching `DUMMY_DRV_FB_BPP = 32` (`qubes-gui-protocol.h:111`) and `shmoverride.c` offset adjustment.
- **Result:** Clean.

## e. Command & Option Injection
- **Checked:**
  - `xside.h:27-52, 96-97`: Only static string constants; no shell invocations, no `system()`/`popen()`, no environment lookups, and no dynamic command/argument assembly in `xside.h`.
- **Result:** Clean.

## f. Policy, Authorization & State Machine
- **Checked:**
  - `xside.h:55-69`: `BORDER_WIDTH` (`2`), `MAX_OVERRIDE_REDIRECT_PERCENTAGE` (`90`), `SPECIAL_KEYS_MASK` (excludes `Mod2Mask` / Num_Lock and `LockMask` / Caps_Lock), `FULLSCREEN_WINDOW_ID` (`0`).
  - `xside.h:111-136`: `struct windowdata` state fields (`is_mapped`, `map_request_pending`, `map_request_serial`, `override_redirect`, `shmseg`, `flags_set`) properly support QSB-128/QSB-132 invariants enforced in `xside.c`.
  - `xside.h:307-337`: `put_shm_image` never modifies window state or policy; all 4 call sites verify `shmseg != QUBES_NO_SHM_SEGMENT` (set to `QUBES_NO_SHM_SEGMENT` on create, detach, invisible mode, and `xcb_shm_attach_fd_checked` failure).
- **Result:** Clean.

## g. Network & Firewall
- **Checked:**
  - Not applicable — `xside.h` contains no network, firewall, routing, DNS, or proxy logic.
- **Result:** Clean (N/A).

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - `xside.h:63`: `MAKE_X11_ERRORS_FATAL` causes unexpected X11 errors in `x11_error_handler` (`xside.c:275`) to exit the compromised qube's own per-VM `qubes-guid` instance (fail-closed; does not impact other qubes or dom0 Xorg).
  - `xside.h:319-336`: `check_xcb_void(...)` (`include/util.h:10-18`) exits fail-closed on XCB request-queue failure (`!cookie.sequence`); `send_event = 0` prevents `ShmCompletion` event-queue flooding.
  - `xside.h:317-318`: `ASSERT_WIDTH`/`ASSERT_HEIGHT` duplicate upstream bounds checks (and `gui-daemon/Makefile`, `rpm_spec/gui-daemon.spec.in`, and `debian/rules` do not define `NDEBUG`, while upstream checks remain active regardless of `NDEBUG`).
  - `xside.h:71-75`: `MAX_EXTRA_PROPS` (`10`) and `MAX_SCREENSAVER_NAMES` (`10`) bound local dom0/GuiVM config arrays.
- **Result:** Clean.

## i. Historical QSB & Duplicate Check
- **Checked:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`) for `qubes-gui-daemon`, `xside.h`, and `put_shm_image`.
  - Relevant historical QSBs and advisories in `qubes-gui-daemon`:
    - `QSB-011`, `QSB-013`, `QSB-127`, `ADV:04` (clipboard handling in `xside.c`);
    - `QSB-026`, `QSB-072`, `QSB-073`, `QSB-128`, `QSB-132`, `ADV:02`, `ADV:08`, `ADV:23`, `ADV:43`, `ADV:47`, `ADV:90`, `ADV:91` (override-redirect border, stacking, frame extents, workarea in `xside.c` / WM). `ADV:02` (`QSB-128`) cited `put_shm_image()` (`xside.h:313-340` in main) only as part of the `do_shm_update()` call path in `xside.c`, which is already patched in `r43` (`xside.c:2447-2449` decides `do_border` before image clamping).
    - `ADV:27` / `QubesOS/qubes-gui-daemon#191` (`-p` cardinal allocation in `xside.c:parse_cmdline_prop`, outside `xside.h`).
    - `QubesOS/qubes-gui-daemon#190`, `#193`, `#195`, `#196`, `#198`, `#199`, `#200`, `#201` — none indicate any remaining defect in `xside.h`.
  - Checked `diff -u trees/r43/qubes-gui-daemon/gui-daemon/xside.h trees/r44/qubes-gui-daemon/gui-daemon/xside.h`: `put_shm_image` and all existing macros/structs in `r43` are unchanged in `r44` except for additive R4.4 clipboard-image macros and fields (`QUBES_CLIPBOARD_IMAGE_FILENAME`, `QREXEC_PRELUDE_CLIPBOARD_PASTE_{TEXT,IMAGE}`, `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_{TEXT,IMAGE}`, `enum clipboard_data_type`, `clipboard_image_buffer_size`, and `data_type`/`image_width`/`image_height` in `struct clipboard_metadata`).
- **Result:** Clean (no unfixed QSB regressions or sibling defects in `xside.h`).
