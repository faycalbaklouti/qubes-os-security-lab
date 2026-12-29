# Audit update 29 December 2026: Wave 17, and the newest pull request updates

Wave 17 found two bugs worth a fix and three more that stay in this tracker. It also finished four pull request updates that were waiting on live tests.

The wave read four areas of the Qubes OS 4.3.2 trusted base. These were the Linux backend drivers in the net qube and the USB qube, and the Xen user-space daemons with the Linux stubdomain. They also included the GUI and audio daemons and the places where two components hand data to each other. Every candidate was re-checked against the current upstream code, against our earlier submissions, and against the Qubes threat model before we decided where it goes. [submissions.md](../submissions.md) lists every issue and pull request that came out of it.

| Finding | Where it went | Tag |
|---|---|---|
| `xen-netback` reads past a stack array when a frontend sends a zero-size last slot | Fix and proof published, mail to the Xen security team held for a human reporter | `sec:mid` |
| A qube window can cover a monitor in a multi-monitor layout and hide its frame | Fix and proof published, pull request held until `qubes-gui-daemon#209` is reviewed | `sec:low` |
| `libxl` drops the error of a failed PCI detach | Tracker only | none |
| `qubes-desktop-linux-awesome` lets a window leave its decorated box | Tracker only | none |
| `qmemmand` raises an exception on a very long memory value | Tracker only | none |

## The net qube driver bug

The Linux driver `xen-netback` runs in every net qube and in `sys-firewall`. A qube controls the ring it shares with that driver. When a qube sends a packet that has 18 continuation slots and a zero-size last slot, the loop in `xenvif_get_requests()` steps past the 18-entry stack array that holds the requests.

The loop counts a slot only when it is not empty. That is a side effect of the fix for XSA-448, which moved the counter into the loop body and added a `continue` for empty slots. Before that fix every slot moved the counter forward. The current mainline kernel and the Qubes kernels 6.18.51 and 6.18.68 all still have the loop as it was written for XSA-448, so the XSA-448 fix is incomplete. The patch bounds the loop by the number of slots left, which is one line and matches how the first loop in the same function works.

We looked at what sits behind the array in the shipped 6.18.51 module. Nothing the qube controls is there. The first element past the array overlays the stack protector canary and the saved registers, so the driver reads one 12-byte element made of those values as if it were a request. The guest does not choose those bytes. We did not follow what the later stages do with it, so we claim only the out-of-bounds read and tag it `sec:mid`. An earlier draft said the bug leaks kernel stack memory to the qube, and we dropped that wording because the evidence doesn't show it.

We built the patched module from the matching kernel-devel package and checked that the unpatched rebuild has the same instructions as the shipped module. We then loaded the patched module in a live net qube on Qubes OS 4.3.2 and checked that it still passes normal traffic. We did not write a frontend that sends the bad packet, so the overrun itself is shown by the compiled code and a user-space harness, not by a crash.

The proof folder holds the build, the stack-frame map and the live regression run: [proofs/linux-xen-netback-fraglist-oob-20261229](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/24cf7f34b2e1/proofs/linux-xen-netback-fraglist-oob-20261229).

The mail to the Xen security team is drafted and held. The Linux kernel's rules for AI-assisted patches require a human to review the report and add the sign-off, and we haven't sent a patch without that. We opened no ticket on `qubes-issues`, because the Xen security team owns netback advisories.

## A qube window that covers a monitor

The GUI daemon keeps a window frame on screen by clamping the window to one box, the whole desktop work area. On a laptop with an external monitor of a different size, that box is larger than either screen. A window that asks to be drawn over the seam, or into the dead space of the layout, can end up covering the entire laptop screen with none of the four frame sides visible. In a triple-monitor test layout, one window covered 100% of the laptop monitor with 0 of 4 frame sides showing.

The fix reads the monitor rectangles from RandR 1.5 and keeps the window on a single monitor. The first version asked the X server for them on every window request. A review pointed out that the daemon already refreshes its layout when a monitor changes, so the fix now caches the rectangles there and adds no X requests per window. If RandR 1.5 is missing, it falls back to the old box.

We ran the change in a live dom0 with a real qube and took full-screen screenshots before and after. A RandR hotplug test confirms that the cache follows a monitor change. The proof folder has the screenshots, the logs and the patch: [proofs/qubes-gui-daemon-multimonitor-or-20261229](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a00e57727881/proofs/qubes-gui-daemon-multimonitor-or-20261229).

This narrows the problem but does not close it. Two windows that are each under 90% of a monitor can still hide the frame together, and that gap is the one in `qubes-issues#4705`, which has been open since 2019. Window frame spoofing has never been in the scope of a Qubes security bulletin, so there is no new ticket. The pull request will say that it is related to `#4705`. It is held until `qubes-gui-daemon#209` is reviewed, so that two of our pull requests don't wait in the same repository at once.

