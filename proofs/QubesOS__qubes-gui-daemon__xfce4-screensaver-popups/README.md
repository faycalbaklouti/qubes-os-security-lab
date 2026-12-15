# qubes-gui-daemon#201: with the PR, a qube's popups no longer show through the lock screen

While the screen is locked, the GUI daemon in dom0 sometimes stacks a qube's popup windows above the lock screen, so they show through it. With the stock GUI daemon, a test popup was visible in 19 of 2841 captured frames over the default blank saver, and in 150 of 2473 over an animated one. With the two-commit fix it was visible in none.

Only windows that the qube draws show through: popup menus, tooltips and its own notification bubbles. Notifications that go through the default notification proxy did not show through. The test ran on Qubes OS 4.3.2 inside QEMU/KVM, with one virtual VGA output. The main log is [e2e.log](e2e.log).

Pull request: [QubesOS/qubes-gui-daemon#201](https://github.com/QubesOS/qubes-gui-daemon/pull/201), opened on 13 December 2026 for issue [QubesOS/qubes-issues#10465](https://github.com/QubesOS/qubes-issues/issues/10465). Its diff has the same changed lines as the two patch files in this folder.

## Why the guard in qubes-guid fails

These windows are override-redirect windows. qubes-guid has a guard that keeps such windows below a screen locker. The guard doesn't work with xfce4-screensaver, the default locker of R4.3, for two reasons:

1. The default list of screensaver names has only `xscreensaver`. The windows of xfce4-screensaver have the WM_CLASS name `xfce4-screensaver`, as the stacking listings in [e2e.log](e2e.log) show. So qubes-guid doesn't treat them as a screensaver.
2. `restack_windows()` looks for a screensaver only below the qube's window, as if that window were always on top. When a popup was mapped earlier, qubes-guid moved it below the locker, and it stays there after it is unmapped. When the qube maps it again, the search reaches the popup first and finds no screensaver. `handle_map()` then raises the popup above the lock screen. The window is also mapped and drawn before it is moved down.

## The fix

Two commits on `main` of QubesOS/qubes-gui-daemon:

- `530dcc900313759854c8a54aab321c55e1334066`, "Recognize xfce4-screensaver as a screensaver by default": patch [0001](0001-Recognize-xfce4-screensaver-as-a-screensaver-by-defa.patch).
- `908194bcd7a320175adf722707dcd762c34ec148`, "Keep VM popups below the screensaver when they are mapped again": patch [0002](0002-Keep-VM-popups-below-the-screensaver-when-they-are-m.patch).

They were tested on R4.3.2 as cherry-picks onto `v4.3.20`. The picked commits are `5f7e121` and `726c8f8`, and both apply cleanly. The pull request carries the same two changes as commits `2cd53ce87138a9c796731262d1efbc86a705543a` and `deb2196a9b7acc65a1bc32ed3274e8e094440f5d`.

## Result

In the qube, a 480x160 magenta override-redirect window with the text "VM POPUP: private message" is mapped every 100 ms and unmapped after 50 ms ([scripts/vm-popup.py](scripts/vm-popup.py)). The dom0 display is captured with QMP `screendump` at 41 to 50 frames per second, for 60 s per locked run. A frame counts when it has magenta pixels ([scripts/framecap.py](scripts/framecap.py)).

Each cell gives the frames with the popup, of the frames captured. The columns are the qubes-gui-daemon builds in dom0: stock 4.3.20-1, the first commit only (1st), and both commits.

| Screen | Stock | 1st | Both |
|---|---|---|---|
| Locked, blank saver | 19 of 2841 | 5 of 2501 | 0 of 3030 |
| Locked, animated saver | 150 of 2473 | 89 of 2635 | 0 of 2769 |
| Unlocked desktop | 76 of 226 | 73 of 213 | 82 of 244 |

The blank saver is the default. The animated saver is "Floaters". The unlocked desktop is the control.

An earlier stock run with the same steps gave 12 of 2796 and 140 of 2854. It is in [logs/first-commit-only-e2e.log](logs/first-commit-only-e2e.log), which also has the results for the first commit alone. The counts per frame are in [frames/](frames/).

![Stock daemon: the qube's magenta popup over the lock screen](frames/1-stock-locked-floaters-hit-00030.png)

Stock, locked, animated saver. The qube's popup is drawn over the lock screen.

![Both commits: only the lock screen](screens/2-fix-locked-floaters.png)

Both commits, locked, animated saver. Only the lock screen is shown.

### Notifications through the proxy

Notifications that go through the default notification proxy are shown by xfce4-notifyd in dom0. They did not show through the lock screen: 0 of 1306 frames had any non-black pixel while the qube sent a notification every 0.3 s ([logs/notifications-through-the-proxy.log](logs/notifications-through-the-proxy.log)).

### Normal use with both commits

- Unlocked, the popup is still drawn above other windows, including a qube window under it: 79 of 246 frames ([screens/5-fix-unlocked-over-window.png](screens/5-fix-unlocked-over-window.png)).
- Qube windows and notifications work as before ([screens/3-fix-window-and-notification.png](screens/3-fix-window-and-notification.png)).
- Locking with a qube window open hides it, and unlocking works.

The stock packages were installed again at the end, and `rpm -V` is clean.

## Environment and builds

- Qubes OS 4.3.2 inside QEMU/KVM on an Amazon EC2 host: dom0 Linux 6.18.64-1.qubes.fc41 and Xen 4.19.6.
- KSM was on at the outer host. KSM can change timing. The stock and the fixed runs ran the same way on the same system.
- dom0 packages: xfce4-screensaver-4.18.4-5.fc41, qubes-gui-daemon-4.3.20-1.fc41 and xfwm4-4.18.0-4.fc41. xfwm4 compositing was on, which is the default.
- The qube runs the fedora-44-xfce template with qubes-gui-agent-4.3.21-1.fc44.
- Screen: one virtual VGA output, 1280x800.

The stock RPMs are the signed 4.3.20-1 packages from the R4.3 security-testing repo. Their header digests match the ones that dom0 had installed.

The test builds were made from `git archive` of the commits with `rpm_spec/gui-daemon.spec.in`. rpmbuild ran in a Fedora 41 container, with build dependencies from the Qubes R4.3 host repo ([scripts/build-guid.sh](scripts/build-guid.sh)). `xside.c` builds with `-Wall -Wextra -Werror` and no warnings.

The PR head on `main`, version 4.4.0, was compile-checked the same way, with no warnings. It was built against the `main` headers of `qubes-gui-common`. The log is [logs/main-compile-check.log](logs/main-compile-check.log). That build was not run. The checksums are in [SHA256SUMS](SHA256SUMS).

## How it was run

- [scripts/e2e-10465.sh](scripts/e2e-10465.sh) drives the main runs from the host machine. Its output is [e2e.log](e2e.log).
- A [second script](scripts/e2e-10465-unlocked-stacking.sh) drives the stacking check on the unlocked desktop. Its output is the [stacking log](e2e-unlocked-stacking.log).
- Each run restarts the qube, so that qvm-start-daemon starts the installed qubes-guid.
- The dom0 helpers are [scripts/dom0-helper-h.sh](scripts/dom0-helper-h.sh) and [scripts/xstack.py](scripts/xstack.py). The second prints the override-redirect windows in stacking order, with WM_CLASS.
- [traces.md](traces.md) has folded copies of the traces for a PR body.

## Not covered

- Real hardware and a real GPU. The test system has one virtual VGA output, and xfwm4 compositing was on.
- Other lockers: xscreensaver on systems upgraded from R4.2, and the KDE `kscreenlocker_greet`. [QubesOS/qubes-gui-daemon#194](https://github.com/QubesOS/qubes-gui-daemon/pull/194) adds the latter to the same default list.
- sys-gui.
- Running the `main` (R4.4) build.
- The reporter's exact setup in #10465. It wasn't confirmed. In this test only windows drawn by the qube showed through.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
