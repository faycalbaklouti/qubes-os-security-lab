# qubes-gui-daemon#201 on current `main`: qube popups and the xfce4-screensaver lock screen

A qube's popup is drawn above the xfce4-screensaver lock screen when dom0 runs qubes-gui-daemon built from its main branch. With [QubesOS/qubes-gui-daemon#201](https://github.com/QubesOS/qubes-gui-daemon/pull/201) rebased onto that branch, the popup stays below the lock screen, and the checks of #193 still pass. This page is the test of the rebased branch on the real lock screen of Qubes OS 4.3.2 on real hardware, on 17 Dec 2026.

[QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) was merged into `main` on 17 Dec 2026. It changed the line of `handle_map()` that maps the window, which is where #201 moves the stacking check, so the PR no longer applied. The rebased branch keeps the two commits of #201 and their messages. Only the hunk that conflicted changes: the stacking check now runs just before the new helper that maps the window, `map_vm_window()`. The tree of the branch is `972b95cfc5d430a80ad695a7662a637d977c19b9`, and the two commits are in [patch/](patch/).

## Result on the lock screen

A qube maps a magenta popup window every 100 ms and keeps it for 50 ms. During 30 s of each lock screen, one script reads the stacking order and another grabs whole frames of the screen at the same time:

| Build installed in dom0 | Lock screen | Samples with the popup mapped | Of those, popup above the lock screen | Frames grabbed | Frames that show the popup |
|---|---|---|---|---|---|
| `main` | blank (default) | 15,040 | 15,040 | 5,270 | 143 |
| `main` | floaters | 14,281 | 14,281 | 5,459 | 431 |
| first commit only | blank (default) | 15,001 | 6,486 | 7,041 | 95 |
| first commit only | floaters | 13,394 | 6,401 | 5,785 | 247 |
| this branch | blank (default) | 18,209 | 0 | 4,628 | 0 |
| this branch | floaters | 14,167 | 0 | 7,281 | 0 |
| `main` again | blank (default) | 12,797 | 12,797 | 6,829 | 166 |
| `main` again | floaters | 11,942 | 11,942 | 7,688 | 568 |

On `main` the default screensaver list has only `xscreensaver`, so qubes-guid doesn't see the lock screen and raises the popup above it at every map. The first commit adds `xfce4-screensaver` to the list. It still leaves the popup above the lock screen in a bit under half of the samples. When the qube maps the popup again while it is below the lock screen, qubes-guid raises it above, and the next map moves it back down. The second commit handles that case.

The stacking samples say where the popup was. The frames say what the screen showed. On the lock screen fewer frames show the popup than the samples would suggest. I didn't look into why, since with this branch neither the samples nor the frames ever have it above the lock screen.

`main`, locked with the floaters theme: the qube's popup is drawn over the lock screen.

