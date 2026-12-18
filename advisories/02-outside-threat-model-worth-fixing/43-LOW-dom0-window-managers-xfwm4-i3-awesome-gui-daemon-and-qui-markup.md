# <a name="dom0-window-managers-xfwm4-i3-awesome-qubes-gui-daemon-screensaver-list-xorg-qubes_drv-input-proxy-event10-sudoers-and-qui-markup-escaping-non-qsb"></a>Qube popups can show above the lock screen, plus window-manager, GUI and markup fixes in dom0

On Qubes OS 4.3, qube popups can appear above the xfce4-screensaver lock screen. The GUI daemon recognises only `xscreensaver` by default. The open pull request [qubes-gui-daemon#201][gd201] fixes this. Extending the list alone, as this page's patch does, isn't enough.

No security vulnerability was demonstrated under the Qubes threat model. The test showed qube popups above the lock screen, but no input reaching a qube and no unlock. For the other items, the hostile review found that only dom0's own `qubes-guid` writes `_QUBES_LABEL` and `_QUBES_VMNAME`, so the window-manager items are dom0 defence in depth. `i3` and `awesome` are optional, and the rest are GUI and Xorg reliability fixes. They are still worth fixing: a locked screen should hide every qube window, and in `awesome` a `black`-labelled qube's border looks like dom0's.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW: defence in depth, UI hygiene and reliability. The lock-screen fix went upstream tagged `[bug:mid]`. |
| Threat model | Outside the QSB bar: dom0 defence in depth, optional window managers, and GUI and Xorg reliability |
| Shown by | Compiled components and a live Qubes OS 4.3.2 lock-screen test for the pull request |
| Upstream | Lock-screen fix: pull request open. The window-manager patches not sent. |
| Fix | Patches in this repository, and the pull request for the lock screen |
| Workaround | None |

## <a name="summary-of-verified-fixes"></a>What goes wrong

### Qube popups can show above the lock screen

`qubes-gui-daemon` keeps qube popups below a dom0 override-redirect window whose `WM_CLASS` name is in its `screensaver_names` list.  This page's patch adds Qubes 4.3's default `xfce4-screensaver`, `i3lock` and `kscreenlocker_greet`.

[qubes-gui-daemon#201][gd201] was tested on real hardware running Qubes OS 4.3.2, `xfwm4` and xfce4-screensaver. A qube mapped a popup for 50 ms every 100 ms. On `main`, the popup was above the blank lock screen in every mapped sample and showed in 143 of 5,270 frames. With only the list fix, it was still above in 6,486 of 15,001 samples. A remapped popup is often already below the locker. `restack_windows()` stops at the popup and misses the locker. `handle_map()` then raises the popup above it. With the second commit's full-stack search, the popup was above the locker in 0 of 18,209 samples ([proof][p201]).

The patch also resets `static` `data` in `load_png()`, checks for a NULL `XGetImage()` in `trayicon.c`, and fixes the `shm_segsz_mfns()` underflow and the `!xc_hnd` check in `shmoverride.c`.

### Window managers

| Window manager | Fix |
|---|---|
| `xfwm4` (`4.18` and `4.20`) | A fail-closed border fallback for windows that aren't dom0's, and fixes for `XFree` and decoration leaks |
| `i3` | `client.background` parser support (`9 -> 0` config errors), a custom-label fallback, and the unnamed `[vmname]` title prefix |
| `i3-settings-qubes` | An exact `_QUBES_VMNAME` property query, and the argument order of `insert()` in `qubes-i3status` |
| `awesome` | Distinct border colours for dom0 windows and for `black`-labelled qubes, which shared `#000000` |

### GUI agent and input proxy

`qubes-gui-agent-linux` gets fixes for the enqueue order of the grant FIFO for oversized windows, an `atoms` leak, and short-read and `EINTR` handling in `process_request()`. The `qubes-input-proxy` sudoers rule (`qubes-app-linux-input-proxy`) rejected `event10` and higher. The patch permits `/dev/input/event10`–`event999` and fixes `src/common.c`.

### Markup escaping in the Qubes tools

`qubes-desktop-linux-manager` (`qui`) escapes residual Pango markup in `VMWithIcon`, `AttachWidget`, `device_description()` and `DomainTray`, and fixes the `RemoteVM` `QubeClass` and `RowWrapper.__lt__`. `qubes-manager` escapes `action_killvm_triggered`, `finish_changes` and `handle_exception`. `qubes-desktop-linux-menu` fixes an `old_disable_recent` typo, and `qubes-video-companion` fixes the uninstalled dev script `WebcamFormats`.

## <a name="am-i-affected-read-only-check-in-dom0"></a>Am I affected?

Run this read-only check in dom0:

```bash
rpm -q xfwm4 qubes-gui-daemon qubes-desktop-linux-manager qubes-input-proxy
```

This affects Qubes OS 4.3 with its default xfce4-screensaver. No released `qubes-gui-daemon` has the fix yet, because #201 is still open.

## Fix and how it was tested

The `22` patches are in [`patches/verified/saturation/s4-dom0-wm-gui/`](../../patches/verified/saturation/s4-dom0-wm-gui/), in 11 repositories. `qubes-manager-{main,r43}.patch` stacks after [`frontiers/qubes-manager-{main,r43}.patch`](../../patches/verified/frontiers/README.md). The audit covered all 23 dom0 window-manager, lock-screen, X11 and GUI repositories ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s4-dom0-wm-gui-coverage.md)), and found 12 of them clean.

