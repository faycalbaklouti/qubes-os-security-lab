# Bug-Class Sweep Checklist: Q44-G-0006

Chunk: `qubes-gui-daemon/gui-daemon/png.c:1-139`, `png.h:1-2`, `trayicon.c:1-280`, `trayicon.h:1-28` (tree `r44`; identical to `r43`).

## a. C memory & integer safety
- **`png.c:11-129` (`load_png`)**:
  - `width`, `height` assigned from `png_get_image_width`/`png_get_image_height` into `int` (`png.c:67-68`), checked `width > 128 || height > 128` (`png.c:72`, libpng enforces `>= 1`). `data_size = 2 + width * height <= 16386`, `malloc(data_size * sizeof(long))` (`png.c:90-91`) cannot overflow. Backwards widening loop (`png.c:106-111`) safely converts `uint32_t` to `unsigned long` in-place (compiled with `-fno-strict-aliasing`).
  - Latent non-cross-boundary defect: `static uint32_t *data = NULL;` (`png.c:18`) is never reset to `NULL` after returning or freeing (`png.c:118,121-122`), which would cause double-free/UAF if `load_png()` were ever invoked twice with a failing second call. Currently called once at startup in `xside.c:743` (`mkghandles`) on trusted dom0/GuiVM argv `-i`.
  - `png.c:133-138` (`main`): guarded by `#ifdef MAIN`, not built by `gui-daemon/Makefile`.
- **`trayicon.c:45-129` (`fill_tray_bg_and_update`)**:
  - `data_sz = (vm_window->image_width / 8 + 1) * vm_window->image_height` (`trayicon.c:56-58`): caller `do_shm_update()` asserts `0 <= image_width <= MAX_WINDOW_WIDTH (16384)` and `0 <= image_height <= MAX_WINDOW_HEIGHT (6144)` (`xside.c:2706-2707`), so max `data_sz = 2049 * 6144 = 12,589,056` fits in signed 32-bit `int` without overflow.
  - Bit-packing loop (`trayicon.c:93-110`): for `w >= 1` (`do_shm_update()` guarantees `w > 0, h > 0, x + w <= image_width, y + h <= image_height`), advances `datap` by `((w + 7) / 8)` bytes per row, matching `XCreateBitmapFromData()` (`trayicon.c:111-113`) and staying within `data_sz` (also runtime-checked at `trayicon.c:96`).
  - **Defect (LEAD Q44-G-0006-02)**: `XGetImage()` (`trayicon.c:88-89`) return value is not checked for `NULL` before `XGetPixel(image, 0, 0)` (`trayicon.c:91`). Also `XCreateBitmapFromData()` (`trayicon.c:111`) is not checked for `None`.
- **`trayicon.c:134-222` (`max3`, `min3`, `rgb_to_hls`, `v`, `hls_to_rgb`)**:
  - `rgb_to_hls` (`trayicon.c:152-191`) masks each channel with `& 0xff` into `[0.0, 1.0]` and returns early on `minc == maxc` (`trayicon.c:165`), preventing division by zero in `(maxc-minc)`, `(maxc+minc)`, and `(2.0-maxc-minc)`.
  - `v` (`trayicon.c:194-203`) normalizes `hue = hue - floor(hue)` into `[0.0, 1.0)`. Exhaustive check over reachable `(l, s, hue)` confirms output lies in `[0.0, 255.0]` before `uint8_t` conversion.
  - `hls_to_rgb` (`trayicon.c:205-222`) keeps `(int)(l * 0xff)` in `[0, 255]` (`s == 0.0` branch, `trayicon.c:208-212`) and casts `v()` to `uint32_t` before shifting (`trayicon.c:219-221`). No shift UB or OOB.
- **`trayicon.c:232-280` (`tint_tray_and_update`)**:
  - **Defect (LEAD Q44-G-0006-01)**: `XGetImage()` (`trayicon.c:257-258`) return value is not checked for `NULL` before `XGetPixel(image, xp, yp)` (`trayicon.c:262`). `XPutPixel()` failure is checked (`trayicon.c:269-273`).

## b. Shared memory & double-fetch
- **`trayicon.c:83-89, 252-258`**: Guest SHM pages (`vm_window->shmseg`) are writable by the guest, but `put_shm_image()` copies pixels from SHM into a server-side Xorg `Pixmap`, and `XGetImage()` copies from that `Pixmap` into a client-side `XImage` before the pixel loops read it (`trayicon.c:91-106`, `260-275`). No double-fetch TOCTOU during bit-packing or tinting.
- Xlib/XCB ordering (`trayicon.c:78-89`, `247-258`): `g->cb_connection` is `XGetXCBConnection(g->display)` (`xside.c:685`), so Xlib/XCB share the socket and flush in order between `XCreatePixmap`, `xcb_shm_put_image`, and `XGetImage`.

