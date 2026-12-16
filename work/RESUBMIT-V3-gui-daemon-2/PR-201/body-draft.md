On Qubes OS 4.3, a qube's popups can be drawn above the xfce4-screensaver lock screen. Popups here means menus, tooltips and other override-redirect windows.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list. It also adds it to the `--help` text, which the man page is generated from.

With the name in the list, popups still showed through. A popup that the qube maps again is often already below the locker, because an earlier map moved it there and unmapping doesn't change the stacking order. `restack_windows()` stops its search when it reaches the popup itself, so it finds no screensaver. `handle_map()` then raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It also restacks the popup before mapping it, so a new popup isn't drawn above the lock screen while the stacking order is being queried.

This is related to QubesOS/qubes-issues#10465, but I can't confirm it fixes the reporter's case. The default notification proxy has dom0 draw the notifications, and those didn't show through in my test. Bubbles drawn inside a qube are covered only if the qube's notification daemon uses override-redirect windows, and xfce4-notifyd doesn't by default.

This overlaps with #193, which changes the code around the same `XMapWindow()` call. It also overlaps with #194, which adds `kscreenlocker_greet` to the same default list.

<details><summary><strong>Testing and verification</strong></summary>

I tested the real lock screen on Qubes OS 4.3.2 in a KVM virtual machine. It ran qubes-gui-daemon 4.3.20 with these commits, and a qube mapped a popup every 100 ms. With the default blank saver, the popup appeared in 19 of 2841 frames of dom0's screen with the stock package, in 5 of 2501 with the first commit only, and in 0 of 3030 with both commits. On real hardware I put a stand-in window with xfce4-screensaver's window class in place of the lock screen. The popup was stacked above it in every sample on `main`, in about half with `--screensaver-name xfce4-screensaver`, and in none on this branch. With the screen unlocked, popups still appear above other windows, qube windows and notifications work, and locking and unlocking work. I didn't test xscreensaver, a GUI domain such as sys-gui, or the real lock screen on real hardware. Proof: [run 1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md), [run 2](PROOF_URL).

</details>

<details><summary>Frame counts and stacking samples</summary>

Run 1, frames with the popup over 60 s:

| | stock | first commit | both commits |
|---|---|---|---|
| locked, blank saver | 19 of 2841 | 5 of 2501 | 0 of 3030 |
| locked, animated saver | 150 of 2473 | 89 of 2635 | 0 of 2769 |
| unlocked (control) | 76 of 226 | | 82 of 244 |

Screenshots with the animated saver: [stock](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/frames/1-stock-locked-floaters-hit-00030.png), [both commits](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/screens/2-fix-locked-floaters.png).

Run 2, stacking samples:
```
main:        66326 samples in 20.0 s: a qube popup was mapped in 32581, and mapped above the stand-in locker in 32581
main-named:  61632 samples in 20.0 s: a qube popup was mapped in 30068, and mapped above the stand-in locker in 14922
branch:      61482 samples in 20.0 s: a qube popup was mapped in 30235, and mapped above the stand-in locker in 0
main-again:  59990 samples in 20.0 s: a qube popup was mapped in 29408, and mapped above the stand-in locker in 29408
```

Both runs used the PR's original tree. This revision only rewords code comments, and the built qubes-guid has the same `.text` hash.

</details>
