On Qubes OS 4.3, menus, tooltips and other popups that a qube maps can show up on top of the lock screen. qubes-guid keeps such windows below a screen locker, but its guard misses xfce4-screensaver, the R4.3 default, in two ways.

The default screensaver list has only `xscreensaver`; the first commit adds `xfce4-screensaver`. The guard also looks for the locker only below the qube's window, so a popup mapped again after being moved below the locker is raised above it; the second commit searches the whole stack and places the window before mapping it.

Tested on Qubes OS 4.3.2: a qube mapped a popup every 100 ms while dom0's display was captured for 60 s, locked with the animated saver from the report:

| qubes-gui-daemon | frames with the popup over the lock screen |
|---|---|
| stock 4.3.20-1 | 150 of 2473 |
| first commit only | 89 of 2635 |
| both commits | 0 of 2769 |

![Stock R4.3: a qube's popup drawn over the lock screen](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/frames/1-stock-locked-floaters-hit-00030.png)

Unlocked, popups still show above other windows, and unlocking works as before. Notifications drawn by dom0 didn't show through even on stock, so this is only related to QubesOS/qubes-issues#10465. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md

Both commits cherry-pick cleanly onto release4.3; #193 and #194 touch the same lines.

<details><summary>Before: stock qubes-gui-daemon 4.3.20-1</summary>

Restart the qube so qvm-start-daemon starts qubes-guid, start the popup loop in the qube, capture the unlocked desktop, lock with `xflock4`, capture 60 s (blank saver), unlock, switch to the animated "Floaters" saver, capture 60 s again.

```
=== Environment (2026-12-13T03:07:01Z)
L0 host <lab host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM run=1: nested lab, KSM on at L0
dom0
dom0 boot_id ef04b7d3-8175-4dc6-b94c-2c7c6f07a0c6
6.18.64-1.qubes.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
qubes-release-4.3-6.fc41.noarch
qubes-gui-daemon-4.3.20-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64
qubes-audio-daemon-4.3.20-1.fc41.x86_64
qubes-audio-dom0-4.3.20-1.fc41.x86_64
qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
xfce4-screensaver-4.18.4-5.fc41.x86_64
xfwm4-4.18.0-4.fc41.x86_64
xfwm4 compositing: true
fedora-44-xfce
qubes-gui-agent-4.3.21-1.fc44.x86_64


=== 1. Stock qubes-gui-daemon 4.3.20-1 (R4.3 security-testing), rpm -V clean (2026-12-13T03:07:02Z)
rpm -V: clean
 --screensaver-name	screensaver window name, can be repeated, default: xscreensaver
03:07:48 qube e2e-if9-pop restarted
34387 /usr/bin/qubes-guid -N e2e-if9-pop -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.12 -d 12
qubes-guid processes started with --screensaver-name: 0
03:07:57 in the qube: a 480x160 override-redirect popup mapped every 100 ms, shown for 50 ms
-- unlocked desktop (control: the popup must be seen)
1-stock-unlocked: 226 frames in 6.0 s (37.6 fps), 76 frames show the magenta VM popup (max 71800 px)
screensaver theme: default (blank screen)
The screensaver is active
override-redirect windows while locked (bottom to top):
  69 0x0460018d 480x160+400+320 InputOutput depth=24 res_name=e2e-if9-pop:vm-popup.py res_class=e2e-if9-pop:Vm-popup.py
  70 0x02800184 1280x800+0+0 InputOutput depth=24 res_name=xfce4-screensaver res_class=Xfce4-screensaver
(71 top-level windows; index 0 is the bottom of the stack)
2026-12-13T03:08:39Z full-screen capture: screens/1-stock-locked-blank.png
1-stock-locked-blank: 2841 frames in 60.0 s (47.3 fps), 19 frames show the magenta VM popup (max 71800 px)
2026-12-13T03:09:39Z keys: shift
2026-12-13T03:09:41Z typed the user's password and Enter
The screensaver is inactive
screensaver theme: mode 2, screensavers-xfce-floaters (animated)
The screensaver is active
2026-12-13T03:09:52Z full-screen capture: screens/1-stock-locked-floaters.png
1-stock-locked-floaters: 2473 frames in 60.0 s (41.2 fps), 150 frames show the magenta VM popup (max 71800 px)
2026-12-13T03:10:52Z keys: shift
2026-12-13T03:10:54Z typed the user's password and Enter
The screensaver is inactive
screensaver theme: default (blank screen)
03:10:59 popup loop stopped
```

</details>

<details><summary>After: qubes-gui-daemon 4.3.20 with the two commits</summary>

Same steps after installing the build.

```
=== 2. qubes-gui-daemon 4.3.20 with the fix (5f7e121 + 726c8f8, cherry-picks of the two PR commits) (2026-12-13T03:10:59Z)
qubes-gui-daemon-4.3.20-1.2.if9fix2.fc41.x86_64
qubes-gui-dom0-4.3.20-1.2.if9fix2.fc41.x86_64
qubes-audio-daemon-4.3.20-1.2.if9fix2.fc41.x86_64
qubes-audio-dom0-4.3.20-1.2.if9fix2.fc41.x86_64
qubes-gui-daemon-selinux-4.3.20-1.2.if9fix2.fc41.x86_64
 --screensaver-name	screensaver window name, can be repeated, default: xscreensaver, xfce4-screensaver
03:11:46 qube e2e-if9-pop restarted
35350 /usr/bin/qubes-guid -N e2e-if9-pop -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.13 -d 13
qubes-guid processes started with --screensaver-name: 0
03:11:55 in the qube: a 480x160 override-redirect popup mapped every 100 ms, shown for 50 ms
-- unlocked desktop (control: the popup must be seen)
2-fix-unlocked: 244 frames in 6.0 s (40.6 fps), 82 frames show the magenta VM popup (max 71800 px)
screensaver theme: default (blank screen)
The screensaver is active
override-redirect windows while locked (bottom to top):
  68 0x0280000c 7680x4320+0+0 InputOutput depth=24 res_name=xfce4-screensaver res_class=Xfce4-screensaver
  69 0x028001ae 1280x800+0+0 InputOutput depth=24 res_name=xfce4-screensaver res_class=Xfce4-screensaver
(70 top-level windows; index 0 is the bottom of the stack)
2026-12-13T03:12:07Z full-screen capture: screens/2-fix-locked-blank.png
2-fix-locked-blank: 3030 frames in 60.0 s (50.5 fps), 0 frames show the magenta VM popup (max 0 px)
2026-12-13T03:13:07Z keys: shift
2026-12-13T03:13:10Z typed the user's password and Enter
The screensaver is inactive
screensaver theme: mode 2, screensavers-xfce-floaters (animated)
The screensaver is active
2026-12-13T03:13:20Z full-screen capture: screens/2-fix-locked-floaters.png
2-fix-locked-floaters: 2769 frames in 60.0 s (46.1 fps), 0 frames show the magenta VM popup (max 0 px)
2026-12-13T03:14:20Z keys: shift
2026-12-13T03:14:23Z typed the user's password and Enter
The screensaver is inactive
screensaver theme: default (blank screen)
03:14:28 popup loop stopped
```

</details>

<details><summary>Regression: qube window, notification, locking with a window open, popup above a normal window, restore</summary>

Unlocked, the popup must still be drawn above other windows (here a qube terminal placed under it). The last result line repeats the fix run's summary; the script prints it again after restoring the stock packages.

```
=== 3. Regression checks on the fix build (2026-12-13T03:14:28Z)
terminal and notification started
2026-12-13T03:14:43Z full-screen capture: screens/3-fix-window-and-notification.png
The screensaver is active
2026-12-13T03:14:49Z full-screen capture: screens/3-fix-locked-with-window.png
2026-12-13T03:14:49Z keys: shift
2026-12-13T03:14:51Z typed the user's password and Enter
The screensaver is inactive
terminal closed


=== 4. Restore the stock packages (2026-12-13T03:14:56Z)
qubes-gui-daemon-4.3.20-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64
qubes-audio-daemon-4.3.20-1.fc41.x86_64
qubes-audio-dom0-4.3.20-1.fc41.x86_64
qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
rpm -V: clean
 --screensaver-name	screensaver window name, can be repeated, default: xscreensaver
03:15:43 qube e2e-if9-pop restarted
36558 /usr/bin/qubes-guid -N e2e-if9-pop -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.14 -d 14
qubes-guid processes started with --screensaver-name: 0


== 2026-12-13T03:17:15Z L0 <lab host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330 KSM run=1 (nested lab, KSM on at L0)
qubes-gui-daemon-4.3.20-1.2.if9fix2.fc41.x86_64
 --screensaver-name	screensaver window name, can be repeated, default: xscreensaver, xfce4-screensaver
03:18:06 qube restarted
terminal under the popup position, popup loop started
5-fix-unlocked-over-window: 246 frames in 6.0 s (41.0 fps), 79 frames show the magenta VM popup (max 71800 px)
  15 0x00a00032 5x5+-1000+-1000 InputOutput depth=24 res_name=xfwm4 res_class=Xfwm4
  35 0x02800002 10x10+-100+-100 InputOnly depth=0 res_name=- res_class=-
  71 0x04600197 480x160+400+320 InputOutput depth=24 res_name=e2e-if9-pop:vm-popup.py res_class=e2e-if9-pop:Vm-popup.py
(72 top-level windows; index 0 is the bottom of the stack)
2026-12-13T03:18:33Z full-screen capture: screens/5-fix-unlocked-over-window.png
stopped
qubes-gui-daemon-4.3.20-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64
qubes-audio-daemon-4.3.20-1.fc41.x86_64
qubes-audio-dom0-4.3.20-1.fc41.x86_64
qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
rpm -V: clean
03:19:18 qube restarted on stock
5-fix-unlocked-over-window: 246 frames in 6.0 s (41.0 fps), 79 frames show the magenta VM popup (max 71800 px)
UNLOCKED_STACK_DONE 2026-12-13T03:19:18Z
```

</details>

<details><summary>Notifications through the default notification proxy while locked (stock)</summary>

The qube sends a notification every 0.3 s; dom0 xfce4-notifyd shows it on the unlocked desktop; frames while locked are checked for any non-black pixel.

```
== 2026-12-13T02:42:53Z L0 <lab host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330 KSM run=1 (nested lab, KSM on at L0)
dom0 boot_id ef04b7d3-8175-4dc6-b94c-2c7c6f07a0c6
qubes-gui-dom0-4.3.20-1.fc41.x86_64
qubes-notification-daemon-1.1.2-1.fc41.x86_64
xfce4-notifyd-0.9.6-1.fc41.x86_64
active
qubes-notification-agent-1.1.2-1.fc44.x86_64
--- a. VM notifications through the default proxy (shown by dom0 xfce4-notifyd), blank lock screen
notify-send loop started
2026-12-13T02:43:00Z full-screen capture: a-notification-unlocked.png
The screensaver is active
a-notify-locked-blank: 1306 frames in 30.0 s (43.5 fps), 0 frames show non-black pixels (max 0 px)
2026-12-13T02:43:36Z keys: shift
The screensaver is inactive
stopped
```

</details>

Related to QubesOS/qubes-issues#10465

Written with AI assistance.
