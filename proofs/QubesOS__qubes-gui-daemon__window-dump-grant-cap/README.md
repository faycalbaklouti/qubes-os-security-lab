# Proof: `qubes-gui-daemon` per-VM mapped grant-page cap and non-fatal `gntdev` ioctl handling

- **Target repo:** `QubesOS/qubes-gui-daemon` `main` (`4d8c2519ec70`; clean backport for `v4.3.20` included)
- **Live environment:** Qubes OS 4.3.2 `dom0` (PV, `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, Xen `4.19.6`, Linux `6.18.66-2.qubes.fc41.x86_64`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, `gnttab_max_maptrack_frames=4096` = `1,048,576` handles, `xen_gntdev.limit=65536` per ioctl, real `Xorg :0` with `shmoverride.so`)
- **Container/ASan environment:** Fedora 41 (`gcc-14.3.1`, `-Wall -Wextra -Werror -fsanitize=address,undefined`, `Xvfb`)
- **Files:** `patch-main.diff`, `patch-r43.diff`, `live-dom0-xen-gntdev.log`, `asan-xvfb.log`

## Verified Mechanism
1. **Per-ref aliasing limit in Xen 4.19:** Xen enforces an 8-bit pin counter (`GNTPIN_cntr_width=8`, `xen/common/grant_table.c:350,1080`) that rejects >128 host-read pins per grant ref. On PV `dom0`, `xen-gntdev` maps both user and kernel PTEs (`2` maptrack handles per mapped page), capping any single grant ref at **64** aliases (`count=64` succeeds, `count=65` fails in `gntdev_mmap()` with `EINVAL`).
2. **Unbounded cross-window grant mappings per VM:** Linux `drivers/xen/gntdev.c:85` checks `xen_gntdev.limit` (`65,536`) per single `IOCTL_GNTDEV_MAP_GRANT_REF` request only, and `qubes-guid` (`gui-daemon/xside.c:3966`) opens a fresh `/dev/xen/gntdev` fd per window with no per-VM page budget across `windows_count_limit` (`500`). Qubes guests set `xen_gntalloc.limit=1073741824` and can allocate `8,192` distinct refs (`32 MiB`) or `65,536` refs (`256 MiB`). With `64x` PV aliasing, `8,192` guest pages (`32 MiB`) across `8` unmapped `1x1` windows (`8 * 65,536 = 524,288` pages) consume `1,048,576` PV maptrack entries (100% of `dom0`'s `gnttab_max_maptrack_frames=4096`), blocking new grant mappings across `dom0` (other VMs' windows, `xen-blkback`, `xen-netback`, vchan).
3. **Fatal `err(1)` on `IOCTL_GNTDEV_MAP_GRANT_REF` error:** `MAX_GRANT_REFS_COUNT` (`98,304` = `16384x6144x4/4096`) exceeds `xen_gntdev.limit` (`65,536`), so `ioctl` returns `-EINVAL` (or `-ENOMEM` under kernel memory pressure) and kills `qubes-guid` instead of taking the non-fatal `goto ack;` path already used for `xcb_shm_attach_fd` errors.

## Summary of Results

| Check | Stock `4.3.20` / `4d8c251` | With Patch |
|---|---|---|
| Live `dom0` `Xorg :0`: `128` guest pages (`512 KiB`) aliased 64x across 4 unmapped `1x1` windows (`max_grant_pages=4096`) | `4` gntdev VMAs = `8,192` pages (`32.0 MiB`) mapped in `Xorg` | Capped at `2` VMAs = `4,096` pages (`16.0 MiB`); windows 3-4 refused with `MSG_WINDOW_DUMP_ACK`; `MSG_DESTROY` releases quota for `800x600` window |
| `Xvfb` ASan/UBSan: `3 x 65,536` pages + `1920x1080` normal window (default `max_grant_pages=131072`) | `198,633` pages mapped (unbounded) | Capped at `67,561` pages (`131,072` limit); `1920x1080` mapped cleanly |
| `Xvfb` ASan/UBSan: `IOCTL_GNTDEV_MAP_GRANT_REF` failure | `qubes-guid` dies via `err(1)` (`exit 1`) | Logs warning, sends `MSG_WINDOW_DUMP_ACK` (`tx_len=12`), stays alive (`exit 0`) |

## Scope and Caveats
- To protect the shared nested Qubes OS 4.3.2 lab `dom0`, the live test demonstrated `64x` amplification and quota enforcement at a safe scale (`128` guest pages -> `8,192` mapped pages = `32 MiB` stock vs `4,096` pages capped) rather than intentionally exhausting `dom0`'s full `1,048,576`-entry maptrack table.
