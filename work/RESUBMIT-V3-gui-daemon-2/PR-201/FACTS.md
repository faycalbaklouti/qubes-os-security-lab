# Facts: QubesOS/qubes-gui-daemon#201 (revision of 16 Dec 2026)

Title: `Keep qube popups below the xfce4-screensaver lock screen [bug:mid]` (old title said "VM popups").
Kind: bug, mid. No security claim: the tests showed a qube's popup drawn above the locker; they didn't test input.

Two commits, one file (`gui-daemon/xside.c`), 18 insertions, 16 deletions.

## Symptom (visible)

- Popups from a qube can appear above the xfce4-screensaver lock screen on Qubes OS 4.3. The popups are override-redirect windows (menus, tooltips and the like).
- Reported by a user in QubesOS/qubes-issues#10465, where marmarek describes the existing guard as "a hack that tries to moves them below, but that's reactive".

## Cause and change (visible), commit 1

- qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but Qubes OS 4.3 locks the screen with xfce4-screensaver.
- Commit 1 adds `xfce4-screensaver` to the default list and to the `--help` text (the man page is generated from it).

## Cause and change (visible), commit 2

- With the name given, the popup still showed through. A popup that the qube maps again is often already below the locker: an earlier map moved it there, and unmapping doesn't change the stacking order. `restack_windows()` stops its search at the popup itself, finds no screensaver, and `handle_map()` raises the popup above the lock screen.
- Commit 2 searches the whole stack, raises the window only when no screensaver is found, and restacks it before mapping it, so a new popup isn't drawn above the lock screen while the stacking order is queried.

## Relation to the issue (visible, one sentence)

- Notifications sent through the default notification proxy are drawn by dom0 and didn't show through in the test; bubbles drawn inside a qube are covered only when the qube's notification daemon uses override-redirect windows, which xfce4-notifyd doesn't by default. The reporter's setup isn't confirmed, so the PR is related to the issue, not its fix.

## Overlap (visible, one sentence)

- These changes overlap with QubesOS/qubes-gui-daemon#193 (the code around the same `XMapWindow()` call) and #194 (`kscreenlocker_greet` in the same default list).

## Verification (Testing fold)

- Run 1, the real lock screen: Qubes OS 4.3.2 in a KVM virtual machine (Xen 4.19.6; KSM was on at the outer host, the same for every arm), qubes-gui-daemon 4.3.20 with these two commits built as RPMs. A qube maps a 480x160 override-redirect popup every 100 ms for 50 ms; dom0's whole display captured for 60 s per case. Frames with the popup:
  - locked, blank saver (the default): stock 19 of 2841, first commit only 5 of 2501, both commits 0 of 3030
  - locked, animated saver: stock 150 of 2473, first commit only 89 of 2635, both commits 0 of 2769
  - unlocked (control): stock 76 of 226, both commits 82 of 244
- Normal use in run 1 with both commits: unlocked, the popup is still drawn above other windows, including a qube window under it (79 of 246 frames); qube windows and notifications work; locking with a qube window open hides it, and unlocking works.
- Run 2, on `main`, Qubes OS 4.3.2 on real hardware, dom0 RPMs of `main` 4d8c2519, `main` with `--screensaver-name xfce4-screensaver`, this branch, `main` again. A stand-in lock window with xfce4-screensaver's window class on a nested X server; the stacking order sampled for 20 s. Samples with the popup mapped above the stand-in: `main` 32,581 of 32,581 mapped; `main` with the name 14,922 of 30,068; this branch 0 of 30,235; `main` again 29,408 of 29,408.
- Both runs tested the PR's original tree. This revision only rewords a few code comments; the machine code of the built qubes-guid is identical (same `.text` hash).
- The three functions changed in the stacking path are the same in 4.3.20 and `main`.
- Build: each commit builds with `-Werror`, 0 compiler warnings.
- Not tested: xscreensaver (on systems upgraded from R4.2), a GUI domain such as sys-gui, real hardware with the real lock screen (run 1 was nested, run 2 used a stand-in).
- Screenshots (full dom0 screen, locked with the animated saver): stock, a qube's popup over the lock screen: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/frames/1-stock-locked-floaters-hit-00030.png ; both commits, only the lock screen: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/screens/2-fix-locked-floaters.png
- Proof: run 1 https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md ; run 2 PROOF_URL.

## Decisive lines (trace folds)

Run 2, stacking samples (one line per build):
```
main:        66326 samples in 20.0 s: a qube popup was mapped in 32581, and mapped above the stand-in locker in 32581
main-named:  61632 samples in 20.0 s: a qube popup was mapped in 30068, and mapped above the stand-in locker in 14922
branch:      61482 samples in 20.0 s: a qube popup was mapped in 30235, and mapped above the stand-in locker in 0
main-again:  59990 samples in 20.0 s: a qube popup was mapped in 29408, and mapped above the stand-in locker in 29408
```

## References

- Related to QubesOS/qubes-issues#10465
