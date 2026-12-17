# Title
`gui-daemon: size tray icon pixmaps to the update region [bug:low]`

# Target
- Repository: `QubesOS/qubes-gui-daemon` (base branch `main` `4d8c2519ec70`; applies identically to `v4.3.20` / R4.3.2)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/patches/f02-qubes-gui-daemon-trayicon-bounded-pixmap.patch`
- Bare-metal XFCE Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md

# PR Body

A guest attaching a large window dump (for example `4096x4096`, `64 MiB`) to a docked tray icon causes `qubes-guid` to allocate and copy a full `image_width x image_height` Xorg Pixmap on every `MSG_SHMIMAGE` update, even when the embedded tray icon in `xfce4-panel` is `22x22` or has not been embedded yet.

In `gui-daemon/trayicon.c`, `tint_tray_and_update()` (`trayicon_mode=tint`, the default) and `fill_tray_bg_and_update()` (`trayicon_mode=bg`) receive the clamped `(x, y, w, h)` region from `do_shm_update()`, yet allocate a `vm_window->image_width x vm_window->image_height` temporary Pixmap and copy the entire backing image before reading `w x h` pixels. `handle_shmimage()` also checks `!vm_window->is_mapped && !vm_window->is_docked`, so an unmapped docked window still waiting for `XEMBED_EMBEDDED_NOTIFY` (`is_docked == 1`) runs the full tray-coloring path before `process_xevent_xembed()` sets `is_docked = 2` and maps the window.

This change sizes the temporary Pixmap, SHM copy, and `fill_tray_bg_and_update()` mask allocation to `w x h` only, and skips `handle_shmimage()` while `!vm_window->is_mapped && vm_window->is_docked < 2`. Once `XEMBED_EMBEDDED_NOTIFY` maps the icon (`is_docked = 2`), Xorg's `Expose` event (`process_xevent_expose()`) and subsequent guest updates paint it normally.

Tested end to end on bare-metal Qubes OS 4.3.2 `dom0` (`KSM=0`, Xen `4.19.6`, Linux `6.18.64-1.qubes.fc41.x86_64`, `Xorg <public-ip>` `:0` at `1024x768`, `xfce4-panel 4.18.6`, `qubes-gui-daemon-4.3.20-1.fc41`) and in a Fedora 41 `Xvfb` ASan/UBSan harness against `main` (`4d8c2519ec70`). Not tested on KDE Plasma (`xembedsniproxy`) or a separate `sys-gui` GuiVM. Full proof and all 20 full-screen PNGs: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md).

| Check | Stock `4.3.20-1.fc41` | With Patch |
|---|---|---|
| Embedded `24x24` tray icon on `4096x4096` dump (`30x` `MSG_SHMIMAGE`, bare metal `KSM=0`) | `2,559.68 ms` (`67,108,864` B Pixmap/update) | `8.69 ms` (`2,304` B Pixmap/update, `294.6x` faster) |
| Unembedded `is_docked == 1` burst (`5x` `1024x1024` `MSG_SHMIMAGE`, bare metal `KSM=0`) | `59.31 ms` (`4,194,304` B Pixmap/update) | `0.19 ms` (`0` B Pixmap/update) |
| Real XFCE panel tray lifecycle (`tint`: boot, update, hide, re-show, `xfce4-panel -r`, VM restart) | `b14a3da4` / `8bc06edb` / hidden / `7ef8dcfd` / `7ef8dcfd` / `b14a3da4` | Bit-for-bit identical in all 6 states |
| Real XFCE panel tray lifecycle (`bg`: boot, update, hide, re-show) | `ef8c87df` / `91a09048` / hidden / `7962db55` | Bit-for-bit identical in all 4 states |

Stock `4.3.20-1.fc41` (`tint`, initial boot on `:0`):

![Stock 4.3.20-1.fc41 XFCE panel initial boot](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/shots/stock-tint-01-initial.png)

Patched `4.3.20-1.trayfix.fc41` (`tint`, initial boot and after `xfce4-panel -r` on `:0`):

![Patched 4.3.20-1.trayfix.fc41 XFCE panel initial boot](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/shots/patched-tint-01-initial.png)

![Patched 4.3.20-1.trayfix.fc41 after xfce4-panel -r](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/shots/patched-tint-05-panel-restart.png)

<details>
<summary>Bare-metal Qubes OS 4.3.2 dom0 XFCE :0 trace (KSM=0, stock 4.3.20-1.fc41 vs patched)</summary>

```text
=== [ENVIRONMENT] Bare-metal Qubes OS 4.3.2 dom0 ===
timestamp: 2026-12-12T23:28:28Z
hostname: dom0
boot_id: 2b9452b8-8c8e-474c-81a2-e988c10e27da
ksm_run: 0
release: Qubes release 4.3.2 (R4.3)
kernel: 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
xfce4-panel 4.18.6 (Xfce 4.18)
X.Org X Server <public-ip>
qubes-gui-daemon-4.3.20-1.fc41.x86_64
STOCK_RPM_VERIFY_CLEAN

=== STOCK 4.3.20-1.fc41 (tint + bg + 4096x4096 amplification) ===
[TRAY_INSPECT stock-tint-01-initial] _NET_SYSTEM_TRAY_S0=0x2600007 (wrapper-2.0)
  VMWIN xid=0x3e0019a name='e2e-gtk-statusicon' map=IsViewable geom=22x22+851+4 in_xfce_panel=True
    win_pixels : hash=b14a3da4 uniq_colors=9 px00=ffffff px_qtr=ffffff px_mid=401f00
    root_pixels: hash=b14a3da4 uniq_colors=9 px00=ffffff px_qtr=ffffff px_mid=401f00
  VMWIN xid=0x3e00192 name='NetworkManager Applet' map=IsViewable geom=22x22+875+4 in_xfce_panel=True
    win_pixels : hash=51a4750b uniq_colors=1 px00=ffffff px_qtr=ffffff px_mid=ffffff