![main: the qube's magenta popup over the black floaters lock screen](screenshots/main-locked-floaters-popup-over-lock-screen.png)

This branch, the same lock screen: only the lock screen (the two small gray mice are the floaters).

![this branch: the floaters lock screen without the popup](screenshots/branch-locked-floaters-lock-screen-only.png)

Both images are whole frames of the dom0 screen from the run. More frames are in [screenshots/frames/](screenshots/frames/), and the magenta pixel count of every frame is in [logs/frames/](logs/frames/).

Unlocked, the popup is still the top-most window on every build (6 s per build):

| Build | Samples with the popup mapped | Popup is the top-most window | Frames that show the popup |
|---|---|---|---|
| `main` | 4,052 | 4,052 | 585 of 1,290 |
| first commit only | 3,808 | 3,808 | 477 of 1,067 |
| this branch | 3,764 | 3,764 | 447 of 976 |
| `main` again | 3,904 | 3,904 | 436 of 927 |

In no build and no case was a mapped override-redirect window of the qube found inside another top-level window, such as a window manager frame.

## Result of the #193 checks on this branch

The rebase touches the code that #193 changed. So the run repeats the checks of [the last proof of #193](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md) on `main` and on this branch, with the same scripts:

| Check | `main` | this branch |
|---|---|---|
| The qube unmaps its minimized window: withdrawn by the window manager | 5 of 5 | 5 of 5 |
| The qube maps it again: shown as a managed window | 5 of 5 | 5 of 5 |
| Unmap and map with override-redirect at once, or after 1.5 s: a popup on the root window | 5 and 5 of 5 | 5 and 5 of 5 |
| A minimized window mapped again with override-redirect and moved to 0,0: override-redirect inside a frame | 0 of 5 | 0 of 5 |
| Map, unmap, then map with override-redirect after 0 to 10 ms: override-redirect inside a frame | 0 of 105 | 0 of 105 |
| Reuse after a redundant map, and the next remap: managed | 5 and 5 of 5 | 5 and 5 of 5 |
| A framed window unmapped and mapped with override-redirect in one write: managed; the next remap: popup | 5; 5 of 5 | 5; 5 of 5 |
| Must-keep list with the qube's own GUI agent | 13 checks pass | 13 checks pass |
| A window withdrawn and mapped again with override-redirect at once (must-keep list) | managed, 5 of 5 | managed, 5 of 5 |

The numbers are the same as in run 7 of that proof, which tested the tree that is now `main`. The must-keep list covers managed windows (xterm, a zenity dialog, xfce4-terminal), override-redirect menus and popups, oversized override-redirect windows losing the flag, a tray icon, and the window manager being replaced.

## How it was run

- Host: Qubes OS 4.3.2 on real hardware, the dom0 display of a desktop session with xfwm4 (compositing on) and xfce4-screensaver. The run holds the host's package and display locks for its whole length.
- The RPMs of each build replace the installed qubes-gui-daemon set in dom0 (`rpm -Uvh`). At the start the installed set matched the stock RPMs by header SHA-256. The stock RPMs come back at the end, with `rpm -V` clean, as [logs/t201r.log](logs/t201r.log) and [logs/swap-log.txt](logs/swap-log.txt) show.
- A throwaway qube named `test-qube` runs its own GUI agent. It is an AppVM of fedora-44-xfce without network. As on a normal system, `qvm-start-daemon` starts its qubes-guid, and the log prints the SHA-256 of the binary that each qubes-guid runs.
- In the qube, [kit/vm-popup.py](kit/vm-popup.py) maps one 480x160 magenta override-redirect window, a GTK popup like a messenger toast, every 100 ms and keeps it mapped for 50 ms. It is the same window every time, so every map after the first is a remap.
- The run locks the screen with `loginctl lock-session` and unlocks it with `loginctl unlock-session`, so xfce4-screensaver shows its real lock screen: first the default blank one, then the animated floaters theme.
- [kit/lockmon.py](kit/lockmon.py) reads the stacking order of the root window for 30 s per lock screen, as fast as the X server answers. Each sample says whether the qube's popup is mapped and whether it is above the bottom-most xfce4-screensaver window. Once a second it also looks for a mapped override-redirect window of the qube inside another top-level window.
- At the same time [kit/framecount.py](kit/framecount.py) grabs whole frames of the root window and counts the magenta pixels of the popup in each. It keeps the first 24 frames that show the popup, and a few sample frames.
- On `main` and on this branch, the run also repeats the checks of #193. Their scripts come from that proof and are in [kit/](kit/). For those checks a test program takes the place of the qube's GUI agent. I built it again from its published source, and the binary has the same SHA-256 as in that proof.
- [kit/t201r.sh](kit/t201r.sh) runs everything as root in dom0. During the run do-not-disturb is on, the X screensaver and DPMS are off and xfce4-screensaver doesn't start on idle, so only the run locks the screen. The script restores all of it at the end.

In the logs and scripts, the role name `test-qube` replaces the lab's name of the throwaway qube, and lab paths are shorter. The hashes that the logs print are those of the run scripts before that change.

## Builds and checks

I checked the three trees in a Fedora 41 container with the build dependencies of the package spec ([build/Containerfile](build/Containerfile), [build/check.sh](build/check.sh), [build/checks.txt](build/checks.txt)):

| Tree | `make all BACKEND_VMM=xen` with `-Werror` | `black -l80 --check` | `qubesguidaemon/tests` |
|---|---|---|---|
| `main` cd07eadd | 13 compiler calls, 0 warnings | clean | 9 tests OK |
| first commit dbff4447 | 13 compiler calls, 0 warnings | clean | 9 tests OK |
| this branch 880c3b05 | 13 compiler calls, 0 warnings | clean | 9 tests OK |

The RPMs come from `rpm_spec/gui-daemon.spec.in`, built with [build/rpmb.sh](build/rpmb.sh). The `BUILT-*.txt` files in [build/](build/) list the commit and tree of each set.

I also built qubes-guid with AddressSanitizer and UndefinedBehaviorSanitizer ([build/asan.sh](build/asan.sh), [build/asan.txt](build/asan.txt)). With the sanitizers, GCC warns on all three trees about a `strncpy()` call that #201 doesn't touch, so that build doesn't treat this one warning as an error. The call is safe: the next lines end the string and exit when the path is too long. Running `--help`, and a start with no qube to connect to, gave no sanitizer error on any tree. LeakSanitizer reports the same 11 bytes from libconfig on that early exit for all three.

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6, Xorg 21.1.23, xfwm4 4.18.0, xfce4-screensaver 4.18.4, kernel samepage merging off. Installed before and after the run: qubes-gui-daemon 4.3.20-1.fc41 and its subpackages. The qube ran qubes-gui-agent 4.3.21-1.fc44.

## Not covered

- xscreensaver, which R4.3 doesn't install, and other screen lockers, such as the one [QubesOS/qubes-gui-daemon#194](https://github.com/QubesOS/qubes-gui-daemon/pull/194) adds to the same list.
- A GUI domain such as sys-gui.
- The notification setup of the user who reported [QubesOS/qubes-issues#10465](https://github.com/QubesOS/qubes-issues/issues/10465): this run used a test popup, not notifications.
- Keyboard and pointer input: the run checks only what is drawn and how windows are stacked.

Earlier runs tested the PR's tree before the rebase: [frame captures of the lock screen on Qubes OS 4.3.2 in a virtual machine](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md) and [a stacking test with a stand-in lock window](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__201-stacking/README.md).

## Files

- [logs/t201r.log](logs/t201r.log): the whole run. The qubes-guid log of each build is beside it, in the `guid-*.log` files.
- [logs/swap-log.txt](logs/swap-log.txt): the lines of this run in the package swap log of the host.
- [logs/frames/](logs/frames/): the magenta pixel count of every grabbed frame, one table per build and screen.
- [screenshots/](screenshots/): the two images above, and one frame per build and screen in [screenshots/frames/](screenshots/frames/).
- [patch/](patch/): the two commits of the branch and the whole diff against `main`.
- [build/](build/): build, lint, test and sanitizer logs and scripts.
- [kit/](kit/): the run script and the test programs.

## Models used, per step

A user reported the problem in QubesOS/qubes-issues#10465, so no model found it.

Models used: code by Claude Opus 5.5 for the PR's code, its rewrite of 16 Dec and this rebase, code review by GPT 6.3 Astra for the plan, patch and final tree of the rewrite and the plan and final tree of this rebase, tests and this page by Claude Opus 5.5, the reused test scripts of #193 by Claude Fable 5.1 and Claude Opus 5.5, and PR text by Claude Opus 5.5 with cuts and a reader test by GPT 6.3 Astra.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.
