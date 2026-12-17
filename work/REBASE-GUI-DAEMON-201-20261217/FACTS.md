# Facts: QubesOS/qubes-gui-daemon#201, rebased onto `main` after #193 (17 Dec 2026)

Title (unchanged): `Keep qube popups below the xfce4-screensaver lock screen [bug:mid]`.
Kind: bug, mid. No security claim: the tests show a qube's popup drawn above the lock screen, not input reaching it.

Two commits on `main` (which now has #193), one file (`gui-daemon/xside.c`), 18 insertions, 16 deletions. The commits and their messages are the PR's; the rebase only moved the stacking check in front of the new `map_vm_window()` call that #193 added. The text is the PR description, written again because the old one no longer matches the branch (it mentioned the overlap with #193 and older test runs).

## Visible: symptom

- On Qubes OS 4.3, a qube's override-redirect windows, such as menus and tooltips, can appear above the xfce4-screensaver lock screen.

## Visible: cause and change, commit 1

- qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver.
- Commit 1 adds `xfce4-screensaver` to the default list and to the `--help` text, which the man page is generated from.

## Visible: cause and change, commit 2

- With the name in the list, a popup still shows through. A popup that a qube maps again is often already below the locker, because unmapping keeps the stacking order. `restack_windows()` stops its search at the popup, finds no screensaver, and `handle_map()` raises the popup above the lock screen.
- Commit 2 searches the whole stack and raises the popup only when no screensaver is found. It restacks the popup before mapping it, so a new popup isn't drawn above the lock screen while the stacking order is queried.

## Visible: relation to the issue (one sentence)

- A user reported popups above the lock screen in QubesOS/qubes-issues#10465, but that report is about notifications, and I tested qube popups, not notifications, so the PR is related to the issue, not its fix.

## Visible: overlap (one sentence)

- QubesOS/qubes-gui-daemon#194 (still open) adds `kscreenlocker_greet` to the same default list.

## Testing fold (bold Testing and verification fold)

- Where: Qubes OS 4.3.2 on real hardware, the dom0 display with xfwm4 and the real xfce4-screensaver lock screen. RPMs built from the package spec, installed in dom0 one after the other: `main`, the first commit alone, this branch, `main` again. Stock packages restored at the end.
- How: a qube maps a 480x160 override-redirect popup every 100 ms and keeps it for 50 ms. The screen is locked with `loginctl lock-session`, with the default blank lock screen and with the animated floaters theme, 30 s each. A script samples the stacking order and another grabs whole frames of the screen at the same time.
- Before (`main`): the popup was above the lock screen in every sample in which it was mapped (15,040 of 15,040 with the blank lock screen) and showed in 143 of 5,270 frames.
- First commit alone: above in 6,486 of 15,001 samples.
- After (this branch): above in 0 of 18,209 samples, and 0 of 4,628 frames showed it; with the floaters lock screen 0 of 14,167 samples and 0 of 7,281 frames. `main` again: 12,797 of 12,797.
- Normal use: unlocked, the popup is still the top-most window on every build (this branch: 3,764 of 3,764 samples). The checks of #193 give the same results on this branch as on `main`: a minimized window that the qube unmaps is withdrawn (5 of 5), no override-redirect window ends up inside a window frame (0 of 105 races), and the 13 normal-use checks with the qube's own GUI agent pass.
- Not tested: xscreensaver, other screen lockers, a GUI domain such as sys-gui, and notifications.
- Screenshots (whole dom0 screen, locked with the floaters theme):
  - `main`: the qube's popup over the lock screen: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/main-locked-floaters-popup-over-lock-screen.png
  - this branch: only the lock screen: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/branch-locked-floaters-lock-screen-only.png
- Proof page: PROOF_URL (write the literal word PROOF_URL as the link target; it is replaced with the permalink when the page is published. Write TRACKER_SHA in the image URLs as given; it is replaced the same way.)

## Trace fold (plain fold, decisive lines only)

The stacking samples, blank lock screen, one line per build, from the run log (each line goes on in the log with the unlocked and frame-window counts):

```
main-locked-blank: 35825 samples in 30.0 s, 35825 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 15040, above the bottom-most screensaver window in 15040; ...
commit1-locked-blank: 33051 samples in 30.0 s, 33051 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 15001, above the bottom-most screensaver window in 6486; ...
branch-locked-blank: 39214 samples in 30.0 s, 39214 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 18209, above the bottom-most screensaver window in 0; ...
main-again-locked-blank: 30473 samples in 30.0 s, 30473 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 12797, above the bottom-most screensaver window in 12797; ...
```

The frames, the same runs:

```
main-locked-blank: 5270 frames in 30.0 s (175.7 fps), 143 frames show the qube's magenta popup (max 71633 px)
commit1-locked-blank: 7041 frames in 30.0 s (234.7 fps), 95 frames show the qube's magenta popup (max 71633 px)
branch-locked-blank: 4628 frames in 30.0 s (154.3 fps), 0 frames show the qube's magenta popup (max 0 px)
main-again-locked-blank: 6829 frames in 30.0 s (227.6 fps), 166 frames show the qube's magenta popup (max 71633 px)
```

## Trailer

- Related to QubesOS/qubes-issues#10465
- Disclosure, one sentence, last line: a user reported the bug; AI agents wrote the patch and this text and ran the tests, with nothing checked by hand; it names the models: patch and rebase by Claude Opus 5.5, reviewed by GPT 6.3 Astra; text by Claude Opus 5.5, cut by GPT 6.3 Astra.
