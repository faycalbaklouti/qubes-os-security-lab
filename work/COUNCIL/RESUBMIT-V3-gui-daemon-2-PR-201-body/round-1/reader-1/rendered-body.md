On Qubes OS 4.3, a qube's override-redirect windows, such as menus and tooltips, can appear above the xfce4-screensaver lock screen.

qubes-guid keeps qube popups below a dom0 override-redirect window whose WM_CLASS name is in its screensaver list. The default list has only `xscreensaver`, but 4.3 locks the screen with xfce4-screensaver. The first commit adds `xfce4-screensaver` to the default list and the `--help` text used to generate the man page.

 A remapped popup is often already below the locker because unmapping preserves its previous stacking order. `restack_windows()` stops at the popup and misses the screensaver above it, so `handle_map()` raises the popup above the lock screen. The second commit searches the whole stack and raises the popup only when it finds no screensaver. It restacks the popup before mapping it so a new popup can't appear above the lock screen during the stacking query.

I can't confirm this fixes the reporter's case in QubesOS/qubes-issues#10465. Notifications drawn by dom0 through the default proxy didn't show through in my test. In-qube notifications are covered only if the daemon uses override-redirect windows. xfce4-notifyd doesn't by default.

This overlaps with #193 around the same `XMapWindow()` call and with #194, which adds `kscreenlocker_greet` to the same default list.

[collapsed: Testing and verification]

[collapsed: Frame counts and stacking samples]

Related to QubesOS/qubes-issues#10465

Written with AI assistance: A user reported the bug, and AI agents wrote the patch and this text and ran the tests on Qubes OS 4.3.2 in a virtual machine and on real hardware, with nothing checked by hand.