## c. Path, filename & filesystem safety
- **`png.c:23`**: `fopen(fname, "rb")` opens `g->cmdline_icon` when `cmdline_icon[0] == '/'` (`xside.c:740-743`). No guest input reaches `cmdline_icon`. Note: `mkghandles()` calls `load_png()` at `xside.c:5351` before `setgid`/`setuid` privilege drop (`xside.c:5363-5369`) in setuid-root `qubes-guid` (`4750 root:qubes`); this is an intra-dom0/GuiVM local-privilege boundary (`qubes` group -> root), already recorded outside the cross-boundary threat model in `ADV:27-LOW-LOCAL-qubes-guid-setuid-heap-overflow`.
- **`trayicon.c`**: No filesystem operations.

## d. Protocol framing & escaping
- No wire-protocol parsing or string escaping in `png.c` or `trayicon.c`.
- `trayicon.c` receives `x, y, w, h` sanitized by `xside.c:do_shm_update()` and `image_width, image_height` sanitized by `handle_mfndump()` / `handle_window_dump()` up to `MAX_WINDOW_WIDTH x MAX_WINDOW_HEIGHT` (`16384 x 6144`).

## e. Command & option injection (Shell/C/Python)
- None; neither `png.c` nor `trayicon.c` spawns processes or formats shell commands.

## f. Policy, authorization & state machine
- **UI spoofing / tint integrity (`trayicon.c:224-280`)**: In default `TRAY_TINT` mode, `init_tray_tint()` derives `tint_h` and `tint_s` solely from trusted `g->label_color_rgb` (`xside.c:346,723`), and `tint_tray_and_update()` discards guest pixel hue/saturation (`h_ignore`, `s_ignore`), preserving only lightness `l`. An untrusted guest cannot inject arbitrary label hues. (Optional `trayicon_tint_whitehack` maps `0xffffff` to `0xfefefe` only; `TRAY_BACKGROUND` fills white background by design.)
- **Docked state interaction (`xside.c:3232,3944` -> `trayicon.c:45,232`)**: `handle_dock()` sets `vm_window->is_docked = 1` before any tray embeds or resizes the window, and `handle_shmimage()` allows updates whenever `is_docked != 0`, exposing `tint_tray_and_update()` and `fill_tray_bg_and_update()` to unembedded full-size (`16384x6144`) windows as well as embedded tray icons with huge backing images (covered in LEADS `Q44-G-0006-01` and `Q44-G-0006-02`).

## g. Network & firewall
- Not applicable to `gui-daemon/png.c` and `gui-daemon/trayicon.c` (no network/firewall code).

## h. Error paths & resource exhaustion
- **LEAD Q44-G-0006-01 (`trayicon.c:247-279`, `tint_tray_and_update`, default `TRAY_TINT` mode)**: On every `MSG_SHMIMAGE`, allocates a `vm_window->image_width x vm_window->image_height` (up to `16384 x 6144 x 4 = 384 MiB`) Xorg `Pixmap` and copies the entire backing image via `put_shm_image()`, even for a `1x1` or `24x24` update rect. For unembedded `is_docked == 1` windows, `XGetImage()` and `XPutImage()` also transfer up to `384 MiB` each (~1.15 GiB peak across dom0 Xorg and `qubes-guid`) plus 100.6M floating-point HLS conversions per 28-byte vchan message. Repeated messages stall or OOM the shared dom0/GuiVM Xorg server across all qubes. Also lacks `if (!image)` check after `XGetImage()` (`trayicon.c:257-262`).
- **LEAD Q44-G-0006-02 (`trayicon.c:56-128`, `fill_tray_bg_and_update`, optional `TRAY_BACKGROUND` mode)**: Same unbounded `image_width x image_height` (up to `384 MiB`) Xorg `Pixmap` allocation and full-image `put_shm_image()` copy per update, plus `calloc(1, data_sz)` up to `12.6 MiB` (`trayicon.c:56-59`), `XGetImage()`/`XPutImage()` up to `384 MiB`, `XCreateBitmapFromData()` up to `12.6 MiB`, and missing `if (!image)` check (`trayicon.c:88-91`).
- **`png.c:63-76` (`load_png`)**: Calls `png_read_png()` before checking `width > 128 || height > 128`, decompressing an oversized PNG in memory before rejecting it; non-cross-boundary because `fname` is trusted dom0/GuiVM argv `-i`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No historical QSB covers `png.c` or `trayicon.c` (gui-daemon QSBs `QSB-010/011/013/026/034/072/073/127/128/132` target vchan, clipboard, or override-redirect borders in `xside.c`).
  - `trayicon.c` unbounded Pixmap/SHM blit DoS (`Q44-G-0006-01`, `Q44-G-0006-02`): **already reported in internal tracker (`EXP-U10` finding-02, proof `ref/tracker/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/`), held with no upstream PR opened yet, and unfixed in both `r44` and `r43`.**
  - `trayicon.c` unchecked `XGetImage()` NULL deref and `png.c` `static data` reset: **already noted in `ADV:43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup` (`ref/tracker/patches/verified/saturation/s4-dom0-wm-gui/qubes-gui-daemon-main.patch`), unfixed in `r44` and `r43`.**
  - `png.c` pre-privilege-drop execution in setuid-root `qubes-guid`: **already noted in `ADV:27-LOW-LOCAL-qubes-guid-setuid-heap-overflow` (local intra-dom0 only).**
