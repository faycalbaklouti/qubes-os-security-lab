# UNBLOCK-TRAY: Bare-Metal XFCE Panel Live Verification Summary

- **Status:** `done`
- **Verdict on `is_docked < 2` gate:** **PASSED 100% on real bare-metal `dom0` XFCE panel** (zero blank or missing icons across initial VM boot, dynamic icon updates, hide, re-show, live `xfce4-panel -r` panel restart, and full VM restart in both `tint` and `bg` modes; no patch modification needed).
- **Evidence tier:** Live bare-metal Qubes OS 4.3.2 `dom0` (`KSM=0`, real `Xorg :0` `1024x768`, real `xfce4-panel 4.18.6` `libsystray.so`) + Fedora 41 ASan/UBSan `Xvfb` harness (`main` `4d8c2519ec70`).
- **Published Git LFS proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md
- **Tracker commit:** `161ad469b89715d90087c35e56789fa4bcfecfcd` (`20` visually verified full-screen `1024x768` PNGs stored in Git LFS)
- **Judge-queue status:** Kept held in `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/EXP-U10-ver-trayicon-bounded-pixmap-pr.md` solely pending maintainer triage of existing `QubesOS/qubes-gui-daemon` PRs `#190-#200`, with unblock criteria #2 (bare-metal XFCE panel proof) and #3 (`[bug:low]` title + 2-fold PR draft) marked 100% DONE.

## Bare-Metal Environment (`logs/bare-metal-xfce-e2e.log`)

- Host: Bare-metal Qubes OS 4.3.2 `dom0` (`boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`, `/sys/kernel/mm/ksm/run = 0`)
- Hypervisor & kernel: Xen `4.19.6`, Linux `6.18.64-1.qubes.fc41.x86_64`
- Desktop stack: `X.Org X Server <public-ip>` (`:0`, `1024x768`), `xfce4-panel 4.18.6` (`libsystray.so` `wrapper-2.0` owning `_NET_SYSTEM_TRAY_S0`)
- Stock RPMs (`rpm -V` clean before and after): `qubes-gui-daemon-4.3.20-1.fc41.x86_64` (`qubes-guid` SHA-256 `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04`)
- Patched RPMs (`rpms/qubes-gui-daemon-4.3.20-1.trayfix.fc41.x86_64.rpm`): `v4.3.20` + `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/patches/f02-qubes-gui-daemon-trayicon-bounded-pixmap.patch` (`qubes-guid` SHA-256 `7ee25d7e1c4f3d2eace835668ad5708f601a0c2c53a85e5080d131fa4fdb8510`)
- Throwaway AppVM: `e2e-tray-app` (`fedora-44-xfce`, orange label `0xf57900`, `netvm=""`, `network-manager` service enabled, XDG autostart running `nm-applet` and `/rw/usrlocal/bin/guest_tray_driver.py`; removed during cleanup)

## Stock vs. Patched Results (`logs/bare-metal-xfce-e2e.log`, `shots/*.png`)

