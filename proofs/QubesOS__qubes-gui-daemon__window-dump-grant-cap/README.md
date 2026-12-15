# qubes-gui-daemon: a cap on the grant pages that one qube can have mapped in dom0

A qube can make the X server in dom0 map many more pages than the qube shares. One shared page can be mapped up to 64 times, and the GUI daemon keeps no count per qube. In the live run, 128 pages of the qube became 8,192 mapped pages in Xorg. That is 512 KiB turned into 32.0 MiB. With the patch and a cap of 4,096 pages, the daemon stopped there and refused further windows.

The live run did not use up the dom0 grant maptrack table, and it showed no effect on other qubes or services. The section below only calculates how a qube could use up that table. It would be a denial of service, and no security impact was demonstrated.

The live run was in a PV dom0 of Qubes OS 4.3.2 that ran inside QEMU/KVM. A second run was in a Fedora 41 container under the sanitizers. The logs are [`live-dom0-xen-gntdev.log`](live-dom0-xen-gntdev.log) and [`asan-xvfb.log`](asan-xvfb.log).

No pull request had been opened for this patch when checked on 15 December 2026. The [coverage page](../../docs/uncovered-territories-coverage-2026-12-12.md) of this tracker lists it as held and says that the table exhaustion was not shown.

## Result

The patch adds a cap on mapped grant pages per qube, `max_grant_pages`. It also makes a failed `gntdev` ioctl non-fatal. [`patch-main.diff`](patch-main.diff) targets main of QubesOS/qubes-gui-daemon at `4d8c2519ec70`. A clean backport for `v4.3.20` is [`patch-r43.diff`](patch-r43.diff).

### Live: one grant reference can be mapped 64 times

A direct probe of `/dev/xen/gntdev` and `/dev/xen/gntalloc` in the PV dom0 gave these results.

| Probe | Result |
|---|---|
| 1 ref aliased 64x | mapped |
| 1 ref aliased 65x | `mmap` fails with `EINVAL` |
| 2 refs aliased 64x each | mapped |
| a second fd maps 1x a ref that another fd holds 64x | `mmap` fails with `EINVAL` |
| two fds map the same ref 32x each | mapped |
| 65537 refs in one ioctl, above `xen_gntdev.limit=65536` | ioctl fails with `EINVAL` |
| the guest allocates 8,192 distinct refs (32 MiB) | allocated |
| the guest allocates 65,536 distinct refs (256 MiB) | allocated |

### Live: `qubes-guid` and the real Xorg

The qube shared 128 pages (512 KiB) and aliased them 64x across 4 unmapped 1x1 windows. The patched daemon ran with `max_grant_pages=4096`.

| Build | gntdev mappings in `Xorg` |
|---|---|
| Stock `4.3.20` | `4` gntdev VMAs = `8,192` pages (`32.0 MiB`) |
| Patched | capped at `2` VMAs = `4,096` pages (`16.0 MiB`) |

With the patch, windows 3-4 are refused with `MSG_WINDOW_DUMP_ACK`. `MSG_DESTROY` then releases the quota for an `800x600` window. These lines are from the live log:

```text
--- BEFORE (stock /usr/bin/qubes-guid 4.3.20-1.fc41) ---
[...]
  TOTAL gntdev VMAs in Xorg: count=4 pages=8192 (32.0 MiB)
[...]
--- AFTER (patched v4.3.20 qubes-guid with max_grant_pages=4096) ---
[...]
  TOTAL gntdev VMAs in Xorg: count=2 pages=4096 (16.0 MiB)
[...]
qubes-guid-r43-f01: refusing MSG_WINDOW_DUMP of 2048 grant pages for window 0x3 (currently mapped 4096, limit 4096)
```

### Container: sanitizer run under `Xvfb`

This run compares stock main at `4d8c251` with the patched build. The cap is the default, `max_grant_pages=131072`, which is the `131,072` limit in the log.

The quota check maps a normal `1920x1080` window, which takes 2,025 pages. Then it sends `3 x 65,536` pages, one dump for each of three 1x1 windows.

| Build | Pages mapped |
|---|---|
| Stock | `198,633` pages mapped (unbounded) |
| Patched | `67,561` pages mapped, and the `1920x1080` window mapped cleanly |

