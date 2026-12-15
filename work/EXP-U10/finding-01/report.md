# EXP-U10-01: `qubes-guid` single-page grant-ref aliasing in `MSG_WINDOW_DUMP` exhausts dom0 Xen `maptrack` table and crashes victim `qubes-guid` processes

A compromised guest qube using a single 4 KiB physical page (`1` Xen grant reference) and 16 unmapped `1x1` invisible windows can map `1,048,576` grant references in `dom0`, exhausting `dom0`'s entire Xen `maptrack` table (`gnttab_max_maptrack_frames=4096`) and causing other running qubes' `qubes-guid` processes to exit fatally when opening or resizing windows.

## Affected versions and configuration
- Shipped R4.3.2 `dom0`: `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (verified on bare-metal R4.3.2), `xen_commandline` `gnttab_max_maptrack_frames=4096` (`1,048,576` `struct grant_mapping` entries at 16 bytes each in Xen 4.19 `xen/common/grant_table.c:281`), and `/sys/module/xen_gntdev/parameters/limit = 65536`.
- Upstream `QubesOS/qubes-gui-daemon` `main` at `4d8c251`.
- Configuration: Default Qubes OS 4.3.2 (`guivm = dom0`), and opt-in `sys-gui*`.

## Root cause
1. No duplicate grant-ref check in `MSG_WINDOW_DUMP` (`gui-daemon/xside.c:4082-4119`): `handle_window_dump_body_grant_refs()` and `qubes_xcb_send_xen_fd()` pass up to `65,536` (`16384x4096`) copies of the same guest grant reference in a single `IOCTL_GNTDEV_MAP_GRANT_REF` call on an unmapped `1x1` window (`MSG_MAP` is not required, so nothing appears on screen). Repeating this on 16 unmapped `1x1` windows (`16 * 65,536 = 1,048,576`, or 8 windows on PV `dom0` when `use_ptemod` maps user and kernel handles) consumes 100% of `dom0`'s Xen `maptrack` table (`GNTST_no_device_space` / `-ENOSPC`) and `~4.5 MiB` of unswappable `dom0` kernel `gntdev_alloc_map()` memory per window from one 4 KiB guest page.
2. No per-VM grant-page budget in `qubes-guid`: even with distinct grant pages, a single qube with 256 to 512 MiB of RAM can pin hundreds of thousands of grant mappings across unmapped `1x1` windows.
3. Fatal `err(1)` on `IOCTL_GNTDEV_MAP_GRANT_REF` failure (`gui-daemon/xside.c:3892-3893`): when a victim qube (`work`, `vault`) opens a popup or resizes a window while `gntdev` returns `ENOSPC` or `ENOMEM` (or when a legitimate multi-4K desktop sends a single `MSG_WINDOW_DUMP` with `65,537..98,304` pages, exceeding Linux `gntdev.c:85` per-ioctl `limit = 65536`), `qubes_xcb_send_xen_fd()` calls `err(1, "ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)")` while holding `inter_appviewer_lock`, terminating the victim qube's `qubes-guid` and destroying all of its open windows instead of taking the graceful `goto ack;` fallback already used 20 lines below for `xcb_shm_attach_fd` errors.

## Verification (Evidence tier: real source + ASan/UBSan + real `Xvfb`)
Compiled real `gui-daemon/xside.c` (`4d8c251`) with `-Wall -Wextra -Werror -fsanitize=address,undefined` against `Xvfb`.

| Check | Stock `4d8c251` / `v4.3.20` | With Patch |
|---|---|---|
| 1 guest grant ref repeated `65,536x` across 16 unmapped `1x1` windows | Maps `1,048,576` pages (`4096.0 MiB` virtual) in `dom0` | Rejected on window 1 (`duplicate grant ref 7`, offending `qubes-guid` exits 1) |
| Victim `qubes-guid` hits `gntdev` `ENOSPC` / `EINVAL` | Dies via `err(1)` (`exit 1`), all victim windows lost | Logs warning, sends `MSG_WINDOW_DUMP_ACK`, keeps `qubes-guid` and existing windows alive |
| `3 x 65,536` distinct grant pages from one VM | Maps `198,633` pages (unbounded) | Capped at `max_grant_pages` (`131,072` default = `512 MiB`); `MSG_DESTROY` releases quota cleanly |

## Minimal fix
- `patch/qubes-gui-daemon-window-dump-grant-cap.patch` (for `main`) and `patch/qubes-gui-daemon-window-dump-grant-cap-r43.patch` (for `v4.3.20` / R4.3.2):
  - Reject duplicate grant references inside a `MSG_WINDOW_DUMP` in O(N) time using an open-addressed table.
  - Track per-window and per-VM mapped grant pages (`g->mapped_grant_pages`, configurable via `max_grant_pages` in `guid.conf`, default `131072` pages = `512 MiB`) and decrement in `release_mapped_mfns()`.
  - Handle quota refusal and `IOCTL_GNTDEV_MAP_GRANT_REF` failure non-fatally by releasing `inter_appviewer_lock`, setting `vm_window->shmseg = QUBES_NO_SHM_SEGMENT`, and jumping to `ack:`.
