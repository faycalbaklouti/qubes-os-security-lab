# EXP-U10-02: `qubes-guid` docked tray icons allocate full `16384x6144` (384 MiB) Xorg pixmaps per `MSG_SHMIMAGE` and update while unembedded

A compromised guest qube can attach a `16384x6144` (`384 MiB`) image dump to a docked tray window (`MSG_DOCK`) and send tiny 28-byte `MSG_SHMIMAGE` requests that force single-threaded `dom0` `Xorg` to allocate and copy a full `16384x6144` (`384 MiB`) temporary `Pixmap` on every message, even when the embedded tray icon is `24x24` or has never been embedded at all.

## Affected versions and configuration
- Shipped R4.3.2 `dom0`: `qubes-gui-daemon-4.3.20-1.fc41.x86_64` and upstream `main` `4d8c251`.
- Configuration: Default Qubes OS 4.3.2 (`trayicon_mode = tint` is the default in `xside.c:4888`; `trayicon_mode = bg` is also affected).

## Root cause
1. Full `image_width x image_height` Xorg Pixmap per update (`gui-daemon/trayicon.c:78-88, 241-252`): both `tint_tray_and_update()` and `fill_tray_bg_and_update()` receive the already-clipped `(x, y, w, h)` update rectangle (typically `24x24` = `2,304` bytes for a panel tray icon), yet call `XCreatePixmap(g->display, vm_window->local_winid, vm_window->image_width, vm_window->image_height, 24)` and `put_shm_image(..., 0, 0, vm_window->image_width, vm_window->image_height, 0, 0)`. When the guest supplies a `4096x4096` (`64 MiB`) or `16384x6144` (`384 MiB`) `MSG_WINDOW_DUMP`, single-threaded `dom0` `Xorg` allocates and blits up to `384 MiB` on every `MSG_SHMIMAGE(0, 0, 24, 24)` only to read `24x24` pixels and free the pixmap.
2. Unembedded `is_docked == 1` windows bypass unmapped filtering (`gui-daemon/xside.c:3218, 3829`): `handle_dock()` sets `vm_window->is_docked = 1` before any tray manager embeds or resizes the window (`is_docked` only becomes `2` upon `XEMBED_EMBEDDED_NOTIFY` in `process_xevent_xembed()`, `xside.c:2857`). Because `handle_shmimage()` checks `if (!vm_window->is_mapped && !vm_window->is_docked) return;`, an unmapped, unembedded `16384x6144` window with `is_docked == 1` executes the full `16384x6144` `XCreatePixmap`, `XGetImage`, 100.6-million-pixel double-precision `rgb_to_hls`/`hls_to_rgb` loop, and `XPutImage` (`>1.1 GiB` of synchronous X11 image traffic per 28-byte vchan message).

## Verification (Evidence tier: real source + ASan/UBSan + real `Xvfb`)
Compiled real `gui-daemon/xside.c` and `gui-daemon/trayicon.c` with `-Wall -Wextra -Werror -fsanitize=address,undefined` against `Xvfb` (patch applies cleanly to both `main` `4d8c251` and `v4.3.20`).

| Scenario | Stock `4d8c251` / `v4.3.20` | With Patch |
|---|---|---|
| Unmapped, unembedded `MSG_DOCK` (`is_docked == 1`) `1024x1024` `MSG_SHMIMAGE` | `4,194,304` B Xorg Pixmap + `4,194,304` B SHM blit + 1M HLS pixel conversions | `0` B (ignored until `XEMBED_EMBEDDED_NOTIFY` sets `is_docked = 2` and maps window) |
| Embedded `24x24` tray icon (`TRAY_TINT`) backed by `4096x4096` dump | `4096x4096` Pixmap (`67,108,864` B) + `67,108,864` B SHM blit | `24x24` Pixmap (`2,304` B) + `2,304` B SHM blit (`29,127x` reduction) |
| Embedded `24x24` tray icon (`TRAY_BACKGROUND`) backed by `4096x4096` dump | `4096x4096` Pixmap (`67,108,864` B) + `2.1 MiB` mask alloc | `24x24` Pixmap (`2,304` B) + `96` B mask alloc |

## Minimal fix
- `patch/qubes-gui-daemon-trayicon-bounded-pixmap.patch`:
  - Require `vm_window->is_docked >= 2` (embedded) when `!vm_window->is_mapped` in `handle_shmimage()`.
  - Allocate and blit only the `w x h` updated tray region in `tint_tray_and_update()` and `fill_tray_bg_and_update()`.
