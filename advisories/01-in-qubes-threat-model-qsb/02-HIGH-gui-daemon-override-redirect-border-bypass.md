# GUI daemon: a qube can show a popup window without its colored border (QSB-128)

A compromised qube can hide the colored Qubes border of its popup windows on the dom0 screen. That border is the only sign of which qube owns such a window. In a live test on Qubes OS 4.3.2, the stock GUI daemon painted none of the 1264 border pixels of a raised test popup in the qube's red label color. A popup without its colored border could imitate a dialog of dom0, such as a password prompt. That imitation was not staged.

## What to do

Install `qubes-gui-daemon` 4.3.20 or later in dom0, and in any template used for an interface qube, then restart your running qubes. It contains the Qubes developers' fix, and [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) is the official bulletin for this bug. `qubes-gui-daemon-4.3.20-1.fc41` went to the testing repositories first and reached the stable current repository on 16 December 2026 ([updates-status#7078](https://github.com/QubesOS/updates-status/issues/7078)), so a normal update installs it.

### Am I affected?

This read-only check in dom0 shows the installed version and the override-redirect settings:

```bash
rpm -q qubes-gui-daemon
qvm-features dom0 gui-default-override-redirect 2>/dev/null || echo "default (allow)"
for vm in $(qvm-ls --raw-list); do
  v=$(qvm-features "$vm" gui-override-redirect 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: gui-override-redirect=$v"
done
```

You are affected if two things hold. First, `qubes-gui-daemon` is older than 4.3.20 and doesn't carry the patch from this page. This repository tested 4.3.18 live, and the affected functions are identical in 4.3.19 and in upstream commit `9d1dc9648e7f`. Second, override-redirect windows are not disabled for the qube. The qube's own setting `gui-override-redirect` decides first. A qube without it follows `gui-default-override-redirect` of its GUI qube, which is dom0 by default. Only the value `disabled` protects the qube, and by default neither setting exists.

Until you install the update, disable override-redirect windows in dom0 for individual high-risk untrusted qubes. This breaks popup menus, tooltips and dropdowns inside those qubes.

```bash
# In dom0, disable override_redirect for a specific untrusted qube (restart the qube afterwards):
qvm-features untrusted gui-override-redirect disabled

# To revert later after patching qubes-gui-daemon:
qvm-features -D untrusted gui-override-redirect
```