| Check | Stock `4.3.20-1.fc41` | Patched `4.3.20-1.trayfix.fc41` | Screenshot Pair (`shots/`) |
|---|---|---|---|
| `tint` initial boot (`22x22+851+4` in `xfce4-panel`) | `hash=b14a3da4` (`9` colors, `px_mid=401f00`); `nm-applet` `51a4750b` | `hash=b14a3da4` (`9` colors, `px_mid=401f00`); `nm-applet` `51a4750b` | `stock-tint-01-initial.png` / `patched-tint-01-initial.png` |
| `tint` dynamic update (`+` -> hollow square) | `hash=8bc06edb` (`14` colors, `px_qtr=ffebd8`) | `hash=8bc06edb` (`14` colors, `px_qtr=ffebd8`) | `stock-tint-02-updated.png` / `patched-tint-02-updated.png` |
| `tint` hide (`set_visible(False)`) | `Gtk.StatusIcon` unmapped; `nm-applet` `IsViewable` | `Gtk.StatusIcon` unmapped; `nm-applet` `IsViewable` | `stock-tint-03-hidden.png` / `patched-tint-03-hidden.png` |
| `tint` re-show (`set_visible(True)`, 3 bars) | `hash=7ef8dcfd` (`16` colors, `px_qtr=401f00`) | `hash=7ef8dcfd` (`16` colors, `px_qtr=401f00`) | `stock-tint-04-reshown.png` / `patched-tint-04-reshown.png` |
| `tint` live `dom0` `xfce4-panel -r` restart | Re-embedded (`pid 2171 -> 1722384`); `hash=7ef8dcfd` | Re-embedded (`pid 1722384 -> 1724462`); `hash=7ef8dcfd` | `stock-tint-05-panel-restart.png` / `patched-tint-05-panel-restart.png` |
| `tint` full VM restart (pure XDG autostart) | `hash=b14a3da4` (`9` colors); `nm-applet` `51a4750b` | `hash=b14a3da4` (`9` colors); `nm-applet` `51a4750b` | `stock-tint-06-vm-restart.png` / `patched-tint-06-vm-restart.png` |
| `bg` initial boot (`gui-trayicon-mode=bg`) | `hash=ef8c87df` (`9` colors, `px_mid=102030`) | `hash=ef8c87df` (`9` colors, `px_mid=102030`) | `stock-bg-01-initial.png` / `patched-bg-01-initial.png` |
| `bg` dynamic update (`+` -> hollow square) | `hash=91a09048` (`14` colors, `px_qtr=eaebed`) | `hash=91a09048` (`14` colors, `px_qtr=eaebed`) | `stock-bg-02-updated.png` / `patched-bg-02-updated.png` |
| `bg` hide (`set_visible(False)`) | `Gtk.StatusIcon` unmapped; `nm-applet` `IsViewable` | `Gtk.StatusIcon` unmapped; `nm-applet` `IsViewable` | `stock-bg-03-hidden.png` / `patched-bg-03-hidden.png` |
| `bg` re-show (`set_visible(True)`, 3 bars) | `hash=7962db55` (`16` colors, `px_qtr=102030`) | `hash=7962db55` (`16` colors, `px_qtr=102030`) | `stock-bg-04-reshown.png` / `patched-bg-04-reshown.png` |
| Unembedded `is_docked == 1` (`5x` `1024x1024`) | `59.31 ms` pass 1 / `65.14 ms` pass 2 (`4,194,304` B/update) | `0.19 ms` pass 1 / `0.40 ms` pass 2 (`0` B/update, `312x` faster) | `logs/amp-guest-*-pass*.log` |
| Embedded `24x24` icon on `4096x4096` dump (`30x`) | `2,559.68 ms` (`1,273.31 ms` for `15x`; `67,108,864` B/update) | `8.69 ms` (`5.79 ms` for `15x`, `294.6x` faster; `2,304` B/update) | `logs/amp-guid-*-pass1.log` |

## Source Mechanism Audit & Draft Correction

Auditing `gui-daemon/xside.c` (`lines 2800-2985, 3828-3906`) confirmed that upstream `qubes-gui-daemon` never sets `vm_window->is_mapped = 1` on a docked window (`handle_map()` returns early when `vm_window->is_docked != 0`) and maps `vm_window->local_winid` only inside `process_xevent_xembed()` upon `XEMBED_EMBEDDED_NOTIFY` (`is_docked = 2`). Once mapped, Xorg's `Expose` event (`process_xevent_expose()` -> `do_shm_update()`) repaints from shared grant memory. We removed the inaccurate `"Non-XEMBED trays still update once mapped (is_mapped == 1)"` sentence from `planned/pr-qubes-gui-daemon-trayicon-bounded-pixmap.md` and replaced it with the verified `process_xevent_xembed()` + `Expose` mechanism.

## Lane Artifacts in `/srv/qubes-lab/runs/completion-20261212/UNBLOCK-TRAY/`

- `STATUS`: `done`
- `SUMMARY.md` & `results.json`: lane summary and machine-readable verification metrics
- `scripts/`: `run_e2e_xfce_tray.sh`, `dom0_inspect_tray.py`, `guest_tray_driver.py`, `guest_amp_vchan.c`
- `rpms/`: `qubes-gui-daemon-4.3.20-1.trayfix.fc41.x86_64.rpm` and subpackages built from `v4.3.20` + patch
- `shots/`: all 20 visually inspected `1024x768` `:0` PNG captures
- `logs/`: `bare-metal-xfce-e2e.log`, `amp-guest-stock-pass1.log`, `amp-guest-stock-pass2.log`, `amp-guest-patched-pass1.log`, `amp-guest-patched-pass2.log`, `amp-guid-stock-pass1.log`, `amp-guid-patched-pass1.log`
- `planned/pr-qubes-gui-daemon-trayicon-bounded-pixmap.md`: `[bug:low]` two-fold PR draft ready for Opus 5.5 clarity judge once PRs `#190-#200` receive maintainer triage
- `proof/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/`: published at `161ad469b89715d90087c35e56789fa4bcfecfcd`
