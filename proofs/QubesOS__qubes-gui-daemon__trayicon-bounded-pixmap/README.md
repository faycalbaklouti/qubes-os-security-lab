# Proof: `qubes-gui-daemon` bounded tray-icon Xorg Pixmap and embedded check

- **Target repo:** `QubesOS/qubes-gui-daemon` `main` (`4d8c2519ec70`; applies identically to shipped `v4.3.20`)
- **Live environment:** Qubes OS 4.3.2 `dom0` (PV, `boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, Xen `4.19.6`, Linux `6.18.66-2.qubes.fc41.x86_64`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`, real `Xorg :0` with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so`, nested KVM lab)
- **Container/ASan environment:** Fedora 41 (`gcc-14.3.1`, `-Wall -Wextra -Werror -fsanitize=address,undefined`, `Xvfb`)
- **Files:** `patch.diff`, `live-dom0-xorg.log`, `asan-xvfb-and-pixels.log`

## Summary of Results

| Check | Stock `4.3.20` / `4d8c251` | With Patch |
|---|---|---|
| Embedded `24x24` tray icon (`TRAY_TINT`, default) backed by `4096x4096` dump | `4096x4096` Xorg Pixmap (`67,108,864` B) + `67,108,864` B SHM blit per `MSG_SHMIMAGE` | `24x24` Xorg Pixmap (`2,304` B) + `2,304` B SHM blit (`29,127x` smaller) |
| Embedded `24x24` tray icon (`TRAY_BACKGROUND`) backed by `4096x4096` dump | `4096x4096` Xorg Pixmap (`67,108,864` B) + `2.1 MiB` mask alloc | `24x24` Xorg Pixmap (`2,304` B) + `96` B mask alloc |
| Unmapped, unembedded `is_docked == 1` (`1024x1024` `MSG_SHMIMAGE`) | `4,194,304` B Xorg Pixmap + `4,194,304` B SHM blit + 1M HLS conversions | `0` B (ignored until embedded `is_docked >= 2` or mapped) |
| Rendered pixels on live `dom0` `Xorg :0` (`24x24` tray icon) | `hash=bd1e2848 px00=0b1c38 px12=3773d8` | `hash=bd1e2848 px00=0b1c38 px12=3773d8` (identical) |
| Rendered pixels on `Xvfb` (full `24x24` & partial `4,4+16x16`, tint & bg) | `938e1d4b` / `938e1d4b` / `a925285a` / `83ca9652` | `938e1d4b` / `938e1d4b` / `a925285a` / `83ca9652` (identical, `4 MiB -> 1-2.3 KiB`) |

## Scope and Caveats
- Live `dom0` verification ran against real `Xorg :0`, real `shmoverride.so`, real Xen vchan/gntdev, and a local `_NET_SYSTEM_TRAY_S0` XEMBED manager on nested Qubes OS 4.3.2 (KSM enabled on KVM host; timing numbers are nested-lab observations only, while Pixmap dimensions, byte counts, and rendered pixel hashes are deterministic).
- Not tested with a full interactive XFCE/KDE desktop login session; `process_xevent_xembed()` (`is_docked = 2`) and `handle_map()` (`is_mapped = 1`) paths cover both XEMBED and non-XEMBED trays.
