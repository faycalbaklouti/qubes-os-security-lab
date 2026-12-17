A qube's override-redirect windows, such as menus and tooltips, can appear above the xfce4-screensaver lock screen on Qubes OS 4.3.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list and to the `--help` text, which the man page is generated from.

With the name in the list, a popup still shows through. When a qube maps a popup again, the popup is often already below the locker, because unmapping keeps the stacking order. `restack_windows()` stops its search at the popup and finds no screensaver, so `handle_map()` raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It also restacks the popup before mapping it. That way a new popup isn't drawn above the lock screen while the stacking order is queried.

A user reported popups above the lock screen in QubesOS/qubes-issues#10465, but that report is about notifications. I tested qube popups, not notifications, so this PR is related to the issue but doesn't fix it. #194 (still open) adds `kscreenlocker_greet` to the same default list.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 on real hardware, in dom0 with xfwm4 and the real xfce4-screensaver lock screen. I built RPMs from the package spec and installed them one after the other: `main`, the first commit alone, this branch, then `main` again. A qube mapped a 480x160 override-redirect popup every 100 ms and kept it for 50 ms. I locked the screen with `loginctl lock-session`, once with the blank lock screen and once with the floaters theme, and sampled the stacking order and whole screen frames at the same time.

On `main`, with the blank lock screen, the popup was above the lock screen in every sample where it was mapped, and it showed in 143 of 5,270 frames. With the first commit alone it was above in 6,486 of 15,001 samples. With this branch it was above in none of 18,209 samples and showed in no frame, and the floaters theme gave the same result. Unlocked, the popup is still the top-most window, and the checks from #193 give the same results on this branch as on `main`.

I didn't test xscreensaver, other screen lockers, a GUI domain such as sys-gui, or notifications. Full logs are on the [proof page](PROOF_URL).

`main`, locked with the floaters theme: the qube's popup is drawn over the lock screen.

![main: qube popup over the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/main-locked-floaters-popup-over-lock-screen.png)

This branch, same test: only the lock screen shows.

![this branch: only the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__201-rebase/screenshots/branch-locked-floaters-lock-screen-only.png)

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
