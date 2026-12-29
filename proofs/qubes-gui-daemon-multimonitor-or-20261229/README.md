# qubes-gui-daemon: keep override-redirect windows on one monitor

A malicious qube can put a frameless popup window across a monitor edge, so its colored border is partly off screen. It can also make one cover a whole monitor and still pass the 90% size limit. This needs a multi-monitor setup whose monitors differ in size or position. The patch checks both rules against the one monitor the window overlaps most, instead of the box around all monitors.

This narrows [QubesOS/qubes-issues#4705](https://github.com/QubesOS/qubes-issues/issues/4705) and does not close it. Two separate override-redirect windows that are each under 90% of one monitor are still allowed. The pull request for `QubesOS/qubes-gui-daemon` is written but not opened yet. The repository has an earlier pull request of ours, [qubes-gui-daemon#209](https://github.com/QubesOS/qubes-gui-daemon/pull/209), that is still open, so this one waits for it.

Proposed tag: `[sec:low]`.

## Security grounds

The attacker is a malicious qube. It controls the size and position of its own override-redirect windows through the GUI protocol. The colored border that marks a window with its qube is the trust indicator in dom0, and the window can push that border partly off screen or cover a whole monitor. The precondition is a multi-monitor layout whose monitors differ in size or offset, so it is not the default on a single-display laptop. On a Qubes OS 4.3.2 dom0 with two such monitors, a 522x542 popup from a red qube covered the whole 520x540 right-hand monitor. Nothing here lets the qube leave its own window space, which is why the priority is low.

## What the patch changes

The two checks for override-redirect windows in `gui-daemon/xside.c` used `_NET_WORKAREA`. That property is the bounding box of all monitors. With mixed monitors the box includes screen areas that no monitor shows, so a popup could sit across a monitor edge there. A window that covered a whole monitor could still be smaller than 90% of the box, so the size limit never fired.

Both functions now use the RandR 1.5 monitor that the window overlaps most. If no monitor overlaps, they use the closest one. The part of the monitor that lies inside the work area is used, so panel struts still count. Without RandR 1.5 monitors, or with a single monitor, nothing changes.

The monitor list lives in `Ghandles` and is refreshed by `update_work_area()`. That function already runs at startup, on `reload()` after the screen layout handler sends SIGHUP, and when the window manager rewrites `_NET_WORKAREA`. The two functions above only read the cache, so a window create or configure message causes zero X11 round trips. A first version queried RandR on every message, and the pre-review asked for the cache for that reason.

The change is 79 added and 8 removed lines in three files. It adds `xrandr` to the build's package list, and the packages already depend on libXrandr.

Patch: [`0001-xside-keep-override-redirect-windows-on-one-monitor.patch`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/0001-xside-keep-override-redirect-windows-on-one-monitor.patch)

## Live Qubes OS 4.3.2 dom0

The run used Qubes OS 4.3.2 with `qubes-gui-dom0` 4.3.18, xfwm4 4.18.0 and Xorg 21.1.23. The dom0 ran as a nested virtual machine with one virtual output, and two RandR monitors of different size and offset were set with `xrandr --setmonitor`. A left monitor of 760x800 at +0+0 and a right monitor of 520x540 at +760+260 leave dead space above the right one. A real red qube created three popups through the real GUI protocol. The patched `qubes-guid` was mounted over `/usr/bin/qubes-guid`, and the stock binary was restored afterwards. Both screenshots are the whole 1280x800 screen, read from the virtual machine's framebuffer.

| Popup | Before (stock `qubes-guid`) | After (patched) |
|---|---|---|
| 522x542 at 758,258, covers the right monitor | `override_redirect=1`, covers the whole monitor, border partly off screen | `override_redirect=0`, the window manager frames it, the existing size-limit warning appears |
| 240x110 at 850,80, in dead space above the right monitor | stays at y=80 | moved to y=260, the top of the right monitor |
| 220x120 at 120,160, on the left monitor | unchanged | unchanged |
| Layout change: right monitor top 260 to 340, then SIGHUP | not run | a 240x110 popup lands at y=340 |

![Before: the blue popup covers the whole right monitor with no window frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/before-multimonitor-or.png)

Before: the blue popup covers the whole right monitor and has no window manager frame. The green popup floats in the dead space above that monitor.

![After: the blue popup has a window frame and the green popup moved onto the right monitor](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/after-multimonitor-or.png)

After: the blue popup is framed by the window manager and a warning notification is shown. The green popup has moved onto the right monitor. The purple popup on the left monitor is where it was.

## Other checks

| Check | Result |
|---|---|
| Build with the repository flags (`-Wall -Wextra -Werror`), Fedora 41, gcc 14 | 0 warnings |
| Same build with AddressSanitizer and UBSan | builds, 0 warnings in the changed code |
| Existing Python unit tests | 9 pass |
| Real Xorg harness with the real `xside.c`: dual asymmetric, dual stacked, triple and single layouts | 26 of 26 scenarios pass, plain and with sanitizers |
| Layout change after a monitor moves | the popup uses the old rectangle until `reload()`, then the new one |
| Adversarial cases: RandR below 1.5, no RANDR extension, zero monitors, cloned and overlapping monitors, extreme coordinates | 79 of 79 and 8 of 8 pass |
| 1,252 `update_work_area()` and `reload()` refreshes under AddressSanitizer with leak detection | 0 bytes leaked, no memory growth |
| Single-monitor scenarios (5) | same result as before the patch |

In the harness, a popup in the dead space above the laptop monitor had 0 of 4 border sides visible before and 4 of 4 after. A 1922x1084 window over the laptop monitor kept `override_redirect` before and loses it after.

## What is not covered

The monitors on the dom0 were defined with `xrandr --setmonitor` on one virtual output, not by two physical panels. Windows that are already mapped when a monitor is unplugged or shrunk are not moved until their next configure or map message, the same as on `main`. Between a RandR change and the next `reload()` or `_NET_WORKAREA` update, the cache is old. The screen layout handler's SIGHUP closes that gap in practice. In a mirror where a smaller monitor sits inside a larger one, a window past the smaller monitor counts as overlapping the larger one. How xfwm4 frames a window after the patch clears its `override_redirect` flag was only checked for the cases above. The commit is local and unsigned, and it will be PGP-signed before it is pushed.

## Files

- [`0001-xside-keep-override-redirect-windows-on-one-monitor.patch`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/0001-xside-keep-override-redirect-windows-on-one-monitor.patch)
- [`live-qubes-4.3.2-multimonitor.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/live-qubes-4.3.2-multimonitor.log)
- [`xorg-multimonitor-harness.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/xorg-multimonitor-harness.log)
- [`r2-summary.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/r2-summary.md)
- [`code-review.md`](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/code-review.md)
- [`before-multimonitor-or.png`](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/before-multimonitor-or.png)
- [`after-multimonitor-or.png`](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/after-multimonitor-or.png)

<details>
<summary>Models used, per step</summary>

| Step | Model |
|---|---|
| Patch, commit message and Xorg harness | Claude Sonnet 5.6 (the writer named in the review record) |
| First review of the earlier version (asked for the cache, a live run and the #4705 reference) | Claude Opus 5.5 |
| Code and cross-family review of the final tree `7b9a416c3fd1` | Gemini 4 Carbon (`SHIP`) |
| Live dom0 run and screenshots | run by the same lane as the patch, driver model not recorded separately |
| This page and the pull request text | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.6 wrote the patch, Sonnet 5.5 this page, Opus 5.5 and Gemini 4 Carbon reviewed the change, and a real dom0 run produced the screenshots and logs.