Without the patch all three dumps were mapped. With the patch the first dump brought the total to 67,561 pages: 2,025 for the window and 65,536 for the dump. The daemon refused the other two dumps, because each would have passed the limit of 131,072. The refusals are in [`asan-xvfb.log`](asan-xvfb.log).

The ioctl-failure check makes `IOCTL_GNTDEV_MAP_GRANT_REF` fail. In the log it runs before the quota check.

| Build | What happened |
|---|---|
| Stock | `qubes-guid` dies via `err(1)` (`exit 1`) |
| Patched | logs a warning, sends `MSG_WINDOW_DUMP_ACK` (`tx_len=12`), stays alive (`exit 0`) |

In this run the test harness injects the failure of the ioctl, as "No space left on device". On a real kernel, the failing case in the probe above is `EINVAL`.

## Calculated, not shown

With 64x PV aliasing, 8,192 guest pages (32 MiB) across 8 unmapped 1x1 windows would be 8 * 65,536 = 524,288 mapped pages. They would consume 1,048,576 PV maptrack entries. That is 100% of the table that `gnttab_max_maptrack_frames=4096` gives dom0, which is 1,048,576 handles.

A full table would block new grant mappings across dom0: the windows of other qubes, `xen-blkback`, `xen-netback` and vchan. The live test did not go that far, to protect the dom0 that it shared with other tests. It showed the 64x amplification and the cap at a safe scale: 128 guest pages became 8,192 mapped pages (32 MiB) with the stock daemon, against 4,096 pages with the cap.

## Mechanism

1. Xen 4.19 limits the aliases per reference with an 8-bit pin counter, `GNTPIN_cntr_width=8` (`xen/common/grant_table.c:350,1080`). Xen rejects more than 128 host-read pins per grant ref. On a PV dom0, `xen-gntdev` maps both user and kernel PTEs, so each mapped page takes 2 maptrack handles. A single grant ref can therefore have at most 64 aliases. The probe above confirms it: `count=64` succeeds and `count=65` fails. The failure is `EINVAL` from `gntdev_mmap()`.
2. Nothing limits the mappings across windows. Linux checks `xen_gntdev.limit` (65,536) only per single `IOCTL_GNTDEV_MAP_GRANT_REF` request. The check is at `drivers/xen/gntdev.c:85`. The daemon opens a fresh `/dev/xen/gntdev` fd per window, at `gui-daemon/xside.c:3966`. The daemon keeps no page budget per qube across the `windows_count_limit` of 500 windows. On the qube side, Qubes OS sets `xen_gntalloc.limit=1073741824`.
3. A failed map is fatal. `MAX_GRANT_REFS_COUNT` is 98,304, from `16384x6144x4/4096`. That exceeds the limit of 65,536. So the ioctl returns `-EINVAL`, or `-ENOMEM` under kernel memory pressure. `err(1)` then kills `qubes-guid`. The non-fatal `goto ack;` path already exists for `xcb_shm_attach_fd` errors.

## Environment

Live run:

- Qubes OS 4.3.2 `dom0`, PV, inside QEMU/KVM. Its boot is logged as `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`.
- KSM was enabled on the KVM host, as the [tray-icon record](../QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap/README.md) of the same boot states. The counts here are sizes of mappings, not memory in use.
- Xen 4.19.6 and Linux `6.18.66-2.qubes.fc41.x86_64`, with `qubes-gui-daemon-4.3.20-1.fc41.x86_64`.
- `gnttab_max_maptrack_frames=4096`, and `xen_gntdev.limit=65536` per ioctl.
- A real `Xorg :0` with `shmoverride.so`.

Container run:

- Fedora 41 with `gcc-14.3.1` and `Xvfb`.
- Built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

## Files

- [`patch-main.diff`](patch-main.diff) and [`patch-r43.diff`](patch-r43.diff): the patch for main and its backport.
- [`live-dom0-xen-gntdev.log`](live-dom0-xen-gntdev.log): the probe and the live run.
- [`asan-xvfb.log`](asan-xvfb.log): the container run.

Models used: tests by a model that the test record doesn't name, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
