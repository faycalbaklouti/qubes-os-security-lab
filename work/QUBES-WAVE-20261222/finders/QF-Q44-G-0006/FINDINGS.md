# Findings: Q44-G-0006

## LEAD Q44-G-0006-01 | qubes-gui-daemon/gui-daemon/trayicon.c:247 | Unbounded full-image Xorg Pixmap allocation, SHM blit, and unchecked XGetImage() in tint_tray_and_update()

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0/GuiVM` (untrusted AppVM/DispVM/TemplateVM -> `qubes-guid` and shared dom0/GuiVM Xorg server).
  - Call chain: guest vchan `MSG_SHMIMAGE` -> `xside.c:4470` (`handle_message`) -> `xside.c:3227` (`handle_shmimage`, passes `if (!vm_window->is_mapped && !vm_window->is_docked)` at `xside.c:3232` once guest sends `MSG_DOCK` at `xside.c:3919,3944`) -> `xside.c:2573` (`do_shm_update`) -> `xside.c:2775` (`vm_window->is_docked && g->trayicon_mode == TRAY_TINT`) -> `trayicon.c:232` (`tint_tray_and_update`).
  - Backing image dimensions are set via guest vchan `MSG_WINDOW_DUMP` (`xside.c:4210-4244`) or `MSG_MFNDUMP` (`xside.c:4092-4138`) up to `MAX_WINDOW_WIDTH x MAX_WINDOW_HEIGHT` (`16384 x 6144`, `qubes-gui-protocol.h:119-120`).

- **Attacker control, vulnerable code, and impact**:
  - The guest controls `vm_window->image_width` (up to `16384`), `vm_window->image_height` (up to `6144`), the docking request (`MSG_DOCK`), and the stream of 28-byte `MSG_SHMIMAGE` messages (and `x, y, w, h` up to window dimensions, which remain up to `16384 x 6144` while `is_docked == 1` before a tray resizes the window).
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/trayicon.c:247-262`):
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
    /* tint image */
    for (yp = 0; yp < h; yp++) {
        for (xp = 0; xp < w; xp++) {
            pixel = XGetPixel(image, xp, yp);
    ```
  - What goes wrong:
    1. **Shared Xorg memory/bandwidth/CPU DoS amplification**: Even when `w x h` is tiny (e.g., a `22x22` embedded tray icon or `1x1` update), every 28-byte `MSG_SHMIMAGE` allocates a full `image_width x image_height` (up to `384 MiB`) server-side `Pixmap` in single-threaded dom0/GuiVM `Xorg` and blits all `image_width x image_height` pixels from guest grant pages into it. While `is_docked == 1` (unembedded/unmapped, before tray resize or with no tray), `w x h` can also be `16384 x 6144`, adding synchronous `384 MiB` `XGetImage` + `384 MiB` `XPutImage` transfers (~1.15 GiB peak across Xorg and `qubes-guid`) and 100.6M floating-point HLS conversions per message, stalling or OOM-ing dom0/GuiVM Xorg for all qubes.
    2. **Unchecked `XGetImage()` NULL dereference**: If `XGetImage()` returns `NULL` (e.g., client-side `Xmalloc` failure on a large image under memory pressure, or any non-fatal X11 error path), `XGetPixel(image, xp, yp)` at `trayicon.c:262` dereferences `NULL` and crashes `qubes-guid`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Holds under Qubes OS defaults: `g->trayicon_mode = TRAY_TINT` is the default (`xside.c:4945`), and any GUI-enabled qube can send `MSG_CREATE`, `MSG_DOCK`, `MSG_WINDOW_DUMP`, and `MSG_SHMIMAGE` over its GUI vchan.
  - Note on grant count: a `16384 x 6144` dump requires `98,304` grant-ref slots (`MAX_GRANT_REFS_COUNT`), subject to Xen `gntdev` maptrack limits; smaller dimensions such as `4096 x 4096` (`16,384` pages = `64 MiB` per 28-byte `MSG_SHMIMAGE`) easily fit default limits and still exceed Xorg/GPU responsiveness budgets. Actual Xorg max-pixmap dimensions depend on the active Xorg driver/GPU.

- **Decisive verification observation**:
  - Compare dom0 Xorg Pixmap allocation size, RSS/latency, and elapsed time for a stream of `MSG_SHMIMAGE(0, 0, 22, 22)` updates on a docked tray window backed by a `4096 x 4096` (or `16384 x 6144`) `MSG_WINDOW_DUMP` (and for an unembedded `is_docked == 1` window) before vs after sizing the temporary Pixmap and `put_shm_image` to `(x, y, w, h)` and gating unembedded updates; separately verify `tint_tray_and_update()` handles a `NULL` `XGetImage()` return without dereferencing `image`.

- **Duplicate check (`history.tsv` and `ref/tracker/`)**:
  - **Already reported in tracker (held, no upstream PR opened; unfixed in `r44`):**
    - Amplification/unbounded Pixmap DoS: reported in `ref/tracker/work/EXP-U10/finding-02/report.md` and proven in `ref/tracker/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md` (marked held, no PR in `ref/tracker/docs/submissions.md`).
    - Unchecked `XGetImage()` NULL dereference: noted in `history.tsv:184` (`ADV:43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup`) and `ref/tracker/patches/verified/saturation/s4-dom0-wm-gui/qubes-gui-daemon-main.patch`.
  - Not covered by any historical QSB in `history.tsv`.

- **Comparison with `r43`**:
  - Identical vulnerable code exists in `r43` (`diff -u r44/.../trayicon.c r43/.../trayicon.c` is empty).

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/trayicon.c:tint_tray_and_update`:
    - `trayicon.c:fill_tray_bg_and_update` (score `0.8649`): **same bug** (reported as `LEAD Q44-G-0006-02`).
    - `xside.c:do_shm_update` (`0.7382`) & `xside.h:put_shm_image` (`0.6628`): non-docked path blits only `(x, y, w, h)` directly to `local_winid` with no temporary Pixmap (clean).
    - `window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window` (`0.6399`): caps icon size to `ICON_MAXSIZE x ICON_MAXSIZE` via `Image.get_from_stream_async` and uses no Xorg Pixmaps (clean).
  - `qubesidx.py query "XCreatePixmap XGetImage put_shm_image full image_width image_height allocation"` and tree-wide grep for `XCreatePixmap|XGetImage`:
    - `xside.c:handle_clipboard_data_image` (`0.6166`): caps clipboard images to `MAX_CLIPBOARD_IMAGE_WIDTH x MAX_CLIPBOARD_IMAGE_HEIGHT` and `g->clipboard_image_buffer_size`, checks `malloc` NULL (clean).
    - No other files in `r44` call `XCreatePixmap` or `XGetImage`.

- **Confidence**: `high`
  - Direct source proof of unbounded `image_width x image_height` Pixmap/SHM blit in the default `TRAY_TINT` path, corroborated by existing bare-metal proof records in `ref/tracker/`.

---

## LEAD Q44-G-0006-02 | qubes-gui-daemon/gui-daemon/trayicon.c:78 | Unbounded full-image Xorg Pixmap/mask allocation, SHM blit, and unchecked XGetImage() in fill_tray_bg_and_update()

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0/GuiVM` (untrusted AppVM/DispVM/TemplateVM -> `qubes-guid` and shared dom0/GuiVM Xorg server).
  - Call chain: guest vchan `MSG_SHMIMAGE` -> `xside.c:4470` (`handle_message`) -> `xside.c:3227` (`handle_shmimage`, passes `is_docked != 0` after `MSG_DOCK` at `xside.c:3944`) -> `xside.c:2573` (`do_shm_update`) -> `xside.c:2773` (`vm_window->is_docked && g->trayicon_mode == TRAY_BACKGROUND`) -> `trayicon.c:45` (`fill_tray_bg_and_update`).

- **Attacker control, vulnerable code, and impact**:
  - Same attacker-controlled `vm_window->image_width` (up to `16384`), `vm_window->image_height` (up to `6144`), `MSG_DOCK`, and `MSG_SHMIMAGE` `(x, y, w, h)` as `LEAD Q44-G-0006-01`.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/trayicon.c:56-91`):
    ```c
    data_sz =
        (vm_window->image_width / 8 +
         1) * vm_window->image_height;
    data = datap = calloc(1, data_sz);
    ...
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
    XImage *image = XGetImage(g->display, pixmap, 0, 0, w, h,
            0xFFFFFFFF, ZPixmap);
    /* Use top-left corner pixel color as transparency color */
    unsigned long back = XGetPixel(image, 0, 0);
    ```
  - What goes wrong:
    1. **Shared Xorg & daemon resource amplification**: Every 28-byte `MSG_SHMIMAGE` allocates `data_sz` up to `12.6 MiB` (`calloc`), a full `image_width x image_height` (up to `384 MiB`) Xorg `Pixmap`, blits all `384 MiB` via `put_shm_image()`, and for unembedded `is_docked == 1` windows also pulls `XGetImage(0, 0, x+w, y+h)` (up to `384 MiB`), creates a `w x h` mask Pixmap via `XCreateBitmapFromData()` (`trayicon.c:111`, up to `12.6 MiB`, unchecked for `None`), and pushes `XPutImage()` (up to `384 MiB`).
    2. **Unchecked `XGetImage()` NULL dereference**: If `XGetImage()` returns `NULL`, `XGetPixel(image, 0, 0)` at `trayicon.c:91` dereferences `NULL` and crashes `qubes-guid`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires non-default configuration `trayicon_mode = "bg"` (`TRAY_BACKGROUND` via `--trayicon-mode=bg` or `gui-default-trayicon-mode` feature; default is `tint`).
  - Same Xen `gntdev` maptrack and Xorg driver max-pixmap considerations as `LEAD Q44-G-0006-01`.

- **Decisive verification observation**:
  - With `trayicon_mode = bg`, measure Xorg Pixmap size, `calloc` mask size, and elapsed latency on `MSG_SHMIMAGE(0, 0, 22, 22)` for a docked window backed by a `4096 x 4096` (or `16384 x 6144`) dump before vs after sizing the mask, Pixmap, and SHM copy to `(x + w) x (y + h)` (bounded to the embedded icon) and gating `is_docked < 2`; verify `NULL` `XGetImage()` returns cleanly without segfault or leaks.

- **Duplicate check (`history.tsv` and `ref/tracker/`)**:
  - **Already reported in tracker (held, no upstream PR opened; unfixed in `r44`):**
    - Unbounded Pixmap/mask/SHM blit: `ref/tracker/work/EXP-U10/finding-02/report.md` and `ref/tracker/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md`.
    - Unchecked `XGetImage()` NULL dereference: `history.tsv:184` (`ADV:43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup`).
  - Not covered by any historical QSB in `history.tsv`.

- **Comparison with `r43`**:
  - Identical vulnerable code exists in `r43` (`diff -u r44/.../trayicon.c r43/.../trayicon.c` is empty).

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/trayicon.c:fill_tray_bg_and_update`:
    - `trayicon.c:tint_tray_and_update` (`0.8648`): **same bug** in default `TRAY_TINT` mode (`LEAD Q44-G-0006-01`).
    - `xside.c:do_shm_update` (`0.7334`), `xside.c:handle_clipboard_data_image` (`0.6408`), `window-icon-updater/icon-receiver:IconReceiver.retrieve_icon_for_window` (`0.6075`): bounded and do not allocate full-backing Xorg Pixmaps (clean).
  - `qubesidx.py query "XGetImage NULL dereference XGetPixel without NULL check"` and tree-wide grep: no other callers of `XGetImage` or `XCreateBitmapFromData` exist in `r44`.

- **Confidence**: `high`
  - Direct source proof of identical unbounded Pixmap/SHM blit + full-image mask allocation and missing `XGetImage()` NULL check in `TRAY_BACKGROUND` mode, matching `LEAD Q44-G-0006-01`.