[TRAY_INSPECT stock-tint-02-updated]  hash=8bc06edb uniq_colors=14 px00=ffffff px_qtr=ffebd8 px_mid=401f00
[TRAY_INSPECT stock-tint-03-hidden]   e2e-gtk-statusicon unmapped; nm-applet IsViewable hash=51a4750b
[TRAY_INSPECT stock-tint-04-reshown]  hash=7ef8dcfd uniq_colors=16 px00=ffffff px_qtr=401f00 px_mid=401f00
--- xfce4-panel -r (pid 2171 -> 1722384) ---
[TRAY_INSPECT stock-tint-05-panel-restart] hash=7ef8dcfd uniq_colors=16; nm-applet IsViewable hash=51a4750b
--- qvm-shutdown --wait e2e-tray-app && qvm-start e2e-tray-app ---
[TRAY_INSPECT stock-tint-06-vm-restart]    hash=b14a3da4 uniq_colors=9;  nm-applet IsViewable hash=51a4750b
[TRAY_INSPECT stock-bg-01..04] ef8c87df / 91a09048 / hidden / 7962db55
AMP_UNEMBEDDED_DONE 5x_1024x1024_while_is_docked_1 elapsed_ms=59.31
AMP_EMBEDDED_DONE 30x_24x24_shmimage_on_4096x4096_dump elapsed_ms=2559.68

=== PATCHED 4.3.20-1.trayfix.fc41 (tint + bg + 4096x4096 amplification) ===
[TRAY_INSPECT patched-tint-01-initial] _NET_SYSTEM_TRAY_S0=0x2600007 (wrapper-2.0)
  VMWIN xid=0x3e0019a name='e2e-gtk-statusicon' map=IsViewable geom=22x22+851+4 in_xfce_panel=True
    win_pixels : hash=b14a3da4 uniq_colors=9 px00=ffffff px_qtr=ffffff px_mid=401f00
    root_pixels: hash=b14a3da4 uniq_colors=9 px00=ffffff px_qtr=ffffff px_mid=401f00
  VMWIN xid=0x3e00192 name='NetworkManager Applet' map=IsViewable geom=22x22+875+4 in_xfce_panel=True
    win_pixels : hash=51a4750b uniq_colors=1 px00=ffffff px_qtr=ffffff px_mid=ffffff
[TRAY_INSPECT patched-tint-02-updated]  hash=8bc06edb uniq_colors=14 px00=ffffff px_qtr=ffebd8 px_mid=401f00
[TRAY_INSPECT patched-tint-03-hidden]   e2e-gtk-statusicon unmapped; nm-applet IsViewable hash=51a4750b
[TRAY_INSPECT patched-tint-04-reshown]  hash=7ef8dcfd uniq_colors=16 px00=ffffff px_qtr=401f00 px_mid=401f00
--- xfce4-panel -r (pid 1722384 -> 1724462) ---
[TRAY_INSPECT patched-tint-05-panel-restart] hash=7ef8dcfd uniq_colors=16; nm-applet IsViewable hash=51a4750b
--- qvm-shutdown --wait e2e-tray-app && qvm-start e2e-tray-app ---
[TRAY_INSPECT patched-tint-06-vm-restart]    hash=b14a3da4 uniq_colors=9;  nm-applet IsViewable hash=51a4750b
[TRAY_INSPECT patched-bg-01..04] ef8c87df / 91a09048 / hidden / 7962db55
AMP_UNEMBEDDED_DONE 5x_1024x1024_while_is_docked_1 elapsed_ms=0.19
AMP_EMBEDDED_DONE 30x_24x24_shmimage_on_4096x4096_dump elapsed_ms=8.69

=== [CLEANUP] ===
qubes-gui-daemon-4.3.20-1.fc41.x86_64
RPM_VERIFY_CLEAN
```

</details>

<details>
<summary>Fedora 41 ASan/UBSan Xvfb Pixmap byte-count and partial-update pixel-equality check (main 4d8c251)</summary>

```text
=== ASan/UBSan Xvfb F02 BEFORE (stock main 4d8c251) ===
[F02-UNEMBEDDED] is_docked==1 unmapped pixmap_bytes=4194304 shm_put_bytes=4194304
[F02-EMBEDDED-TINT] 24x24 tray icon: pixmap=4096x4096 pixmap_bytes=67108864 shm_put_bytes=67108864
[F02-EMBEDDED-BG] 24x24 tray icon: pixmap=4096x4096 pixmap_bytes=67108864 shm_put_bytes=67108864
=== ASan/UBSan Xvfb F02 AFTER (patched main) ===
[F02-UNEMBEDDED] is_docked==1 unmapped pixmap_bytes=0 shm_put_bytes=0
[F02-EMBEDDED-TINT] 24x24 tray icon: pixmap=24x24 pixmap_bytes=2304 shm_put_bytes=2304
[F02-EMBEDDED-BG] 24x24 tray icon: pixmap=24x24 pixmap_bytes=2304 shm_put_bytes=2304
=== Bit-for-bit pixel equality check (full 24x24 & partial 4,4+16x16, tint & bg) ===
STOCK:   tint_full=938e1d4b(4194304B) tint_part=938e1d4b(4194304B) bg_full=a925285a(4194304B) bg_part=83ca9652(4194304B)
PATCHED: tint_full=938e1d4b(2304B) tint_part=938e1d4b(1024B) bg_full=a925285a(2304B) bg_part=83ca9652(1600B)
```

</details>

Written with AI assistance.
