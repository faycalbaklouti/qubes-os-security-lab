# HELD: EXP-U10-ver-trayicon-bounded-pixmap-pr (QubesOS/qubes-gui-daemon)

Judge lane: JQ19-U10, 2026-12-12. Updated by lane UNBLOCK-TRAY, 2026-12-12 23:36Z.
Decision: **keep held on queue load only** (nothing posted).

- Upgraded bare-metal XFCE `:0` (`KSM=0`) proof (20 visually verified full-screen LFS PNGs):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/161ad469b89715d90087c35e56789fa4bcfecfcd/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap-xfce/README.md
- Earlier nested-lab / Fedora 41 ASan/UBSan `Xvfb` proof:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a00bb3ab6b12a71acfd1c2b41c63be275ed00b23/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap/README.md

## Status of JQ19-U10 Unblock Criteria

1. **[OPEN - SOLE REMAINING HOLD REASON] Queue load on `QubesOS/qubes-gui-daemon`.**
   Re-checked live via GitHub API at 2026-12-12 23:20Z: `QubesOS/qubes-gui-daemon` still has 9 open untriaged PRs from `faycalbaklouti` (`#190, #191, #193, #195, #196, #197, #198, #199, #200`). Keep held here until maintainers triage (merge, close, or review) at least a few of those existing PRs or ask for additional `qubes-gui-daemon` fixes.
2. **[100% DONE - UNBLOCK-TRAY, 2026-12-12 23:33Z] Live bare-metal dom0 XFCE panel verification (`KSM=0`).**
   Tested stock `qubes-gui-daemon-4.3.20-1.fc41` vs. patched `qubes-gui-daemon-4.3.20-1.trayfix.fc41` (unchanged `f02-qubes-gui-daemon-trayicon-bounded-pixmap.patch`, including `!vm_window->is_mapped && vm_window->is_docked < 2`) on bare-metal Qubes OS 4.3.2 `dom0` (`boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da`, `KSM=0`, `Xorg <public-ip>` `:0` `1024x768`, `xfce4-panel 4.18.6` `libsystray.so` `wrapper-2.0`) with throwaway AppVM `e2e-tray-app` (`fedora-44-xfce`) autostarting real `nm-applet` and GTK3 `Gtk.StatusIcon`:
   - `is_docked < 2` **PASSED 100%** with zero blank or missing icons across all 10 real XFCE panel states:
     - `tint` mode (default): initial boot (`hash=b14a3da4` stock == `b14a3da4` patched), dynamic update (`8bc06edb` == `8bc06edb`), hide (unmapped cleanly), re-show (`7ef8dcfd` == `7ef8dcfd`), live `xfce4-panel -r` panel restart (`7ef8dcfd` == `7ef8dcfd`), and full VM restart with pure XDG autostart (`b14a3da4` == `b14a3da4`).
     - `bg` mode (`gui-trayicon-mode=bg`): initial boot (`ef8c87df` == `ef8c87df`), dynamic update (`91a09048` == `91a09048`), hide (unmapped cleanly), and re-show (`7962db55` == `7962db55`).
   - Live bare-metal (`KSM=0`) `4096x4096` (`64 MiB`) window-dump amplification & `is_docked == 1` check:
     - `30x` `MSG_SHMIMAGE(0, 0, 24, 24)` on embedded tray icon: `2,559.68 ms` (`85.3 ms`/update) -> `8.69 ms` (`0.29 ms`/update, `294.6x` faster).
     - `5x` pipelined `1024x1024` `MSG_SHMIMAGE` while `is_docked == 1`: `59.31 ms` -> `0.19 ms` (`312x` faster).
   - Host restored to stock `qubes-gui-daemon-4.3.20-1.fc41` with `rpm -V` clean, `SWAP.log` updated, `e2e-tray-app` removed, and locks released. All 20 full-screen `1024x768` PNGs visually verified and published via Git LFS at `161ad469b89715d90087c35e56789fa4bcfecfcd`.
3. **[100% DONE - UNBLOCK-TRAY, 2026-12-12 23:36Z] Title, kind/priority, XEMBED mechanism note, and two-fold PR draft updated.**
   Updated `/srv/qubes-lab/runs/completion-20261212/UNBLOCK-TRAY/planned/pr-qubes-gui-daemon-trayicon-bounded-pixmap.md` (and synced `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/planned/pr-qubes-gui-daemon-trayicon-bounded-pixmap.md`) to title `gui-daemon: size tray icon pixmaps to the update region [bug:low]`, corrected the XEMBED mapping explanation (`xside.c` only maps docked windows in `process_xevent_xembed()` where `is_docked = 2`), embedded full-screen LFS screenshots, and kept at most two `<details>` folds. (Run standard Opus 5.5 clarity/prose judge pass when unholding.)
