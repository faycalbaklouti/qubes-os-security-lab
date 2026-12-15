# A qube's popups show through the R4.3 lock screen (QubesOS/qubes-issues#10465)

On Qubes OS 4.3, override-redirect windows that a qube maps (popup menus, tooltips, its own notification bubbles) show up on top of the lock screen while the screen is locked. qubes-guid has a guard that keeps such windows below a screen locker, but it doesn't work with xfce4-screensaver, the R4.3 default locker, for two reasons:

1. The default screensaver name list has only `xscreensaver`. The xfce4-screensaver windows have the WM_CLASS name `xfce4-screensaver` (see the stacking listings in [e2e.log](e2e.log)), so qubes-guid doesn't treat them as a screensaver.
2. `restack_windows()` looks for a screensaver only below the qube's window, as if the window were always on top. A popup that was mapped before was moved below the locker then, and it stays there after it is unmapped. When the qube maps it again, the search reaches the popup first, finds no screensaver, and `handle_map()` raises the popup above the lock screen. The window is also mapped and drawn before it is moved down.

The fix is two commits on QubesOS/qubes-gui-daemon `main` (`530dcc900313759854c8a54aab321c55e1334066` "Recognize xfce4-screensaver as a screensaver by default" and `908194bcd7a320175adf722707dcd762c34ec148` "Keep VM popups below the screensaver when they are mapped again"): [0001](0001-Recognize-xfce4-screensaver-as-a-screensaver-by-defa.patch), [0002](0002-Keep-VM-popups-below-the-screensaver-when-they-are-m.patch). They were tested on R4.3.2 as cherry-picks onto `v4.3.20` (`5f7e121`, `726c8f8`; both apply cleanly).

## Result

In the qube, a 480x160 magenta override-redirect window with the text "VM POPUP: private message" is mapped every 100 ms and unmapped after 50 ms ([scripts/vm-popup.py](scripts/vm-popup.py)). The dom0 display is captured with QMP `screendump` at 41 to 50 frames per second, 60 s per locked run, and a frame counts when it has magenta pixels ([scripts/framecap.py](scripts/framecap.py)).

| qubes-gui-daemon in dom0 | Locked, blank saver (default) | Locked, animated saver ("Floaters") | Unlocked desktop (control) |
|---|---|---|---|
| stock 4.3.20-1 | popup in 19 of 2841 frames | 150 of 2473 | 76 of 226 |
| first commit only | 5 of 2501 | 89 of 2635 | 73 of 213 |
| both commits | 0 of 3030 | 0 of 2769 | 82 of 244 |

An earlier stock run with the same steps gave 12 of 2796 and 140 of 2854 ([logs/first-commit-only-e2e.log](logs/first-commit-only-e2e.log), which also has the first-commit-only row). Per-frame counts are in [frames/](frames/).

| Stock, locked, animated saver: the qube's popup is drawn over the lock screen | Both commits, locked, animated saver |
|---|---|
| ![stock](frames/1-stock-locked-floaters-hit-00030.png) | ![fix](screens/2-fix-locked-floaters.png) |

Notifications through the default notification proxy, which dom0's xfce4-notifyd shows, did not show through the lock screen: 0 of 1306 frames had any non-black pixel while the qube sent a notification every 0.3 s ([logs/notifications-through-the-proxy.log](logs/notifications-through-the-proxy.log)). What shows through is the qube's own windows.

Regression checks with both commits: unlocked, the popup is still drawn above other windows, including a qube window under it (79 of 246 frames, [screens/5-fix-unlocked-over-window.png](screens/5-fix-unlocked-over-window.png)); qube windows and notifications work as before ([screens/3-fix-window-and-notification.png](screens/3-fix-window-and-notification.png)); locking with a qube window open hides it, and unlocking works. The stock packages were installed again at the end (`rpm -V` clean).

## Environment and builds

Nested Qubes OS 4.3.2 lab: dom0 Linux 6.18.64-1.qubes.fc41, Xen 4.19.6, under QEMU/KVM on an AWS host with KSM on at L0 (KSM can change timing; the stock and fixed runs ran the same way on the same lab). dom0: xfce4-screensaver-4.18.4-5.fc41, xfwm4-4.18.0-4.fc41 with compositing on (the default), qubes-gui-daemon-4.3.20-1.fc41. The qube runs the fedora-44-xfce template with qubes-gui-agent-4.3.21-1.fc44. Screen: one virtual VGA output, 1280x800.

The stock RPMs are the signed 4.3.20-1 packages from the R4.3 security-testing repo; their header digests match the ones dom0 had installed. The test builds were made from `git archive` of the commits with the repo's `rpm_spec/gui-daemon.spec.in`, with rpmbuild in a Fedora 41 container and build dependencies from the Qubes R4.3 host repo ([scripts/build-guid.sh](scripts/build-guid.sh)); `xside.c` builds with `-Wall -Wextra -Werror` and no warnings. The PR head on `main` (4.4.0) was compile-checked the same way against `qubes-gui-common` `main` headers, with no warnings ([logs/main-compile-check.log](logs/main-compile-check.log)); it was not run. Checksums: [SHA256SUMS](SHA256SUMS).

## How it was run

[scripts/e2e-10465.sh](scripts/e2e-10465.sh) and [scripts/e2e-10465-unlocked-stacking.sh](scripts/e2e-10465-unlocked-stacking.sh) drive the runs from the lab host; outputs: [e2e.log](e2e.log), [e2e-unlocked-stacking.log](e2e-unlocked-stacking.log). Each run restarts the qube so that qvm-start-daemon starts the installed qubes-guid. dom0 helpers: [scripts/dom0-helper-h.sh](scripts/dom0-helper-h.sh), [scripts/xstack.py](scripts/xstack.py) (prints override-redirect windows in stacking order with WM_CLASS). Folded copies for a PR body: [traces.md](traces.md).

## Not covered

Real hardware and a real GPU (the lab has one virtual VGA output; xfwm4 compositing was on). Other lockers: xscreensaver on systems upgraded from R4.2, and KDE's `kscreenlocker_greet` (QubesOS/qubes-gui-daemon#194 adds it to the same default list). sys-gui. Running the `main` (R4.4) build. The reporter's exact setup in #10465 wasn't confirmed; in this test only windows drawn by the qube showed through.
