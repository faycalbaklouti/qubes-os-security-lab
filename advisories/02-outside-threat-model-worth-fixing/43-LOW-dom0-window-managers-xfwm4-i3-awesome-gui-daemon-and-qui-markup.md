# `dom0` window managers (`xfwm4`, `i3`, `awesome`), `qubes-gui-daemon` screensaver list, Xorg `qubes_drv`, `input-proxy` `event10+` sudoers, and `qui` markup escaping (non-QSB)

> **Non-QSB scope & verification summary:** Across all **23** `dom0` window-manager, lockscreen, X11, and GUI desktop repositories audited in `Lane S4` (`22` patch files across 11 repos; 12 repos verified clean), only `dom0`'s own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, so all 11 items are `dom0` defense-in-depth, optional WM (`i3`/`awesome`), or GUI/Xorg reliability fixes (`06-opus-review-s4`). Four v1 component regressions (`qubes_drv` mouse axis scaling, `xfwm4` `dom0` window titles, `qubes-guid` `-Werror=clobbered`, and cold-X `awesome` styling) were caught by `06-opus` and verified fixed on real compiled `Xorg 21.1.23`, `xfwm4 4.18.0`/`4.20.0`, `qubes-guid`, `awesome 4.3`, and ASan `i3 4.25.1` with zero `-Wno-*` flags.

In plain English: (1) in optional AwesomeWM, `dom0` windows and `black`-labeled untrusted qubes shared `#000000` borders, while Qubes's `i3` config failed 9 `client.background` lines; (2) `qubes-gui-daemon`'s default `screensaver_names` listed only `xscreensaver` (omitting Qubes 4.3's default `xfce4-screensaver`, `i3lock`, and `kscreenlocker_greet`, allowing brief <=2 ms popup flicker) and had minor `load_png`/`trayicon`/`shmoverride` bugs; (3) `qubes-input-proxy`'s sudoers rule rejected `event10+` input devices; and (4) `qubes-desktop-linux-manager` (`qui`) and `qubes-manager` had residual unescaped Pango/HTML markup paths.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, LOW defense-in-depth, UI hygiene & reliability)** |
| **Repositories audited** | All 23 `dom0` WM, lockscreen, X11, & GUI repos ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s4-dom0-wm-gui-coverage.md)) |
| **Real-component proof** | Real `Xorg 21.1.23` (`qubes_drv.so`), `xfwm4 4.18.0` & `4.20.0`, `qubes-guid` & `shmoverride.so` (`-O2 -Wall -Wextra -Werror`, `0` `-Wno-*` flags), ASan/UBSan `i3 4.25.1` (`9 -> 0` parse errors), `awesome 4.3`, `sudo 1.9.17` (`visudo -c`), GTK3/Pango, and PyQt6 (`24/24` pristine & stacked `git am --whitespace=error` combinations) |
| **Hostile review** | [`06-opus-review-s4-dom0-wm-gui.md`](../../verification/verified-patches/saturation/reviews/06-opus-review-s4-dom0-wm-gui.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/) (`22` patch files; note `qubes-manager-{main,r43}.patch` stacks after [`frontiers/qubes-manager-{main,r43}.patch`](../../patches/verified/frontiers/README.md)) |

## Summary of verified fixes

1. **Window managers (`xfwm4`, `i3`, `i3-settings-qubes`, `awesome`):** Fail-closed non-`dom0` border fallback and `XFree`/decoration leak fixes in `xfwm4` (`4.18` & `4.20`); `client.background` parser support (`9 -> 0` config errors), custom-label fallback, and unnamed `[vmname]` title prefix in `i3` *(v1's 3-byte OOB claim was retracted because `libxcb` pads replies to >=36 bytes)*; exact `_QUBES_VMNAME` property query & `qubes-i3status` `insert()` arg order in `i3-settings-qubes`; and distinct `dom0` vs `black`-qube border colors in `awesome`.
2. **`qubes-gui-daemon`, `qubes-gui-agent-linux`, & `qubes-app-linux-input-proxy`:** Adds `xfce4-screensaver`, `i3lock`, and `kscreenlocker_greet` to default `screensaver_names`, resets `static` `data` in `load_png()`, checks NULL `XGetImage()` in `trayicon.c`, and fixes `shm_segsz_mfns()` underflow / `!xc_hnd` check in `shmoverride.c`; fixes oversized-window grant-FIFO enqueue ordering, `atoms` leak, and `process_request()` short-read/`EINTR` handling in `qubes-gui-agent-linux`; and permits multi-digit `/dev/input/event10`–`event999` in `input-proxy` sudoers + `src/common.c` fixes.
3. **`qubes-desktop-linux-manager` (`qui`), `qubes-desktop-linux-menu`, `qubes-manager`, & `qubes-video-companion`:** Escapes residual Pango markup in `VMWithIcon`, `AttachWidget`, `device_description()`, and `DomainTray` + fixes `RemoteVM` `QubeClass` and `RowWrapper.__lt__`; fixes `old_disable_recent` typo in `qubes-desktop-linux-menu`; escapes `action_killvm_triggered`, `finish_changes`, and `handle_exception` in `qubes-manager`; and fixes uninstalled dev-script `WebcamFormats` in `qubes-video-companion`.

## Am I affected? (Read-only check in `dom0`)

```bash
rpm -q xfwm4 qubes-gui-daemon qubes-desktop-linux-manager qubes-input-proxy
```

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