The tests used real `Xorg 21.1.23` (`qubes_drv.so`), `xfwm4 4.18.0` and `4.20.0`, `qubes-guid` and `shmoverride.so` (`-O2 -Wall -Wextra -Werror`, `0` `-Wno-*` flags), ASan/UBSan `i3 4.25.1` (`9 -> 0` parse errors), `awesome 4.3`, `sudo 1.9.17` (`visudo -c`), GTK3/Pango, and PyQt6 (`24/24` pristine and stacked `git am --whitespace=error` combinations).

A hostile review found four regressions in the first patches: `qubes_drv` mouse axis scaling, `xfwm4` dom0 window titles, `qubes-guid` `-Werror=clobbered`, and cold-X `awesome` styling. All four were verified fixed on the real compiled components, with zero `-Wno-*` flags. The test of the lock-screen pull request didn't cover `xscreensaver`, other screen lockers, a GUI domain such as `sys-gui`, or notifications.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Lock-screen popups | [qubes-gui-daemon#201][gd201] has been open since 13 December 2026. Its rebased branch was tested on 17 December ([proof][p201]). |
| Window managers | Not sent: no user or security impact shown, and marmarek asked on [qubes-vmm-xen#230][vmmxen230] that we not send minor pull requests |
| Device names in `qui-devices` | A related escaping fix went upstream with [Advisory 03][a03] as [qubes-issues#11384][i11384] and [qubes-desktop-linux-manager#366][dlm366], both open |
| The rest | No submission recorded |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

These GUI daemon and window-manager bugs affect window borders or clipboard state, or cause a clean `exit(1)`. No tested case showed memory corruption or control of the instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Results, proof files and command to repeat the check</summary>

The proof files its result as Class A1, which means that `PC` control is structurally absent.

The check inspected the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary with `readelf` and `elf_cfg_check.py`, together with [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`. It confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`. `update_work_area` exits or uses `goto` *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short. `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC and Clang, before the fix and after it with `-DFIX_APPLIED`), `canary_hits = 0` and `PC_CONTROLLED = 0`.

The proof is [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md), with its JSON verdict [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

</details>

## Corrections to this page

Correction, 18 December 2026: this page described the problem as a popup flicker of up to 2 ms. The live test for qubes-gui-daemon#201 showed qube popups above the xfce4-screensaver lock screen, and that the list fix alone is not enough.

The 3-byte out-of-bounds read claimed in `i3` was retracted because `libxcb` pads replies to at least 36 bytes.

## Review records

<details>
<summary>The hostile review (link)</summary>

The hostile review is [`06-opus-review-s4-dom0-wm-gui.md`](../../verification/verified-patches/saturation/reviews/06-opus-review-s4-dom0-wm-gui.md).  A `claude-fable-5-2` review was unavailable.

</details>

[gd201]: https://github.com/QubesOS/qubes-gui-daemon/pull/201
[p201]: ../../proofs/QubesOS__qubes-gui-daemon__201-rebase/README.md
[vmmxen230]: https://github.com/QubesOS/qubes-vmm-xen/pull/230
[a03]: 03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md
[i11384]: https://github.com/QubesOS/qubes-issues/issues/11384
[dlm366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366

Models used: finding and patches by models the records don't name, review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.