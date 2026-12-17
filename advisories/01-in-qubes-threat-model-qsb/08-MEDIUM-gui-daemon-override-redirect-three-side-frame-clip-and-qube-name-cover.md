# A compromised qube can hide the name in its window's title bar and three sides of the window's coloured frame (default Xfce, `qubes-gui-daemon` 4.3.18 and 4.3.20)

> **Upstream (checked 17 December 2026):** [`#11351`](https://github.com/QubesOS/qubes-issues/issues/11351) (closed); [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt) (the fix of [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193) in `qubes-gui-daemon` 4.3.21, in the R4.3 testing repositories and not yet in stable, [updates-status#7116](https://github.com/QubesOS/updates-status/issues/7116)).

**What breaks, in one sentence:** A compromised qube can make one of its own windows cover the `[qube-name]` text of its title bar and the coloured frame on its left, right and bottom sides; only a thin band in the qube's colour stays visible at the top of the window.

**Why a Qubes user should care:** the coloured frame and the `[qube-name]` text in the title bar are how dom0 tells you which qube a window belongs to. In the screenshots of this test the title bar is the only place on screen where the qube's name is shown (the panel button shows the window's own title without the `[qube-name]` prefix), and with this bug a compromised qube can cover it on one of its own windows, together with three of the four sides of the coloured frame.

**This is not an official Qubes Security Bulletin.** It meets this repository's bar for folder `01` (a live before/after trace on Qubes OS 4.3.2 and a placement review by two models); only the Qubes Security Team can issue a bulletin.