The same layout problem also exists in the window manager. That part is covered by `qubes-desktop-linux-xfce4-xfwm4#26`, described below.

## Pull request updates

Four pull requests changed today. Two are ready for review again, one is smaller, and one now passes lint.

| Pull request | Issue | Now | What changed |
|---|---|---|---|
| `qubes-desktop-linux-xfce4-xfwm4#26` | `qubes-issues#11503`, `sec:high` | `b30909743971` | Handles a minimum size set at map time, several monitors, a border drag and shaded windows. Tested live in a Qubes OS 4.3.2 dom0. Ready for review, CI green. |
| `qubes-desktop-linux-xfce4-xfwm4#27` | `qubes-issues#11505`, `sec:low` | `d2564a3ec637` | A direct backport of upstream Xfce commit `9f2315e6df34`. Tested live with a stalled qube and a dom0 window manager. Ready for review, CI green. |
| `qubes-core-admin-client#575` | `qubes-issues#11483`, `sec:low` | `f1c2df83510e` | Cut to 21 added and 7 removed lines. Tested live in a Qubes OS 4.3.2 dom0. CI green. |
| `qubes-core-agent-linux#724` | `qubes-issues#11491`, `sec:low` | `f1fd1eeb4877` | Lint cleanup, `pylint` now scores 10.00 of 10. CI green. |

For `#26`, the earlier version missed the case where a qube maps a window whose minimum size is larger than the work area. The window manager then skipped the step that fits a new window to the screen and the window covered a second monitor with no title bar. Our review of the pull request found the same result with an oversized window in only one dimension, so the fix now covers that too.

For `#27`, the issue is now tagged `sec:low`. A stalled qube can make dom0's window manager reuse a freed window after the user closes it. A pull request that matches upstream Xfce exactly gives the maintainers the least to review. The proof folder with the live run is [proofs/w7-1-02-xfwm4-uaf-9f2315e6](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ccd1d6a20a7a/proofs/w7-1-02-xfwm4-uaf-9f2315e6).

## Findings that stay in this tracker

Three real bugs do not meet the bar for an issue on `qubes-issues`. We record them here so the work is public and nobody repeats it.

### `libxl` drops the error of a failed PCI detach

In `tools/libs/light/libxl_pci.c`, `pci_remove_done()` throws away the return value of the XenStore cleanup. `pci_remove_stubdom_done()` ignores whether the stubdomain removal worked and reports success anyway. Both are present in Xen 4.19, in the Qubes 4.19.6-10 tree and in current Xen staging.

On a default Qubes OS 4.3.2 qube, which is an HVM guest with a stubdomain, neither function is reached. `libxl` never creates the backend node for such a guest, because of Xen commit `83aa53f11094`, so a detach stops at an earlier check. Other paths do reach the code. There the hypervisor has already put the device into quarantine, and neither `libvirt` nor `xen-pciback` moves it back to dom0. The device is not handed on to another qube.

On upstream Xen the bug is real. A device that falsely looks detached from a PV guest can be handed to an HVM guest whose QEMU runs in dom0, and both guests then reach the device. That is a report for the Xen security team and not a Qubes advisory, so it has no ticket here.

### `qubes-desktop-linux-awesome` lets a window leave its box

The `awesome` window manager is an optional community package, not the default. A qube window can choose its own geometry and trigger floating rules so that it escapes the box where Qubes draws the trust decoration. The bug is real on `awesome` 4.3 under a test X server. We never ran it in a Qubes dom0.

The effect is spoofing of the decoration. That has never been in scope for a Qubes security bulletin, and nobody has reported it. The fix also grew, and each of the first two review rounds found a new way around it. A maintainer would have to carry a large patch for a package few people use. It stays here unless a user or maintainer asks for it.

### `qmemmand` fails on a very long memory value

Each qube reports its memory use to dom0 as a plain decimal number in XenStore. `qmemmand` turns that number into a float. Some values of 306 digits or more make `pref_mem()` raise `OverflowError`, and the qube's value stays stored, so every later balancing step and every request for memory raises the same error. New qubes then fail to start with a memory error until the qube that wrote the value is stopped. Stopping it clears the state at once.

We reproduced this against the unmodified `qubes-core-admin` code with a stand-in for the Xen calls. The result is a loss of service, and Qubes does not treat a pure denial of service as a security bulletin. We opened no ticket.

## What this changes for readers

If you use `sys-net` or `sys-firewall` on kernel 6.18, the net qube bug needs a kernel fix from upstream. Until then, a qube that you do not trust can make the net qube's driver read a few bytes past a stack array. We have not shown a way to turn that into more.

If you attach several monitors of different sizes, the window frame of a qube can still be hidden by two large windows, as it could before. The fix narrows the single-window case.

The three tracker-only findings need nothing from you.

Written with AI assistance: Claude Opus 5.5 reviewed the three candidates before we opened anything. Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra triaged the rest, Claude Sonnet 5.5 wrote the build summary and this page, and no step was checked by hand.