Revert the setting once `rpm -q qubes-gui-daemon` shows `4.3.20` or later and the qube has been restarted. If you also want protection from the separate issue in [`08-MEDIUM`](08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), keep it for untrusted qubes until `4.3.21` is installed. In that issue a qube covers the `[qube-name]` text and three sides of the colored frame of its window. It was shown live with the 4.3.20 binary in Traces [42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and [43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt). `4.3.20` doesn't fix it. `4.3.21`, the update for [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt), does. On 18 December 2026 it was still only in the testing repositories.

No advisory in this repository is an official Qubes Security Bulletin.

| At a glance | Details |
|---|---|
| Affected | `qubes-gui-daemon` older than 4.3.20 in a default installation, where override-redirect windows are allowed. QSB-128 covers all supported releases. This repository tested `4.3.18` live and checked `4.3.19` in source. |
| Fixed by | `qubes-gui-daemon` 4.3.20, announced in QSB-128, "Colored frame bypass on certain windows", dated 5 December 2026. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11316`][issue] is closed. `4.3.20` is in the stable repositories since 16 December 2026. The bulletin credits the reporter: "The issue was reported by faycalbaklouti." |
| Rating in this repository | HIGH |

## Who is affected, and why it is in the threat model

Qubes OS relies on colored window borders, painted by dom0 or by the interface qube, so that you can always tell which qube owns a window. Normal windows get their colored border and title bar from the window manager, `xfwm4`. Popup and menu windows set `override_redirect=1` and bypass the window manager. For them `qubes-guid` itself must paint a mandatory 2-pixel colored border.

The bug breaks this trusted window decoration in a default Qubes OS 4.3.2 installation, where the settings are `override_redirect='allow'` and `override_redirect_protection=1`. That is the same class of impact as QSB-072, and it is inside the Qubes threat model.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| A popup without its colored border on the dom0 screen, with the stock `4.3.18` | Shown live on the dom0 display `:0`, with a running `fedora-44-xfce` qube. [Trace 29][trace29] counted 0 of 1264 red border pixels. |
| This repository's patch restores the border | Shown live in [Trace 29][trace29]: 1264 of 1264 red border pixels. |
| The upstream fix in `4.3.20` restores the border on a popup with a `1x1` image | Shown live with lab help: 0 of 1264 with the installed 4.3.18, 1264 of 1264 with `qubes-guid` from the signed 4.3.20 package ([Trace 43][trace43], part A, with [screenshots][shots43]). |
| The upstream fix on a popup with no image at all | Checked in `Xvfb` only, with 1264 of 1264 border pixels. Not run live. |
| A popup without its colored border that imitates a dom0 dialog and tricks a user | Not staged. |

The run in Trace 43 was lab-assisted in three ways. A test program replaced the qube's GUI agent. `qubes-guid` was started by hand. The 4.3.20 binary ran from a temporary directory, because 4.3.20 was not installed in the dom0 of the lab.

The check in Xvfb covered popups with no image and popups with a `1x1` image, with 1264/1264 border pixels in both cases. The [cross-signoff of the patch reviews](../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md) records it.

## How the bug works

`qubes-guid` paints the 2-pixel border at the end of `do_shm_update()`, the function that copies window content to the screen. Two gaps in that function let a qube avoid the border:

1. The function returns early, before it draws the border, when the attached image buffer is tiny (`1x1`).
2. It skips the border when a pixel update touches only the interior of the window.

A qube that controls its GUI agent uses both. It attaches a `1x1` image and maps the window, so the first paint returns early. It then attaches the full image and updates only the interior, so the content appears without the colored border. Last, it attaches a `1x1` image again, so that later redraws also return early.

<details>
<summary>The root cause step by step, with line numbers in xside.c</summary>

1. `mkwindow()` relies only on `do_shm_update()` to paint borders. `mkwindow()` (`xside.c:372-379`) creates every local X11 window with X11 `border_width = 0` and a solid background pixel. For `override_redirect=1` windows, `xfwm4` adds no window frame. So the `XDrawRectangle` loop at the end of `do_shm_update()` (`xside.c:2708-2712`) is the only code path that paints the mandatory 2-pixel colored Qubes border (`BORDER_WIDTH = 2`).
2. Clamping to a `1x1` SHM image triggers an early return before the border is drawn. `handle_window_dump()` (`xside.c:4108-4137`) has no `is_mapped` check. It accepts a `1x1` dump backed by 1 Xen grant page (`4096 >= 4` bytes) without generating an X11 `Expose` event. The qube then sends `MSG_MAP(override_redirect=1)`. Two calls now enter `do_shm_update()`: the pre-map `do_shm_update(0, 0, W, H)` of `handle_map()` (line `3790`, which also runs before `XMapWindow()`), and the later `Expose(0, 0, W, H)` of Xorg. Both clamp `w = min(W, 1) = 1` and `h = min(H, 1) = 1` (lines `2523-2530`). Both see `border_width > x` (`2 > 0`) and `w <= border_width - x` (`1 <= 2`). Both `return;` immediately at line `2642` without drawing any border.
3. An interior-only `MSG_SHMIMAGE` blits the full attacker content with `do_border == false`. The qube next sends `MSG_WINDOW_DUMP(W, H)`, which attaches the full image without emitting `Expose`. It follows with `MSG_SHMIMAGE(x=2, y=2, w=W-4, h=H-4)`. Because `x == 2`, `y == 2`, `right == W - 2 == right_allowed` and `bottom == H - 2 == bottom_allowed`, none of the four border-clipping branches sets `do_border = 1`. `put_shm_image()` (`xside.h:313-340`) blits the entire `(W-4)x(H-4)` attacker graphic onto the raised window. Line `2705` (`if (!do_border) return;`) exits without calling `XDrawRectangle`.
4. Future `Expose` redraws are suppressed. The qube sends `MSG_WINDOW_DUMP(1x1)` again after `MSG_SHMIMAGE`. Any later `Expose` event then also clamps to `1x1` and returns early at line `2642`. The interior pixels that were blitted before stay visible on screen.

The code locations, all under `qubes-gui-daemon/gui-daemon/`:

- `xside.c:358-379`: `mkwindow()`
- `xside.c:2489-2714`: `do_shm_update()`. The clamp is at lines `2516-2530`, the early returns at lines `2640-2674`, `if (!do_border) return;` at line `2705`, and the `XDrawRectangle` border loop at lines `2708-2712`.
- `xside.c:3135-3152`: `handle_shmimage()`
- `xside.c:3744-3803`: `handle_map()`. It calls `do_shm_update()` at line `3790`, before `XMapWindow()` at line `3794` and `XRaiseWindow()` at line `3800`.
- `xside.c:4108-4137`: `handle_window_dump()`
- `xside.h:313-340`: `put_shm_image()`

</details>

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine |
| Repositories | `latest + security-testing` |
| Package | `qubes-gui-daemon-4.3.18-1.fc41.x86_64` |
| Same code | The affected functions are byte-identical in `v4.3.19` (`629410a`) and in upstream `origin/main` (`9d1dc9648e7f`) before 5 December 2026. |

### The live test

[Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt) confirms the bug end to end on the X11 display `:0` of a live dom0. The running `qubes-guid` was driven by a `fedora-44-xfce` qube. The popup was an `override_redirect` window of `200x120` pixels. The qube attached a `1x1` shared-memory image before the map and then sent an interior update. The stock `qubes-guid-4.3.18-1.fc41` painted `0 / 1264 (0.0%)` red border pixels. With the fix from this repository, which changes only `xside.c`, it painted `1264 / 1264 (100.0%)`.

### The mock harness

[The mock harness](../../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c) reproduces the exact logic of `do_shm_update()` for clamping, early return and border drawing. It runs against a real X11 server under `xvfb-run`. Its test window is a popup of `200x120` pixels, whose 2-pixel perimeter has 1264 pixels. The harness does four things:

1. It attaches a `1x1` shared-memory image (`image_width=1, image_height=1`).
2. It maps the window. This is the pre-map update of `handle_map` plus the X11 `Expose(0, 0, 200, 120)`.
3. It attaches a full `200x120` shared-memory image and sends an interior-only update, `(x=2, y=2, w=196, h=116)`.
4. It reads back all 1264 perimeter pixels with `XGetImage()` and counts how many have the red border color of the mock. That color is `0xff0000UL`. The stock Qubes `red` label uses `0xcc0000`.

To run it:

```bash
clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c \
  -lX11 -o /tmp/test_border
xvfb-run -a -s "-screen 0 1920x1080x24" /tmp/test_border
rm -f /tmp/test_border
```

Its output, from [`16-gui-daemon-override-redirect-border-bypass-and-invariants.txt`](../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) and [`verification.log`](../../patches/third-pass/verification.log):

```text
=== 1. H03-01: override_redirect 2px colored border bypass (Xvfb + ASan/UBSan) ===
[PRE-FIX ] red_border_pixels = 0 / 1264
[POST-FIX] red_border_pixels = 1264 / 1264
```

The harness is a standalone C mock that toggles an internal `fixed` boolean. It has the same logic as the daemon, and the source of the daemon was compared with the `qubes-gui-daemon-4.3.18` of the live dom0. The proof with the compiled `qubes-guid` binary is the live test above.

## The fix

### The fix in Qubes OS

On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fix for this bug and released it:

| Step | Commit |
|---|---|
| Merged into `main` as `Merge branch 'border-bypass'` | `4d8c2519ec` |
| Released on `release4.3` as `v4.3.20` | `0542143e1b` |
| The commits of the fix | `051f39e` ("xside: do not skip drawing border if window image is small"), `9a6c804`, `fba5824` |

### The patch in this repository

The patch is available for `main` and `release4.3`:

- [`11316-qubes-gui-daemon-override-redirect-border-main.patch`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-main.patch)
- [`11316-qubes-gui-daemon-override-redirect-border-r43.patch`](../../patches/verified/userspace-c/11316-qubes-gui-daemon-override-redirect-border-r43.patch)

It is for source trees up to and including `v4.3.18`. It does not apply to upstream `4d8c2519ec` or `v4.3.20`, which carry the upstream fix. The [userspace-c README](../../patches/verified/userspace-c/README.md) explains this. The patch changes `gui-daemon/xside.c` in three ways:

- It initializes `bool do_border = border_width > 0;` in `do_shm_update()`.
- It replaces the five early `return;` statements, at `lines 2642, 2651, 2658, 2667, 2674`. They now set `w = 0` or `h = 0` instead. Only the block that blits the SHM or tray image is gated on `if (w > 0 && h > 0)`. So the `XDrawRectangle` loop that draws the border always runs when `border_width > 0`.
- `handle_map()` now makes its first `do_shm_update()` call for a popup after the window is mapped. Before, the call came ahead of `XMapWindow()`.

| Check of the patch | Result |
|---|---|
| Build | Built into `qubes-guid` on FC41 and FC44 with `-Wall -Wextra -Werror`. It covers the `screen_window` edge case. |
| Harness | `Xvfb` with ASan ([build and test log][buildlog]). |
| Live test | `0 / 1264` to `1264 / 1264` red border pixels on dom0 `:0` ([Trace 29][trace29]). |

The patch was split out of a historical patch that bundled four fixes, [`02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`](../../patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch). That bundle applies to `main` at `9d1dc9648e7f` only. Its hunk for `mic.py` fails on the tags v4.3.18 and v4.3.19. It also leaves an early return for `g->screen_window` at `xside.c:2539-2543`.

The same historical patch fixed three sibling findings in `qubes-gui-daemon` that are not bulletin candidates. They are documented in [`23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md`](../02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md).

## How the override-redirect setting reaches the daemon

`qvm-start-daemon` turns the feature value into a configuration line for `qubes-guid`. The line is `override_redirect = "disabled";`. It writes that line to `/var/run/qubes/guid-conf.<xid>` and passes the file with `-C`. Qubes OS 4.3 no longer reads `/etc/qubes/guid.conf` directly.

## Code execution: what was checked

The analysis found no way to corrupt memory or control the instruction pointer through these bugs in the GUI daemon and the window managers. They affect window borders or clipboard state, or they cause a clean `exit(1)`. The analysis classifies them as Class A1: control of the instruction pointer is absent by structure, before and after the fix (`PC_CONTROLLED = 0`).

<details>
<summary>What the analysis checked</summary>

The signed Fedora 41 binary of `qubes-guid` `4.3.20-1.fc41` was inspected with `readelf` and `elf_cfg_check.py`. [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) (`M3`, `M7`) and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) (`M2`) add checks of unusual mechanisms. Together they confirm:

- PIE, Full RELRO (`BIND_NOW`), NX and Intel CET (`IBT, SHSTK`)
- `0` untrusted format strings
- `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`

`update_work_area` exits or uses `goto` before it indexes `scratch[0..3]` when `_NET_WORKAREA` is short.

`42/42` Python helper files of the GUI pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs, `canary_hits = 0` and `PC_CONTROLLED = 0`. The runs use GCC and Clang, before the fix and after it (`-DFIX_APPLIED`).

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live test | [Trace 29][trace29] |
| Live re-check of the upstream fix | [Trace 43][trace43] |
| Mock harness run | [Trace 16][trace16] ([`.cast`][cast16]) |
| Reproducer | [source file][repro] |
| First report of the finding | [hunt result][hunt] |
| Verifier from the opposite model family | [verdict][verdict]: `CONFIRMED_QSB`, `HIGH` |
| Ledger | [third-pass ledger][ledger] |

[issue]: https://github.com/QubesOS/qubes-issues/issues/11316
[trace29]: ../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt
[trace43]: ../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt
[shots43]: ../../traces/43-shots/
[buildlog]: ../../verification/verified-patches/userspace-c/11316-gui-daemon-border-build-and-test.log
[trace16]: ../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.txt
[cast16]: ../../traces/16-gui-daemon-override-redirect-border-bypass-and-invariants.cast
[repro]: ../../reproducers/H03-01-to-04-gui-daemon-invariants/test_border_invariant.c
[hunt]: ../../verification/adversarial-review/third-pass/h03-gui-daemon-result.json
[verdict]: ../../verification/adversarial-review/third-pass/v03-gui-daemon-verdict.json
[ledger]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
