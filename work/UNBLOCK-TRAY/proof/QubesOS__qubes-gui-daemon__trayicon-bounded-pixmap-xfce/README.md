# Bare-metal XFCE Panel Proof: `qubes-gui-daemon` bounded tray-icon Pixmap and `is_docked < 2` gate

On Qubes OS 4.3.2 `dom0`, `tint_tray_and_update()` (default `trayicon_mode=tint`) and `fill_tray_bg_and_update()` (`trayicon_mode=bg`) allocate an `image_width x image_height` Xorg Pixmap and blit the entire guest backing image on every `MSG_SHMIMAGE`, even when the embedded tray icon in `xfce4-panel` is `22x22`. `handle_shmimage()` also runs this path while a docked window is still unmapped and waiting for `XEMBED_EMBEDDED_NOTIFY` (`is_docked == 1`).

Sizing the temporary Pixmap, SHM copy, and background bitmap mask to `w x h` and skipping `handle_shmimage()` while `!vm_window->is_mapped && vm_window->is_docked < 2` cuts `30` tray updates on a `4096x4096` (`64 MiB`) window dump from `2,559.68 ms` to `8.69 ms` (`294.6x` faster on bare metal with `KSM=0`) while rendering every real VM tray icon state bit-for-bit identically inside `dom0`'s real XFCE panel.

## Environment

