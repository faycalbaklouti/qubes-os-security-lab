# qubes-gui-daemon: tray icon updates sized to the icon, tested in the real dom0 XFCE panel

The GUI daemon in dom0 allocates an X pixmap as large as the whole window image that the qube shares, and copies all of it, for every update of a tray icon. It does so even when the icon in the panel is 22x22 pixels, and even before the panel has embedded the icon. A patch that sizes the work to the icon cuts 30 updates on a 4096x4096 image from 2,559.68 ms to 8.69 ms.

Every real tray icon state that was tested looks the same with the stock and the patched daemon, bit for bit, in the real dom0 XFCE panel. The run was on Qubes OS 4.3.2 on physical hardware, with KSM off. The full console trace is [`bare-metal-xfce-e2e.log`](bare-metal-xfce-e2e.log).

No pull request had been opened for this patch when checked on 15 December 2026. The [coverage page](../../docs/uncovered-territories-coverage-2026-12-12.md) of this tracker lists it as held. An [earlier record](../QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap/README.md) has the first live run and the sanitizer run.

## What the patch changes

`tint_tray_and_update()` handles the default mode, `trayicon_mode=tint`. `fill_tray_bg_and_update()` handles `trayicon_mode=bg`. On every `MSG_SHMIMAGE` both allocate an `image_width x image_height` Xorg Pixmap and blit the entire backing image of the guest. `handle_shmimage()` also runs this path while a docked window is still unmapped and waits for `XEMBED_EMBEDDED_NOTIFY`. In that state `is_docked == 1`.

The patch ([`patch.diff`](patch.diff)) sizes the temporary Pixmap, the SHM copy and the background bitmap mask to `w x h`. It also skips `handle_shmimage()` while `!vm_window->is_mapped && vm_window->is_docked < 2`.

## Result

The stock build is `4.3.20-1.fc41` and the patched build is `4.3.20-1.trayfix.fc41`. Both ran on the real XFCE display `:0`, with `KSM=0`.

### Real tray icon states

Stock and patched gave the same values in every row: the icon pixels are bit-for-bit identical.

| State | Both builds |
|---|---|
| `tint`, initial boot (`01-initial`) | `hash=b14a3da4` (`9` colors, `px_mid=401f00`), `nm-applet` `51a4750b` |
| `tint`, dynamic icon update (`02-updated`) | `hash=8bc06edb` (`14` colors, `px_qtr=ffebd8`) |
| `tint`, hide (`03-hidden`) | `Gtk.StatusIcon` unmapped, `nm-applet` remains `IsViewable` |
| `tint`, re-show (`04-reshown`) | `hash=7ef8dcfd` (`16` colors, `px_qtr=401f00`) |
| `tint`, live panel restart (`05-panel-restart`) | re-embedded in a new panel PID, `hash=7ef8dcfd`, `nm-applet` `51a4750b` |
| `tint`, full qube restart (`06-vm-restart`) | `hash=b14a3da4` (`9` colors), `nm-applet` `51a4750b` |
| `bg` mode: initial / update / hide / re-show | `ef8c87df` / `91a09048` / hidden / `7962db55` (`px_mid=102030`) |

Notes on the states:

- At the initial boot the icon is at `22x22+851+4` in `xfce4-panel`.
- The update changes the icon from a `+` to a hollow frame.
- The hide is `set_visible(False)`. The re-show is `set_visible(True)`, with 3 bars.
- The panel restart is `xfce4-panel -r` in `dom0`.
- The qube restart starts the icons by pure XDG autostart on reboot.
- The `bg` mode is `gui-trayicon-mode=bg`.

### Updates before the icon is embedded

A burst of 5x 1024x1024 `MSG_SHMIMAGE` while `is_docked == 1`:

| Build | Time on this machine | Pixmap on `Xvfb` |
|---|---|---|
| Stock | 59.31 ms (65.14 ms in pass 2) | 4,194,304 B per update |
| Patched | 0.19 ms, 312x faster (0.40 ms in pass 2) | 0 B |

The patched daemon no longer draws before the embed.

### Updates of an embedded icon on a large window image

30x updates of an embedded 24x24 tray icon on a 4096x4096 (64 MiB) dump:

| Build | Time on this machine | Pixmap on `Xvfb` |
|---|---|---|
| Stock | 2,559.68 ms (85.3 ms per update) | 67,108,864 B per update |
| Patched | 8.69 ms (0.29 ms per update, 294.6x faster) | 2,304 B |

The patched Pixmap is `29,127x` smaller: 2,304 B against 67,108,864 B. The times are from this machine. The Pixmap byte counts are from the `Xvfb` run under the sanitizers.

## Why `is_docked < 2` does not break real tray icons

The steps below are in upstream `gui-daemon/xside.c`.

1. `handle_dock()` sends `SYSTEM_TRAY_REQUEST_DOCK`. It sets `vm_window->is_docked = 1` and does not map the local X11 window.
2. `handle_map()` ignores docked windows: `if (vm_window->is_docked) return;`.
3. The daemon maps a docked window only in `process_xevent_xembed()`, when it receives `XEMBED_EMBEDDED_NOTIFY`. The test there is `ev->data.l[1] == XEMBED_EMBEDDED_NOTIFY`.
4. That handler sets `vm_window->is_docked = 2` and calls `XMapWindow()`.
5. Once the window is mapped inside the panel, Xorg delivers `Expose` and `MapNotify`. The first goes through `process_xevent_expose()` -> `do_shm_update()`. The second sends `MSG_MAP` / `MSG_CONFIGURE` to the guest.
6. So the icon is painted from shared grant memory, even if an earlier `MSG_SHMIMAGE` arrived before the embed, while `is_docked == 1`.
7. On a panel restart, `dock_all_windows()` sends `SYSTEM_TRAY_REQUEST_DOCK` again, to the new tray owner. `is_docked` is already `2` then, and the new panel re-embeds and exposes every icon cleanly.

