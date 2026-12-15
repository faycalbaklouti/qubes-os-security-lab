# qubes-gui-daemon: tray icon updates sized to the icon, first live run and sanitizer run

The GUI daemon in dom0 allocates an X pixmap as large as the whole window image that the qube shares, for every update of a tray icon. With the patch the pixmap has the size of the icon: 24x24 instead of 4096x4096 in this test. The rendered pixels are identical.

There are two runs. One is live, in a PV dom0 of Qubes OS 4.3.2 that ran inside QEMU/KVM. The other is a sanitizer run in a Fedora 41 container. The logs are [`live-dom0-xorg.log`](live-dom0-xorg.log) and [`asan-xvfb-and-pixels.log`](asan-xvfb-and-pixels.log).

No pull request had been opened for this patch when checked on 15 December 2026. The [coverage page](../../docs/uncovered-territories-coverage-2026-12-12.md) of this tracker lists it as held. A [later record](../QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md) repeats the test in the real XFCE panel on physical hardware.

## Result

The patch is [`patch.diff`](patch.diff). It targets main of QubesOS/qubes-gui-daemon at `4d8c2519ec70`, and it applies identically to the shipped `v4.3.20`. "Stock" below is 4.3.20 in the live run and main at 4d8c251 in the container.

### Embedded 24x24 icon backed by a 4096x4096 dump, `TRAY_TINT` (default)

| Build | Per `MSG_SHMIMAGE` |
|---|---|
| Stock | `4096x4096` Xorg Pixmap (`67,108,864` B) + `67,108,864` B SHM blit |
| Patched | `24x24` Xorg Pixmap (`2,304` B) + `2,304` B SHM blit (`29,127x` smaller) |

### The same icon with `TRAY_BACKGROUND`

| Build | Per `MSG_SHMIMAGE` |
|---|---|
| Stock | `4096x4096` Xorg Pixmap (`67,108,864` B) + 2,101,248 B (2.0 MiB) mask alloc |
| Patched | `24x24` Xorg Pixmap (`2,304` B) + `96` B mask alloc |

### Unmapped, unembedded icon: `is_docked == 1`, 1024x1024 `MSG_SHMIMAGE`

| Build | Work done |
|---|---|
| Stock | `4,194,304` B Xorg Pixmap + `4,194,304` B SHM blit + 1M HLS conversions |
| Patched | `0` B: ignored until embedded (`is_docked >= 2`) or mapped |

The Pixmap and SHM byte counts of these three cases are in the log of the container run. The log doesn't print the mask sizes or the count of HLS conversions. The mask sizes follow from `data_sz = (w / 8 + 1) * h` in [`patch.diff`](patch.diff), and the count of conversions from the image size.

### Rendered pixels

Stock and patched gave the same values in both rows.

| Where | Both builds |
|---|---|
| Live `Xorg :0`, 24x24 tray icon | `hash=bd1e2848 px00=0b1c38 px12=3773d8` |
| `Xvfb`, four cases | `938e1d4b` / `938e1d4b` / `a925285a` / `83ca9652` |

The four `Xvfb` cases are the full 24x24 icon and a partial update at `4,4+16x16`, each in tint and bg mode. Their bytes drop with the patch: `4 MiB -> 1-2.3 KiB`.

These lines of the live log show the patched daemon:

```text
[XCOUNT] pix_calls=83 last_pix=24x24 pix_bytes=191232 shm_calls=0 shm_bytes=0
TRAY_PIXELS win=0x800187 hash=bd1e2848 px00=0b1c38 px12=3773d8
```

## Environment

Live run:

- Qubes OS 4.3.2 `dom0`, PV, inside QEMU/KVM. Its boot is logged as `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`.
- Xen 4.19.6 and Linux `6.18.66-2.qubes.fc41.x86_64`, with `qubes-gui-daemon-4.3.20-1.fc41.x86_64`.
- A real `Xorg :0` with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so`. The preloaded library, the Xen vchan and gntdev are the real ones.
- A local `_NET_SYSTEM_TRAY_S0` XEMBED manager played the part of the panel.
- KSM was enabled on the KVM host. The timing numbers of this run are observations from that setup only. The Pixmap dimensions, the byte counts and the pixel hashes are deterministic.

Container run:

- Fedora 41 with `gcc-14.3.1` and `Xvfb`.
- Built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

## Files

- [`patch.diff`](patch.diff): the patch.
- [`live-dom0-xorg.log`](live-dom0-xorg.log): the live run.
- [`asan-xvfb-and-pixels.log`](asan-xvfb-and-pixels.log): the container run, with the byte counts and the pixel hashes.

## Not covered

A full interactive XFCE or KDE desktop login session. Two paths cover both XEMBED and non-XEMBED trays. One is `process_xevent_xembed()`, which sets `is_docked = 2`. The other is `handle_map()`, which sets `is_mapped = 1`.

Models used: tests by a model that the test record doesn't name, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