- Bare-metal Qubes OS 4.3.2 `dom0` (`boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`, `KSM=0` via `/sys/kernel/mm/ksm/run = 0`)
- Xen `4.19.6`, Linux `6.18.64-1.qubes.fc41.x86_64`, `X.Org X Server <public-ip>` (`:0`, `1024x768`), `xfce4-panel 4.18.6` (`libsystray.so` `wrapper-2.0` owning `_NET_SYSTEM_TRAY_S0`)
- Stock RPM: `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`/usr/bin/qubes-guid` SHA-256 `dbc928611de9af1a...`)
- Patched RPM: `qubes-gui-daemon-4.3.20-1.trayfix.fc41.x86_64` (`/usr/bin/qubes-guid` SHA-256 `7ee25d7e1c4f3d2e...`, `patch.diff` applied cleanly to `v4.3.20` and `main` `4d8c2519ec70`)
- Guest AppVM: `e2e-tray-app` (`fedora-44-xfce`, orange label `0xf57900`, `netvm=""`, `network-manager` service enabled, XDG autostart running real `nm-applet` and GTK3 `Gtk.StatusIcon`)

## Before vs. After Results (Bare-Metal XFCE `:0`, `KSM=0`)

| Check | Stock `4.3.20-1.fc41` | Patched `4.3.20-1.trayfix.fc41` | Outcome |
|---|---|---|---|
| `tint` initial boot (`01-initial`, `22x22+851+4` in `xfce4-panel`) | `hash=b14a3da4` (`9` colors, `px_mid=401f00`); `nm-applet` `51a4750b` | `hash=b14a3da4` (`9` colors, `px_mid=401f00`); `nm-applet` `51a4750b` | Bit-for-bit identical |
| `tint` dynamic icon update (`02-updated`, `+` to hollow frame) | `hash=8bc06edb` (`14` colors, `px_qtr=ffebd8`) | `hash=8bc06edb` (`14` colors, `px_qtr=ffebd8`) | Bit-for-bit identical |
| `tint` hide (`03-hidden`, `set_visible(False)`) | `Gtk.StatusIcon` unmapped; `nm-applet` remains `IsViewable` | `Gtk.StatusIcon` unmapped; `nm-applet` remains `IsViewable` | Identical |
| `tint` re-show (`04-reshown`, `set_visible(True)`, 3 bars) | `hash=7ef8dcfd` (`16` colors, `px_qtr=401f00`) | `hash=7ef8dcfd` (`16` colors, `px_qtr=401f00`) | Bit-for-bit identical |
| `tint` live `dom0` panel restart (`05-panel-restart`, `xfce4-panel -r`) | Re-embedded in new panel PID; `hash=7ef8dcfd`, `nm-applet` `51a4750b` | Re-embedded in new panel PID; `hash=7ef8dcfd`, `nm-applet` `51a4750b` | Bit-for-bit identical |
| `tint` full VM restart (`06-vm-restart`, pure XDG autostart on reboot) | `hash=b14a3da4` (`9` colors); `nm-applet` `51a4750b` | `hash=b14a3da4` (`9` colors); `nm-applet` `51a4750b` | Bit-for-bit identical |
| `bg` mode (`gui-trayicon-mode=bg`: initial / update / hide / re-show) | `ef8c87df` / `91a09048` / hidden / `7962db55` (`px_mid=102030`) | `ef8c87df` / `91a09048` / hidden / `7962db55` (`px_mid=102030`) | Bit-for-bit identical |
| Unembedded `is_docked == 1` burst (`5x` `1024x1024` `MSG_SHMIMAGE`) | `59.31 ms` (`65.14 ms` pass 2); `4,194,304` B Pixmap/update on `Xvfb` | `0.19 ms` (`0.40 ms` pass 2, `312x` faster); `0` B Pixmap on `Xvfb` | Eliminated pre-embed draw |
| Embedded `24x24` tray icon on `4096x4096` (`64 MiB`) dump (`30x` updates) | `2,559.68 ms` (`85.3 ms`/update); `67,108,864` B Pixmap/update on `Xvfb` | `8.69 ms` (`0.29 ms`/update, `294.6x` faster); `2,304` B Pixmap on `Xvfb` | `29,127x` smaller Pixmap |

## Why `is_docked < 2` Does Not Break Real Tray Icons

In upstream `gui-daemon/xside.c`, `handle_map()` ignores docked windows (`if (vm_window->is_docked) return;`), and `handle_dock()` sends `SYSTEM_TRAY_REQUEST_DOCK` with `vm_window->is_docked = 1` without mapping the local X11 window. `qubes-guid` maps a docked window only in `process_xevent_xembed()` upon receiving `XEMBED_EMBEDDED_NOTIFY` (`ev->data.l[1] == XEMBED_EMBEDDED_NOTIFY`), which sets `vm_window->is_docked = 2` and calls `XMapWindow()`. Once mapped inside `xfce4-panel`, Xorg delivers `Expose` (`process_xevent_expose()` -> `do_shm_update()`) and `MapNotify` (`MSG_MAP` / `MSG_CONFIGURE` to the guest), painting the icon from shared grant memory even if an earlier pre-embed `MSG_SHMIMAGE` arrived while `is_docked == 1`. On `xfce4-panel -r`, `dock_all_windows()` re-sends `SYSTEM_TRAY_REQUEST_DOCK` to the new tray owner while `is_docked` is already `2`, and the new panel re-embeds and exposes every icon cleanly.

## Full-Screen `:0` Screenshots (`1024x768`, Git LFS)

All 20 full-screen `dom0` `:0` captures are in [`shots/`](shots/):

- `tint` mode (stock vs. patched):
  - Initial boot (`Pattern A` `+`): [`shots/stock-tint-01-initial.png`](shots/stock-tint-01-initial.png) vs. [`shots/patched-tint-01-initial.png`](shots/patched-tint-01-initial.png)
  - Dynamic update (`Pattern B` hollow square): [`shots/stock-tint-02-updated.png`](shots/stock-tint-02-updated.png) vs. [`shots/patched-tint-02-updated.png`](shots/patched-tint-02-updated.png)
  - Hidden (`set_visible(False)`): [`shots/stock-tint-03-hidden.png`](shots/stock-tint-03-hidden.png) vs. [`shots/patched-tint-03-hidden.png`](shots/patched-tint-03-hidden.png)
  - Re-shown (`Pattern C` 3 bars): [`shots/stock-tint-04-reshown.png`](shots/stock-tint-04-reshown.png) vs. [`shots/patched-tint-04-reshown.png`](shots/patched-tint-04-reshown.png)
  - After `xfce4-panel -r` panel restart: [`shots/stock-tint-05-panel-restart.png`](shots/stock-tint-05-panel-restart.png) vs. [`shots/patched-tint-05-panel-restart.png`](shots/patched-tint-05-panel-restart.png)
  - After full VM restart (XDG autostart): [`shots/stock-tint-06-vm-restart.png`](shots/stock-tint-06-vm-restart.png) vs. [`shots/patched-tint-06-vm-restart.png`](shots/patched-tint-06-vm-restart.png)
- `bg` mode (`gui-trayicon-mode=bg`, stock vs. patched):
  - Initial boot: [`shots/stock-bg-01-initial.png`](shots/stock-bg-01-initial.png) vs. [`shots/patched-bg-01-initial.png`](shots/patched-bg-01-initial.png)
  - Dynamic update: [`shots/stock-bg-02-updated.png`](shots/stock-bg-02-updated.png) vs. [`shots/patched-bg-02-updated.png`](shots/patched-bg-02-updated.png)
  - Hidden: [`shots/stock-bg-03-hidden.png`](shots/stock-bg-03-hidden.png) vs. [`shots/patched-bg-03-hidden.png`](shots/patched-bg-03-hidden.png)
  - Re-shown: [`shots/stock-bg-04-reshown.png`](shots/stock-bg-04-reshown.png) vs. [`shots/patched-bg-04-reshown.png`](shots/patched-bg-04-reshown.png)

### Visual Preview (Stock vs. Patched on Real `dom0` XFCE `:0`)

Stock `4.3.20-1.fc41` (`tint`, initial boot):

![Stock 4.3.20-1.fc41 XFCE panel initial boot](shots/stock-tint-01-initial.png)

Patched `4.3.20-1.trayfix.fc41` (`tint`, initial boot):

![Patched 4.3.20-1.trayfix.fc41 XFCE panel initial boot](shots/patched-tint-01-initial.png)

Patched `4.3.20-1.trayfix.fc41` (`tint`, after `xfce4-panel -r` restart):

![Patched 4.3.20-1.trayfix.fc41 after xfce4-panel -r](shots/patched-tint-05-panel-restart.png)

Patched `4.3.20-1.trayfix.fc41` (`bg` mode, dynamic update):

![Patched 4.3.20-1.trayfix.fc41 bg mode updated](shots/patched-bg-02-updated.png)

## Files in This Proof

- [`patch.diff`](patch.diff): minimal patch against `QubesOS/qubes-gui-daemon` (`main` `4d8c2519ec70` and `v4.3.20`)
- [`bare-metal-xfce-e2e.log`](bare-metal-xfce-e2e.log): full bare-metal `dom0` console trace (`KSM=0`, stock vs. patched lifecycle, amplification timings, and `rpm -V` clean revert)
- [`amp-guid-stock-pass1.log`](amp-guid-stock-pass1.log) and [`amp-guid-patched-pass1.log`](amp-guid-patched-pass1.log): verbose `qubes-guid -v -v` logs during the `4096x4096` window-dump amplification runs
- [`asan-xvfb-and-pixels.log`](asan-xvfb-and-pixels.log): Fedora 41 `-fsanitize=address,undefined` `Xvfb` deterministic `XCreatePixmap` byte-count and partial-update (`4,4+16x16`) pixel-equality log

## Scope Notes

- Verified live on bare-metal Qubes OS 4.3.2 `dom0` with `xfce4-panel 4.18.6` (`KSM=0`). Not tested on KDE Plasma (`xembedsniproxy`) or a separate `sys-gui` GuiVM.
- Note on `nm-applet` icon appearance: in a Fedora 44 AppVM on a light XFCE panel without `whitehack`, `nm-applet`'s light symbolic glyph renders as solid `0xffffff` (`hash=51a4750b`) under both stock and patched `qubes-gui-daemon`; the companion GTK3 `Gtk.StatusIcon` exercises multi-color geometric patterns (`9` to `16` distinct colors) across both `tint` and `bg` modes.