## Screenshots

All 20 captures are in [`shots/`](shots/). Each shows the full dom0 screen `:0` at 1024x768, and they are stored with Git LFS.

| State | Stock | Patched |
|---|---|---|
| `tint`: initial boot, `Pattern A` `+` | [shot](shots/stock-tint-01-initial.png) | [shot](shots/patched-tint-01-initial.png) |
| `tint`: dynamic update, `Pattern B` hollow square | [shot](shots/stock-tint-02-updated.png) | [shot](shots/patched-tint-02-updated.png) |
| `tint`: hidden | [shot](shots/stock-tint-03-hidden.png) | [shot](shots/patched-tint-03-hidden.png) |
| `tint`: re-shown, `Pattern C` 3 bars | [shot](shots/stock-tint-04-reshown.png) | [shot](shots/patched-tint-04-reshown.png) |
| `tint`: after `xfce4-panel -r` panel restart | [shot](shots/stock-tint-05-panel-restart.png) | [shot](shots/patched-tint-05-panel-restart.png) |
| `tint`: after full qube restart (XDG autostart) | [shot](shots/stock-tint-06-vm-restart.png) | [shot](shots/patched-tint-06-vm-restart.png) |
| `bg`: initial boot | [shot](shots/stock-bg-01-initial.png) | [shot](shots/patched-bg-01-initial.png) |
| `bg`: dynamic update | [shot](shots/stock-bg-02-updated.png) | [shot](shots/patched-bg-02-updated.png) |
| `bg`: hidden | [shot](shots/stock-bg-03-hidden.png) | [shot](shots/patched-bg-03-hidden.png) |
| `bg`: re-shown | [shot](shots/stock-bg-04-reshown.png) | [shot](shots/patched-bg-04-reshown.png) |

When it is shown, the test icon is in the top panel, to the right of the battery icon. The white square beside it is `nm-applet`.

In a Fedora 44 app qube on a light XFCE panel without `whitehack`, its light symbolic glyph renders as solid `0xffffff`. That gives `hash=51a4750b`, with the stock and with the patched `qubes-gui-daemon`. The GTK3 `Gtk.StatusIcon` beside it exercises geometric patterns with 9 to 16 distinct colors, in both the tint and the bg mode.

![Stock 4.3.20-1.fc41 XFCE panel initial boot](shots/stock-tint-01-initial.png)

Stock `4.3.20-1.fc41`, `tint`, initial boot.

![Patched 4.3.20-1.trayfix.fc41 XFCE panel initial boot](shots/patched-tint-01-initial.png)

Patched `4.3.20-1.trayfix.fc41`, `tint`, initial boot.

![Patched 4.3.20-1.trayfix.fc41 after xfce4-panel -r](shots/patched-tint-05-panel-restart.png)

Patched `4.3.20-1.trayfix.fc41`, `tint`, after the panel restart.

![Patched 4.3.20-1.trayfix.fc41 bg mode updated](shots/patched-bg-02-updated.png)

Patched `4.3.20-1.trayfix.fc41`, `bg` mode, dynamic update.

## Environment

- Qubes OS 4.3.2 `dom0` on physical hardware, `boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Kernel samepage merging was off: `KSM=0` via `/sys/kernel/mm/ksm/run = 0`. So it had no effect on the timing above.
- Xen `4.19.6` and Linux `6.18.64-1.qubes.fc41.x86_64`.
- Display: X.Org X Server, version 1.21.1.23, on `:0` at 1024x768.
- Panel: `xfce4-panel 4.18.6`. Its `libsystray.so` runs in `wrapper-2.0`. It owns `_NET_SYSTEM_TRAY_S0`.
- Stock RPM: `qubes-gui-daemon-4.3.20-1.fc41.x86_64`. Its `/usr/bin/qubes-guid` has SHA-256 `dbc928611de9af1a...`.
- Patched RPM: `qubes-gui-daemon-4.3.20-1.trayfix.fc41.x86_64`. Its `/usr/bin/qubes-guid` has SHA-256 `7ee25d7e1c4f3d2e...`.
- The patch applied cleanly to `v4.3.20`, and to main at `4d8c2519ec70`.
- Test qube: an app qube on `fedora-44-xfce` with the orange label `0xf57900`. It has `netvm=""`, and its `network-manager` service is enabled. XDG autostart runs the real `nm-applet` and a GTK3 `Gtk.StatusIcon`.

## Files

- [`patch.diff`](patch.diff): the minimal patch against QubesOS/qubes-gui-daemon. It is for main at `4d8c2519ec70` and for `v4.3.20`.
- [`bare-metal-xfce-e2e.log`](bare-metal-xfce-e2e.log): the full console trace of `dom0`. It has the stock and patched lifecycle, the amplification timings and the clean `rpm -V` after the revert, all with `KSM=0`.
- [`amp-guid-stock-pass1.log`](amp-guid-stock-pass1.log) and [`amp-guid-patched-pass1.log`](amp-guid-patched-pass1.log): the verbose daemon logs of the amplification runs. They come from `qubes-guid -v -v` on the 4096x4096 window dump.
- [`asan-xvfb-and-pixels.log`](asan-xvfb-and-pixels.log): the Xvfb run in Fedora 41 with `-fsanitize=address,undefined`. It has the `XCreatePixmap` byte counts and a pixel-equality check for a partial update at `4,4+16x16`.

## Not covered

- KDE Plasma with `xembedsniproxy`, and a separate `sys-gui` interface qube. The run was on `dom0` with `xfce4-panel 4.18.6`.

Models used: tests by a model that the test record doesn't name, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
