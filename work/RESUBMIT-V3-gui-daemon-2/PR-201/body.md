A qube's override-redirect windows, such as menus and tooltips, can appear above the xfce4-screensaver lock screen on Qubes OS 4.3.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list and the `--help` text used to generate the man page.

 A remapped popup is often already below the locker because unmapping preserves its previous stacking order. `restack_windows()` stops at the popup and misses the screensaver above it, so `handle_map()` raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It restacks the popup before mapping it so a new popup can't appear above the lock screen during the stacking query.

I can't confirm this fixes the reporter's case in QubesOS/qubes-issues#10465. Notifications drawn by dom0 through the default proxy didn't show through in my test. In-qube notifications are covered only if the daemon uses override-redirect windows. xfce4-notifyd doesn't by default.

This overlaps with #193 around the same `XMapWindow()` call and with #194, which adds `kscreenlocker_greet` to the same default list.

<details><summary><strong>Testing and verification</strong></summary>

I tested the real lock screen on Qubes OS 4.3.2 in a KVM virtual machine. It ran qubes-gui-daemon 4.3.20 with these commits, and a qube mapped a popup every 100 ms. With the default blank saver, the popup appeared in 19 of 2841 dom0 frames on stock, 5 of 2501 with the first commit and 0 of 3030 with both. On real hardware I used a stand-in locker with xfce4-screensaver's window class. The popup was stacked above it in every sample on `main`, in 14,922 of 30,068 mapped samples with `--screensaver-name xfce4-screensaver`, and in none on this branch. With the screen unlocked, popups still appear above other windows, qube windows and notifications work, and locking and unlocking work. I didn't test xscreensaver, a GUI domain such as sys-gui, or the real lock screen on real hardware. Proof: [run 1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md), [run 2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__201-stacking/README.md).

</details>

<details><summary>Frame counts and stacking samples</summary>

Run 1, frames with the popup over 60 s:

| | stock | first commit | both commits |
|---|---|---|---|
| locked, blank saver | 19 of 2841 | 5 of 2501 | 0 of 3030 |
| locked, animated saver | 150 of 2473 | 89 of 2635 | 0 of 2769 |
| unlocked (control) | 76 of 226 | 73 of 213 | 82 of 244 |

Full dom0 screen, locked with the animated saver. Stock: a qube's popup over the lock screen.

![Stock: a qube's popup over the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/frames/1-stock-locked-floaters-hit-00030.png)

Both commits: only the lock screen.

![Both commits: only the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/screens/2-fix-locked-floaters.png)

Run 2, stacking samples:
```
main:        66326 samples in 20.0 s: a qube popup was mapped in 32581, and mapped above the stand-in locker in 32581
main-named:  61632 samples in 20.0 s: a qube popup was mapped in 30068, and mapped above the stand-in locker in 14922
branch:      61482 samples in 20.0 s: a qube popup was mapped in 30235, and mapped above the stand-in locker in 0
main-again:  59990 samples in 20.0 s: a qube popup was mapped in 29408, and mapped above the stand-in locker in 29408
```

Both runs used the PR's original tree. This revision only rewords code comments, and the built qubes-guid has the same `.text` hash.

</details>

Related to QubesOS/qubes-issues#10465

Written with AI assistance: A user reported the bug, and AI agents wrote the patch and this text and ran the tests on Qubes OS 4.3.2 in a virtual machine and on real hardware, with nothing checked by hand.
