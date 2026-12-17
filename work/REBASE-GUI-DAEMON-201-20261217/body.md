A qube's override-redirect windows, such as menus, can appear above the xfce4-screensaver lock screen on Qubes OS 4.3.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list and to `--help`, the source for the man page.

A remapped popup is often already below the locker because unmapping preserves the stacking order. `restack_windows()` stops at the popup and misses the screensaver, so `handle_map()` raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It restacks the popup before mapping it so a new popup isn't drawn above the lock screen during the stacking query.

A user reported notifications above the lock screen in QubesOS/qubes-issues#10465. I haven't tested notifications, so this change may not fix that report.

<details><summary><strong>Testing and verification</strong></summary>

I tested in dom0 of Qubes OS 4.3.2 on real hardware, with xfwm4 and the xfce4-screensaver lock screen. I built RPMs from the package spec and installed them in order: `main`, the first commit alone, this branch, then `main` again. A qube mapped a 480x160 override-redirect popup every 100 ms and kept it for 50 ms. I locked the screen with `loginctl lock-session`, once with the blank lock screen and once with the floaters theme, and sampled the stacking order and whole screen frames at the same time.

On `main`, the popup was above the blank lock screen in every mapped sample and showed in 143 of 5,270 frames. With the first commit alone it was above in 6,486 of 15,001 samples. With this branch it was above in none of 18,209 samples and showed in no frame, and the floaters theme gave the same result. Unlocked, the popup stays on top. The #193 checks match `main`.

I didn't test xscreensaver, other screen lockers, a GUI domain such as sys-gui, or notifications. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1a5d5b7936cb2288974e1a6a580838a97e7ef0a7/proofs/QubesOS__qubes-gui-daemon__201-rebase/README.md).

`main`, locked with the floaters theme: the qube's popup is drawn over the lock screen.

![main: qube popup over the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1a5d5b7936cb2288974e1a6a580838a97e7ef0a7/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/main-locked-floaters-popup-over-lock-screen.png)

This branch, same test: only the lock screen shows.

![this branch: only the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1a5d5b7936cb2288974e1a6a580838a97e7ef0a7/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/branch-locked-floaters-lock-screen-only.png)

</details>

<details><summary>Stacking samples and frames, blank lock screen</summary>

```
main-locked-blank: 35825 samples in 30.0 s, 35825 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 15040, above the bottom-most screensaver window in 15040; ...
commit1-locked-blank: 33051 samples in 30.0 s, 33051 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 15001, above the bottom-most screensaver window in 6486; ...
branch-locked-blank: 39214 samples in 30.0 s, 39214 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 18209, above the bottom-most screensaver window in 0; ...
main-again-locked-blank: 30473 samples in 30.0 s, 30473 with a screensaver window (2 screensaver windows seen); a qube popup was mapped in 12797, above the bottom-most screensaver window in 12797; ...
```

```
main-locked-blank: 5270 frames in 30.0 s (175.7 fps), 143 frames show the qube's magenta popup (max 71633 px)
commit1-locked-blank: 7041 frames in 30.0 s (234.7 fps), 95 frames show the qube's magenta popup (max 71633 px)
branch-locked-blank: 4628 frames in 30.0 s (154.3 fps), 0 frames show the qube's magenta popup (max 0 px)
main-again-locked-blank: 6829 frames in 30.0 s (227.6 fps), 166 frames show the qube's magenta popup (max 71633 px)
```

</details>

Related to QubesOS/qubes-issues#10465

Written with AI assistance: AI agents wrote the patch and this text and ran the tests, with nothing checked by hand (patch and rebase by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, text by Claude Opus 5.5 and cut by GPT 6.3 Astra).