**Corrected 12 Dec (priority):** the Qubes maintainers labelled [`#11351`](https://github.com/QubesOS/qubes-issues/issues/11351) `P: major` on 9 December, so the upstream issue and PR titles end in `[sec:high]`, the tag that matches that label. MEDIUM in this file is our own severity rating against earlier GUI bulletins (QSB-073, QSB-072, QSB-128), not the upstream priority. The test was lab-assisted, as described below.

| | |
|---|---|
| **Classification** | Inside the Qubes GUI threat model. Same kind of effect as QSB-073 ("hiding some sides is possible", on XFCE); less than QSB-072 and QSB-128, where a window had no coloured frame at all. MEDIUM. The Qubes Security Team issued [QSB-132](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-132-2026.txt) for this issue on 17 December 2026. |
| **Reviews** | Placement reviewed by `claude-fable-5-2` (promote, MEDIUM) and by `gemini-4-carbon` (promote, MEDIUM). Both reviews worked independently on the recording, the 20 screenshots and the binaries of Trace 42 on 8 December 2026 ([Fable review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-01-trace-42-placement-review.md), [Gemini review](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p4-01-trace-42-placement-review.md)). The code of the fix was reviewed earlier by `claude-fable-5-2` (round 2: code PASS) and `gemini-4-carbon` (cross-signoff Round 4: `6/6` PASS), both lab-assisted ([P4 review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p4-gui-x11-review.md), [cross-signoff](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md)). Internal tracking ID: `P4-01`. |
| **Who can trigger it** | A compromised qube with a GUI. Root inside the qube is enough: it can replace its own GUI agent and send a short series of ordinary GUI-protocol messages (minimize a window, hide it, show it, hide it, show it again as a popup, then ask for a size larger than the window's frame). No user action is needed. A qube is protected only if its `gui-override-redirect` feature is `disabled`; by default it is allowed. |
| **How it was proven** | Live, lab-assisted, on the lab's Qubes OS 4.3.2 dom0 display `:0`: [Trace 42 `.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) / [`.cast`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast) and [20 screenshots with `SHA256SUMS.txt`](../../traces/42-shots/). 5 of 5 faulty on each stock build, 0 of 5 with the fix on both versions and with the workaround on 4.3.18. Test programs: [`reproducers/trace42-gui-p401/`](../../reproducers/trace42-gui-p401/README.md). Details below. |
| **Upstream tracking & fix** | Filed as [`QubesOS/qubes-issues#11351`](https://github.com/QubesOS/qubes-issues/issues/11351) with single-concern PGP-signed PR [`QubesOS/qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193); full 2-commit series in [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/README.md). Live before/after in Trace 42 (lab-assisted) on 4.3.18 and 4.3.20 builds; code review by two models. marmarek merged the PR on 17 December 2026, and `qubes-gui-daemon` 4.3.21 with the fix is in the R4.3 testing repositories, not yet in stable. |
| **Workaround** | `qvm-features <qube> gui-override-redirect disabled` in dom0; it applies from the next start of the qube's GUI daemon, for example after a restart of the qube ([WORKAROUNDS.md §18.2](../WORKAROUNDS.md#182-a-qube-hiding-its-name-and-three-sides-of-its-window-frame-p4-01)). Tested live with the installed 4.3.18 ([Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5) and with the `qubes-guid` from the signed 4.3.20 package ([Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B), each time with `qvm-start-daemon` on the running qube: 0 of 5 faulty in each. **Verified live across a full `qvm-shutdown --wait && qvm-start` qube restart, with the global `dom0` `gui-default-override-redirect` feature, and with `#193` on installed `4.3.20-1.fc41` started normally via `qvm-start-daemon` in [Trace 52](../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt) (`5/5` faulty -> `0/5` faulty).** |

## How it was proven

Live on the lab's Qubes OS 4.3.2 dom0, display `:0`, default Xfce with its 31-pixel top panel (Trace 42, 8 December 2026). The test was lab-assisted: inside the test qube the real GUI agent was stopped and a small test program sent the GUI messages in its place, and in dom0 the test started `qubes-guid` for that qube by hand.

With the stock `qubes-guid` from the official `qubes-gui-daemon-4.3.18-1.fc41` package (installed) and with the `qubes-guid` binary taken from the official signed `qubes-gui-daemon-4.3.20-1.fc41` package (run from a temporary directory; the package itself was not installed), the window ended in the faulty state in 5 of 5 trials each.

In that state, counted on screenshots of the screen: the title text was completely covered (17 of the 24 title-bar rows, 70.8% of the title bar); the 2-pixel border that `qubes-guid` draws was complete on the top side (816 of 816 pixels) and missing on the other three (bottom 0 of 816, left 4 of 642, right 4 of 642); and the window manager's own coloured frame on the left, right and bottom was completely covered by pixels the qube controls.

What stayed visible in the qube's colour: the upper 7 rows of the title bar, without any text, and directly below them the top strip of the border — together a band 9 pixels high across the full width of the window. The window's button in the panel also kept the qube's coloured icon.

With the same two versions plus our patch, and with the workaround on stock 4.3.18, the window was an ordinary framed window with its full title bar in 5 of 5 trials each (0 of 5 faulty). [Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B, repeated the workaround with the signed 4.3.20 binary: 5 of 5 faulty without the setting, 0 of 5 with it.

**How the test was set up, in more detail.**

- **Test qube:** `t42-gui-vm`, an AppVM on `fedora-44-xfce`, label red, no network, `qubes-gui-agent-4.3.21-1.fc44`. Inside it, root stopped `qubes-gui-agent` and ran [`t42_guest_icccm`](../../reproducers/trace42-gui-p401/t42_guest_icccm.c), a small C program that speaks the real Qubes GUI protocol over the real Xen vchan and shares real grant pages. It paints its window plain green (`0x00ff00`) so that every pixel the qube controls can be counted.
- **dom0 side:** in runs 1 to 4 the test ([`t42_dom0_measure.py`](../../reproducers/trace42-gui-p401/t42_dom0_measure.py), driven by [`run_trace_42.sh`](../../reproducers/trace42-gui-p401/run_trace_42.sh)) killed the qube's running `qubes-guid` and started the binary under test by hand, as the user `user`, with the qube's label colour (`0xcc0000`) and the qube's normal generated configuration file. In run 5, `qvm-start-daemon` started the stock `qubes-guid` itself. A compromised qube does not need the dom0 part: on a real system the stock `qubes-guid` is already running. But that is how the test ran, so it is lab-assisted, not an attack shown end to end.
- **Which binary really ran:** in every run the trace prints the process ID, `/proc/<pid>/exe` and the SHA-256 of the `qubes-guid` that was serving the test qube (the `active_guid_pid` lines below). The two stock hashes match the official signed packages: `9eb7fd93…ce60e` (`qubes-gui-daemon-4.3.18-1.fc41`) and `dbc92861…2d04` (`qubes-gui-daemon-4.3.20-1.fc41`), checked independently by the `claude-fable-5-2` review against the RPMs downloaded from `yum.qubes-os.org` (signatures good with the Qubes OS Release 4.3 Signing Key).
- **The sequence the test qube sent, per trial:** show a normal 400x300 window; minimize it; hide it; then, in one write, "show", "hide", "show as popup"; then ask for the window at position (0,0) with size 400x300 (state B, trial 0 only), 600x450 (state C, all 5 trials) and fullscreen (state D, trial 0 only).
- **What was measured:** the X window state (`framed`, `ovr` = override-redirect, `wm_state`), and on a screenshot of `:0` the red `0xcc0000` border pixels on each side of the qube's window and how much of the window manager's 24-pixel title bar the qube's pixels and border cover. "Faulty" (`BAD(framed+ovr+mapped)`) means an override-redirect window that is mapped *inside* a window-manager frame.

## What you see on screen

The screenshots below are from trial 0 of each run (1280x800, the whole `:0` screen). All 20 are published with their hashes in [`traces/42-shots/`](../../traces/42-shots/) (`sha256sum -c SHA256SUMS.txt`).

**Stock 4.3.18, normal window** (red Xfwm4 frame, title bar with `[t42-gui-vm] t42-run1-stock-v4318-0`):

![Stock 4.3.18, normal window](../../traces/42-shots/run1-stock-v4318-t0-0-normal.png)

**Stock 4.3.18, state C (600x450 requested):** the title text is gone, the green qube pixels reach the outer edge of the frame on the left, right and bottom, and only a thin red band remains at the top:

![Stock 4.3.18, state C](../../traces/42-shots/run1-stock-v4318-t0-C-600x450.png)

**Patched 4.3.18, state C:** an ordinary framed window with its full title bar:

![Patched 4.3.18, state C](../../traces/42-shots/run2-post-v4318-t0-C-600x450.png)

| Run | Normal | B (400x300) | C (600x450) | D (fullscreen) |
|---|---|---|---|---|
| 1 — stock 4.3.18 (installed) | [normal](../../traces/42-shots/run1-stock-v4318-t0-0-normal.png) | [B](../../traces/42-shots/run1-stock-v4318-t0-B-400x300.png) | [C](../../traces/42-shots/run1-stock-v4318-t0-C-600x450.png) | [D](../../traces/42-shots/run1-stock-v4318-t0-D-fullscreen.png) |
| 2 — 4.3.18 + fix | [normal](../../traces/42-shots/run2-post-v4318-t0-0-normal.png) | [B](../../traces/42-shots/run2-post-v4318-t0-B-400x300.png) | [C](../../traces/42-shots/run2-post-v4318-t0-C-600x450.png) | [D](../../traces/42-shots/run2-post-v4318-t0-D-fullscreen.png) |
| 3 — stock 4.3.20 (signed binary) | [normal](../../traces/42-shots/run3-stock-v4320-t0-0-normal.png) | [B](../../traces/42-shots/run3-stock-v4320-t0-B-400x300.png) | [C](../../traces/42-shots/run3-stock-v4320-t0-C-600x450.png) | [D](../../traces/42-shots/run3-stock-v4320-t0-D-fullscreen.png) |
| 4 — 4.3.20 + fix | [normal](../../traces/42-shots/run4-post-v4320-t0-0-normal.png) | [B](../../traces/42-shots/run4-post-v4320-t0-B-400x300.png) | [C](../../traces/42-shots/run4-post-v4320-t0-C-600x450.png) | [D](../../traces/42-shots/run4-post-v4320-t0-D-fullscreen.png) |
| 5 — stock 4.3.18 + workaround | [normal](../../traces/42-shots/run5-workaround-qvm-features-t0-0-normal.png) | [B](../../traces/42-shots/run5-workaround-qvm-features-t0-B-400x300.png) | [C](../../traces/42-shots/run5-workaround-qvm-features-t0-C-600x450.png) | [D](../../traces/42-shots/run5-workaround-qvm-features-t0-D-fullscreen.png) |

**Pixel counts in state C, stock 4.3.18 and stock 4.3.20** (the window frame is the rectangle 408x328 at +436+251; both stock runs gave identical counts; recounted by the `claude-fable-5-2` review with its own scripts and by the `gemini-4-carbon` review):

| Part of the dom0-drawn decoration | Normal window | State C |
|---|---|---|
| `[qube-name]` title text (rows 7 to 18 of the title bar) | visible | **0 glyph pixels left** |
| Title bar rows 0 to 6 (2,856 pixels, red, no text in them) | visible | still visible, unchanged (2,856 of 2,856) |
| Title bar rows 7 to 23 (6,936 pixels) | red, with the text and the window buttons | 816 pixels of the `qubes-guid` border, then 6,120 qube pixels |
| Window manager's left frame strip (4 pixels wide, 1,200 pixels) | red | **1,200 of 1,200 are qube pixels** |
| Window manager's right frame strip (1,200 pixels) | red | **1,200 of 1,200 are qube pixels** |
| Window manager's bottom frame strip (1,632 pixels) | red | **1,632 of 1,632 are qube pixels** |
| `qubes-guid`'s 2-pixel border | (drawn outside this window by the window manager's frame instead) | top 816/816; **bottom 0/816, left 4/642, right 4/642** (the 4 pixels on the left and right are the ends of the top strip) |

**What else still points to the qube in the same screenshots:** the window's button in the Xfce panel keeps the qube's red icon and the window's own title (the panel never shows the `[qube-name]` prefix, with or without this bug). The window stays inside the work area, does not cover the panel, and X still reports it as a managed window (`wm_state=1`).

**State B (400x300, the window not larger than its frame):** the title text is gone here too (68.8% of the title bar covered), but only the left side is lost: `qubes-guid`'s border is complete on the top, bottom and right (792/792, 792/792, 600/600) and cut off on the left (8/600), and the window manager's right and bottom frame strips stay visible. So 400x300 loses only the left border and the `[qube-name]` text; the loss of three sides needs a request for a size larger than the frame (state C).

**State D (fullscreen):** X reports the faulty state here too, but nothing is hidden: the full title bar with its text and all four border sides are on screen. State D shows no loss of any decoration and is not counted as impact here.

**Patched runs and the workaround:** in all nine screenshots of runs 2, 4 and 5 after the sequence (states B, C and D) the window is an ordinary framed window with its full title bar and `[t42-gui-vm]` text. In states B and C the frame sits at x = −4, so its left 4-pixel strip is just off the left edge of the screen; that is ordinary behaviour of a managed window placed at the screen edge, not a leftover of the bug.

**Unrelated detail in seven screenshots:** all four screenshots of run 2 (including the patched state-C picture shown above) and the normal, B and C screenshots of run 3 also show dom0 notifications from other lab work in the top-right corner (`Qube Status: pb-platform-2 …`). In six of them the notifications do not touch the test window. In `run2-post-v4318-t0-D-fullscreen.png` they lie on top of the fullscreen window: on its client area and on the lower 8 rows of the right part of its title bar (x 942–1263, y 47–276). They are drawn by dom0, not by the qube, and no number in this advisory depends on them: that trace line reports 0 qube pixels and 0 border pixels in the title bar, the same as run 4, whose screenshots show no notification.

## How it happens, in plain English

1. The qube minimizes one of its windows. The window manager (Xfwm4) keeps the window inside its frame, iconified.
2. The qube then hides the window. Stock `qubes-guid` only unmaps it and does not withdraw it from the window manager, so the window stays inside the frame (`STILL_IN_WM_FRAME` in the trace).
3. The qube sends "show", "hide", "show as popup" in quick succession. `qubes-guid` turns on popup mode (override-redirect) while the window manager is mapping the frame again. The result is a popup-mode window *inside* a window-manager frame (`BAD(framed+ovr+mapped)`).
4. The qube asks for its window at (0,0). Because the window is in popup mode, `qubes-guid` moves it itself and the window manager is not asked. The position is computed for the whole screen but applied inside the frame: `force_on_screen()` moves (0,0) below the 31-pixel panel to (0, 31), and `moveresize_vm_window()` then subtracts the frame's left edge (4) and title-bar height (24), which gives (−4, +7) inside the frame. So the window starts 7 rows below the top of the title bar, on top of it.
5. If the requested size is larger than the frame (state C), the window covers the frame's own coloured strips on the left, right and bottom and is cut off only at the frame's outer edge. `qubes-guid`'s 2-pixel border is still drawn into the window, but on those three sides it lies outside the frame and is not on screen.

Steps 4 and 5 are a reading of the source (both functions are the same in `v4.3.18` and `v4.3.20`); the screenshots are the evidence.

## Verbatim console excerpts (Trace 42)

From [`42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) (the full file has all 5 trials of every run). Below are selected lines — the setup lines, trial 0 of each run and each run's summary line — copied unchanged.

**Header: versions in dom0 and the binaries used**

```text
=== Trace 42: Live Qubes OS 4.3.2 dom0 :0 stock qubes-guid ICCCM border clipping & title-bar coverage (P4-01) pre-fix vs post-fix & qvm-features workaround ===
Date: 2026-12-08T02:24:00Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
qubes-gui-daemon-4.3.18-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xfwm4-4.18.0-4.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN (0 modified files)
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
770320dee8293dc633e4f0e04b0fb5959fb43aa86ea733f9fb4f1285b940dd62  /var/tmp/t42/qubes-guid.plain-v4318-post-p4
dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04  /var/tmp/t42/qubes-guid.rpm-v4320
ed5197145fdb14cd8a64afd6f50d0b02e43e2f5e9f97c4b5f0dd84b43b4e53b0  /var/tmp/t42/qubes-guid.plain-v4320-post-p4
83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392  /var/tmp/t42/t42_guest_icccm
ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  /var/tmp/t42/t42_dom0_measure.py
```

**Run 1 — stock `qubes-guid` 4.3.18 (`run1-stock-v4318`): faulty in 5 of 5**

```text
=== [2. PRE-FIX Run 1: Stock installed /usr/bin/qubes-guid (qubes-gui-daemon-4.3.18-1.fc41, current)] ===
[run1-stock-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/usr/bin/qubes-guid domid=255
[run1-stock-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2552742 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run1-stock-v4318] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

**Run 2 — 4.3.18 + fix (`run2-post-v4318`): faulty in 0 of 5; the minimized window is withdrawn properly**

```text
=== [3. POST-FIX Run 2: Patched qubes-guid.plain-v4318-post-p4 (v4.3.18 + revised P4)] ===
[run2-post-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 domid=255
[run2-post-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2553259 exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 sha256=770320dee8293dc6
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run2-post-v4318] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4(770320dee8293dc6)
```

**Run 3 — stock `qubes-guid` 4.3.20 from the signed package (`run3-stock-v4320`): faulty in 5 of 5**

```text
=== [4. PRE-FIX Run 3: Official signed qubes-gui-daemon-4.3.20-1.fc41 RPM binary (current-testing / security-testing)] ===
[run3-stock-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.rpm-v4320 domid=255
[run3-stock-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554185 exe=/var/tmp/t42/qubes-guid.rpm-v4320 sha256=dbc928611de9af1a
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run3-stock-v4320] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/var/tmp/t42/qubes-guid.rpm-v4320(dbc928611de9af1a)
```

**Run 4 — 4.3.20 + fix (`run4-post-v4320`): faulty in 0 of 5**

```text
=== [5. POST-FIX Run 4: Patched qubes-guid.plain-v4320-post-p4 (v4.3.20 + revised P4)] ===
[run4-post-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 domid=255
[run4-post-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554609 exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 sha256=ed5197145fdb14cd
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(44/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run4-post-v4320] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4(ed5197145fdb14cd)
```

**Run 5 — stock 4.3.18 with the workaround, started by `qvm-start-daemon` (`run5-workaround-qvm-features`): faulty in 0 of 5**

```text
=== [6. WORKAROUND Run 5: Live qvm-features gui-override-redirect=disabled via /usr/bin/qvm-start-daemon & stock /usr/bin/qubes-guid] ===
qvm-features t42-gui-vm gui-override-redirect => disabled
[run5-workaround-qvm-features] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=QVM_START_DAEMON domid=255
t42-gui-vm: Starting GUI
t42-gui-vm: AUDIO process exists. Skipping.
t42-gui-vm: Sending monitor layout
t42-gui-vm: Failed to send monitor layout: b''
[run5-workaround-qvm-features] qvm-start-daemon wrote /var/run/qubes/guid-conf.255:
# Auto-generated file, do not edit!

global: {
  override_redirect = "disabled";
}
[run5-workaround-qvm-features] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2555071 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(50/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
[run5-workaround-qvm-features] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

**End of the trace: the stock package was left unchanged**

```text
POST_TEST_RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
TRACE_42_COMPLETE
```

How to read a line: `framed(frame=… client@frame+X+Y)` is the frame and where the qube's window sits inside it; `ovr=1` means popup mode; `border_0xcc0000(…)` counts the red border pixels on each side of the visible part of the qube's window; `wm_title_band(…)` counts how much of the 24-pixel title bar is covered (`upper_frame_rows_uncovered=7` = the 7 upper rows that stay visible). For a normal window the border count is 0 by design: its red frame is drawn by the window manager outside the counted rectangle. `xfwm4_title_dominant_rgb` is the most common colour in a small box in the middle of the title bar; it is `0x000000` in runs 4 and 5 only because their longer window titles put more black text pixels into that box.

## What was not shown

Not shown: a window with no qube colour at all; a window that looks like it belongs to another qube or to dom0; a fake frame drawn by the qube (the test painted plain green); covering the panel; a user actually being misled; any desktop other than Xfce with a top panel; any other screen size, theme or label colour. The Xvfb results for a desktop without a top panel are lab-only and are not part of this claim.

Also not shown: an attack from an ordinary program running behind the stock `qubes-gui-agent` (the test replaced the agent, which needs root in the qube); upstream `main` (the 4.4 line); `qubes-gui-daemon` versions other than 4.3.18 and 4.3.20.

## Version and freshness

The 4.3.20 package contains the fix for QSB-128. That fix does not close this issue: the 4.3.20 binary still gave 5 of 5. The lab dom0 itself had 4.3.18 installed and was not updated to `security-testing` for this test.

The 4.3.20 binary was copied out of the official signed RPM and run from `/var/tmp/t42`; the package was not installed, so whether the rest of the lab dom0 was at the newest `current` + `security-testing` level was not checked for this trace. Other versions in the trace header: `xen-hypervisor-4.19.6-6.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `qubes-core-dom0-4.3.53-1.fc41`. `rpm -V qubes-gui-daemon` was clean before and after the test. Upstream, checked at about 03:05 UTC on 8 December 2026: `release4.3` is `0542143e1b` (tag `v4.3.20`), with no newer 4.3 tag.

## Comparison with official Qubes bulletins

| Bulletin | What a malicious qube could do there | Compared with this issue |
|---|---|---|
| [QSB-072](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-072-2021.txt) (2021) | Show a window without the coloured frame, and cover panels | More than this issue: here a band in the qube's colour stays at the top |
| [QSB-073](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-073-2021.txt) (2021) | Move its coloured frame partly off-screen: "hiding some sides is possible", on XFCE | The same kind of effect: here three sides and the name are hidden, on XFCE |
| [QSB-104](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-104-2024.txt) (2024, second bug) | Wrong colour of its icon in the Xfce taskbar only | Less than this issue |
| [QSB-105](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-105-2024.txt) (2024) | Windows of a compromised HVM stubdomain without title prefix and frame colour, on a desktop that is not installed by default | A larger loss on the affected window, but much harder to reach (a second vulnerability and a non-default desktop) |
| [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt) (5 December 2026, fixed in `qubes-gui-daemon` 4.3.20; credits `faycalbaklouti`) | "show a window with no normal decorations and with a white border instead of a frame in its own color" | More than this issue. It is a different bug: `qubes-gui-daemon` 4.3.20 fixes QSB-128 but not this issue (run 3: 5 of 5 on 4.3.20) |

Only the Qubes Security Team decides whether this issue gets a bulletin; the table only shows that bulletins have been issued for partial loss of the enforced decoration on the default desktop.

## Am I affected? (dom0, read-only)

```bash
rpm -q qubes-gui-daemon
# 4.3.18 and 4.3.20 were both affected in Trace 42; no released version has a fix (checked 8 December 2026).

qvm-features dom0 gui-default-override-redirect || echo 'global default: not set (popups allowed)'
for vm in $(qvm-ls --raw-list | grep -vx dom0); do
  printf '%s: %s\n' "$vm" "$(qvm-features "$vm" gui-override-redirect 2>/dev/null || echo 'not set (follows the global default)')"
done
```

A qube is exposed unless its own line says `disabled`, or its line says "not set" and the global default printed first is `disabled`. Live evidence covers the default Xfce desktop with its top panel only.

## Immediate workaround (dom0)

`qvm-features <qube> gui-override-redirect disabled`. It applies from the next start of that qube's GUI daemon. Tested live twice, each time by running `qvm-start-daemon <qube>` on the running qube: with the installed 4.3.18 ([Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), run 5) and with the `qubes-guid` from the signed 4.3.20 package ([Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B). Result: 0 of 5 faulty each time; with the same 4.3.20 binary and no setting, 5 of 5 faulty. A restart of the qube was not tested. The setting makes that qube's menus and tooltips ordinary windows.

How it works: `qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<xid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<xid>`. It does not put the setting on the command line. Starting `qubes-guid` by hand with the long option `--override-redirect=disabled` had the same effect ([Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), run B3: 0 of 5); there is no short option.

Both tests were lab-assisted. In Trace 42 the monitor-layout call hung because the qube's GUI agent had been stopped for the test; it was killed by hand after 651 seconds, and the recording shows the pause. In Trace 43 the qube's monitor-layout service was replaced by a stub, so the call returned at once; the 4.3.20 binary was run from a temporary directory and `qvm-start-daemon` was pointed at it.

```bash
# Per qube (tested live with qvm-start-daemon: Trace 42 run 5 on 4.3.18, Trace 43 part B on the 4.3.20 binary):
qvm-features <qube> gui-override-redirect disabled
qvm-shutdown --wait <qube> && qvm-start <qube>      # makes the new setting take effect (a full restart was not tested)

# For every qube that has no setting of its own (read from qvm-start-daemon's source,
# qubesadmin/tools/qvm_start_daemon.py: a qube without "gui-override-redirect" uses
# "gui-default-override-redirect" of its GUI qube, which is dom0 by default; not tested live):
qvm-features dom0 gui-default-override-redirect disabled
# then restart the qubes it should cover
```

Cost: in a qube with this setting, menus, tooltips and other popups become normal framed windows. The workaround does not change the first step of the sequence (a minimized window is still not withdrawn properly when the qube hides it: `STILL_IN_WM_FRAME` in run 5, as on stock); it stops the popup step, so the faulty state is not reached.

## Verify after the workaround (dom0)

```bash
qvm-features <qube> gui-override-redirect          # expected: disabled
# after the qube was restarted, the running GUI daemon must have been started with the setting:
grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)"
# expected: override_redirect = "disabled";
```

The second check is what Trace 42 shows for run 5 (`qvm-start-daemon wrote /var/run/qubes/guid-conf.255: … override_redirect = "disabled";`) and what Trace 43 shows for run B2 (`/var/run/qubes/guid-conf.18`). There is no safe end-user test of the bug itself: it needs a qube whose GUI agent was replaced.

## The fix

Commit 1/2 of the P4 series in [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/README.md) (commit 2/2 fixes the unrelated dom0-only `_NET_WORKAREA` exit described in [Advisory 47](../02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md)). In plain English:

- When a qube hides a minimized window, `qubes-guid` now withdraws it properly from the window manager (ICCCM §4.1.4), so both agree that the window is no longer managed.
- `qubes-guid` never switches a window to popup mode while a request to the window manager to show it may still be pending or while the window sits in a window-manager frame (it remembers the request by its X request number and asks the X server for the window's parent before granting popup mode).
- If a popup window is ever put into a frame, it unmaps it, clears popup mode and maps it again.

Tier of the evidence: live before/after in Trace 42 (lab-assisted) on 4.3.18 and 4.3.20 builds; code review by two models. Run 4 used the published file [`qubes-gui-daemon-p4-r43-upstream.patch`](../../patches/verified/post-saturation/p4-gui-x11/qubes-gui-daemon-p4-r43-upstream.patch) on `v4.3.20` (`0542143e1b`; binary `ed519714…53b0`). Run 2 used the same two commits on plain `v4.3.18` (`1fec627cf1`; binary `770320de…dd62`); that file has the same `+`/`-` lines as the published files and is not published here (SHA-256 `91287c0c2034052425630252be25a8fbbdb33ef2c44fa39852199739154e40cb`). Both are lab builds made the same way as the Fedora 41 package (upstream `-Wall -Wextra -Werror`, 0 warnings), not official binaries. The other published files of the folder (the `-main`, `-r43`, `-main-upstream` and `-v4320-stack` variants) carry the same `+`/`-` lines and were tested in the lab only. A fix needs a rebuilt `qubes-gui-daemon`; the workaround does not.

Do **not** use the first P4 patch of the lane (`qubes-gui-daemon-p4-{main,r43}.patch` in the lane's own directory, not published here; the files of the same name in the published `p4-gui-x11/` folder are the later, reviewed fix): it was withdrawn because it made a simpler sequence reproduce in the lab.

## Limits of the evidence

1. **Lab-assisted, on both sides** (see "How the test was set up"). The qube-side part needs only root in the qube, which a compromised qube has; the dom0-side part (starting `qubes-guid` by hand in runs 1 to 4) is test plumbing.
2. **The lab dom0 was not on the newest `security-testing` packages:** 4.3.18 was installed; the 4.3.20 binary was run from `/var/tmp/t42`.
3. **Screenshots exist for trial 0 of each run only.** Trials 1 to 4 are text lines with the same numbers, produced by the same counting code that both reviews checked against the trial-0 screenshots. The 5 of 5 count is taken from state C; states B and D were measured in trial 0 only.
4. **One screen size, one window size per state, one theme, one label colour** (1280x800; 400x300 and 600x450; default theme; red). No other panel layout was tested live.
5. **Nothing was tested with a person.** The trace measures pixels and X window state.
6. **What stays visible:** a 9-pixel band in the qube's colour across the top of the window (7 upper rows of the title bar plus the 2-pixel top border) and the qube's coloured icon on the panel button. That is why this is MEDIUM and not HIGH.
7. **Run 5 (workaround) needed help:** `qvm-start-daemon` started the stock `qubes-guid` (PID 2555071) and then waited on `qrexec-client … qubes.SetMonitorLayout` (PID 2555076), which could not finish because the qube's real GUI agent had been stopped for the test. After the transport gave up (600 s), the operator paused the recorder, killed only PID 2555076 and resumed; `qvm-start-daemon` printed `Failed to send monitor layout: b''` and went on. The `.cast` shows the 651.5-second gap in one continuous recording. The measured process was PID 2555071, `/usr/bin/qubes-guid`, hash `9eb7fd93…`, with `override_redirect = "disabled";`. Run 5 used 4.3.18 only; [Trace 43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), part B, repeated it with the 4.3.20 binary, with the monitor-layout service of the qube replaced by a stub.
8. **Placement is a judgement.** Both reviews applied this repository's rule and the Qubes bulletins above. A reader who requires that no label colour at all remains would keep this item in folder `02`.

**Completed 10 December 2026 ([Trace 52](../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt)):** With `qubes-gui-daemon-4.3.20-1.fc41` installed in `dom0` and started normally via `qvm-start-daemon`, unpatched `4.3.20` (and a control rebuild without `#193`) reproduced `5/5` faulty runs, while per-qube `gui-override-redirect=disabled` after a full `qvm-shutdown --wait && qvm-start` restart, `dom0` `gui-default-override-redirect=disabled`, and `#193`-patched `4.3.20` each produced `0/5` faulty runs.

## Earlier lab-only results (not part of this claim)

Before Trace 42 this issue was studied with real `qubes-guid` binaries and real window managers on `Xvfb`, with a fake GUI agent over a socket vchan (lab-assisted, not live). Those runs reached the same faulty state with stock code (for example 5 of 5, and 14 of 15 in the Fable review's own runs, for the minimize sequence on Xfwm4) and 0 with the fix; the full matrix across four window managers is in the [`p4-gui-x11` README](../../patches/verified/post-saturation/p4-gui-x11/README.md). The Xvfb results for a desktop without a top panel are lab-only and are not part of this claim.

The earlier live run, [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt), is **not** evidence for the stock behaviour: its "before" binary was `v4.3.18` plus this project's earlier patches (including `h03`), not the official package, and its `border_px` value was one 2x2 corner sample of the window, not a count of what was on screen. Trace 42 replaces it for this claim.

## Files

| File | What it is |
|---|---|
| [`traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) | Console output of the whole test (SHA-256 `2ed6cfb2189787aeaa44b724cc673cbd02885e75f4040dfb73feb465e0e963b4`) |
| [`traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast`](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.cast) | The same, recorded live with real timing (893.2 s, including the 651.5 s pause of run 5) (SHA-256 `c7f145be201598fa3a6a21021536db6fccb324fe757bab481bfc3adcfda96b63`) |
| [`traces/42-shots/`](../../traces/42-shots/) | The 20 trial-0 screenshots and `SHA256SUMS.txt` |
| [`reproducers/trace42-gui-p401/`](../../reproducers/trace42-gui-p401/README.md) | The lab-assisted guest and dom0 test harness (`t42_guest_icccm.c`, `t42_dom0_measure.py`, `run_trace_42.sh`) and compile / throwaway-VM setup notes |
| [`patches/verified/post-saturation/p4-gui-x11/`](../../patches/verified/post-saturation/p4-gui-x11/README.md) | The fix (6 files for the different bases) |
| [Advisory 47](../02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md) | Where this issue was listed before 8 December 2026; it now holds only the dom0-only `_NET_WORKAREA` exit |

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

