A qube's override-redirect windows, such as menus, can appear above the xfce4-screensaver lock screen on Qubes OS 4.3.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list and to `--help`, the source for the man page.

 A remapped popup is often already below the locker because unmapping preserves the stacking order. `restack_windows()` stops at the popup and misses the screensaver, so `handle_map()` raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It restacks the popup before mapping it so a new popup isn't drawn above the lock screen during the stacking query.

A user reported notifications above the lock screen in QubesOS/qubes-issues#10465. This fix covers qube popups and doesn't fix that issue. #194 (still open) adds `kscreenlocker_greet` to the same default list.

[collapsed: Testing and verification]

[collapsed: Stacking samples and frames, blank lock screen]

Related to QubesOS/qubes-issues#10465

Written with AI assistance: AI agents wrote the patch and this text and ran the tests, with nothing checked by hand (patch and rebase by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, text by Claude Opus 5.5 and cut by GPT 6.3 Astra).
