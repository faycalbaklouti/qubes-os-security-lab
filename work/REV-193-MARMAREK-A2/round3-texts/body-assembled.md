A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it, with its own pixels. Security grounds: the qube controls the GUI messages its agent sends, and dom0 draws the frame and title bar to show which qube owns a window. I observed it on Qubes OS 4.3.2 with the default xfwm4 desktop, without any user action.

qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame, or may still frame for a pending map request. Examples are a minimized window in xfwm4, and a window that the qube unmaps before the window manager has handled its MapRequest. Moves of an override-redirect window bypass the window manager, so the window can then move over its own frame.

Keep override-redirect unchanged while the window manager holds the window in a frame or may still handle a pending map request from qubes-guid, as for a mapped window. qubes-guid then maps the window as a managed window. It tracks the pending request by its serial, so that a MapNotify generated before the X server processed that request can't clear it.

Two kinds of remap with override-redirect now give a managed window instead of a popup. The first is a window that the qube withdraws and maps again at once, while the window manager still holds it in its frame. The second is the next remap of a window that the user restored from the taskbar after the qube unmapped it while it was minimized. The qube's own map of that restored window has no effect, so the X server sends no MapNotify and the pending flag stays set until the next map. In both cases the remap after that gives a popup again.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs of `main` and of this branch from the package spec in a Fedora 41 container: `make all` with `-Werror` has no warnings, and black finds nothing to change. The commit here differs from the built one only in its message, and both have tree `1310f3d9`. Each run installed the RPMs in dom0 in place of the stock 4.3.20 packages and put the stock packages back at the end, with `rpm -V` clean. A test program in a throwaway qube took the place of its GUI agent and sent the message sequences, and the X state of the window was read after each try.

| Tries ending with an override-redirect window inside a frame | stock 4.3.20 | `main` | this commit |
|---|---|---|---|
| xfwm4 on bare metal: a minimized window mapped again with override-redirect (5 tries) | 5 | 5 | 0 |
| xfwm4 on bare metal: map, unmap, map with override-redirect, 7 delays (105 tries) | 87 | 88 | 0 |
| i3 4.25.1 in a KVM virtual machine: the same race (105 tries) | not tested | 101 | 0 |

With this commit every race try ends with a managed window, because its first map request still counts as pending. On `main` with xfwm4, the 15 tries without a wait gave a popup. In the virtual machine, `main` installed again after this commit still failed 5 of 5 minimized tries and 30 of 30 races.

The two compatibility cases, 5 tries each with this commit, in the order above. The test window unmapped and mapped again with override-redirect in one write came up managed, and on `main` it stayed unmapped on the root window. A real client doing the same came up managed, and on `main` it was a popup in the one try of each of two runs. After a redundant map (the qube unmaps a minimized window, dom0 restores it, the qube maps it), the next map with override-redirect came up managed, and on `main` it was a popup. In both cases, the test window's next remap with override-redirect, 1.5 s after its unmap, gave a popup on both builds.

Normal use ran in the virtual machine with the qube's own GUI agent and the `qubes-guid` that `qvm-start-daemon` starts (runs 4 and 5). With this commit, an xterm and a zenity dialog were managed, and the xterm minimized and restored into its frame. Override-redirect popups still mapped on the root window: a menu, a GTK context menu, and a window withdrawn and mapped again with override-redirect 1 s later. Windows as large as the screen, or growing to it, lost override-redirect. A popup mapped again as a normal window was managed, a tray icon docked, and after `xfwm4 --replace` the xterm was framed again.

In run 5 every check passed except the large window, which opened only after its check gave up while qrexec calls to the qube timed out. It passed in run 4, which also saw the full 209x393 GTK menu. Run 5 saw only a 10x10 override-redirect window of that menu. In run 4 the popup menu was not found and the zenity dialog was read before it was mapped, and both passed in run 5. On `main`, runs 4 and 5 stopped at the first check because no xterm window appeared, so the baseline for `main` is an earlier run on bare metal, where all 13 checks passed.

Not tested: KDE and other window managers, and an interface qube other than dom0. The commit cherry-picks cleanly onto `release4.3`.

`main`, after the qube asked for override-redirect on its minimized window and asked to move it to 0,0: the green window covers the qube name and most of the frame. A thin strip stays visible at the top of the frame.

![main: the qube's window covers the qube name and most of its frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/main-minimized-then-override-redirect.png)

This commit, same messages: the window stays managed, with its frame and the `[untrusted-test]` title bar.

![this commit: the window keeps its frame and title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/this-commit-minimized-then-override-redirect.png)

Full logs, the test kit and all screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r2/README.md

</details>

<details><summary>Run 1, bare metal, xfwm4: stock, main, this commit, stock again</summary>

```text
# dom0 (bare metal), as root, in the kit folder: bash t193a2.sh
# for each build, with the qube's GUI agent stopped and the test program in its place:
#   python3 m193a2.py test-qube <domid> <build> shots 5 15 0,500,1000,2000,3000,5000,10000 logs/guid-<build>.log 5
# stock again: python3 m193a2.py test-qube <domid> stock-again - 5 15 1000,3000 logs/guid-stock-again.log 0
# the must-keep list did not start in this run (qvm-start-daemon skipped the qube); runs 4 and 5 cover it
== 2026-12-15T21:43:21Z boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.66-2.qubes.fc41.x86_64 xen 4.19.6
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
######## stock (installed qubes-gui-daemon-4.3.20-1.fc41.x86_64)
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
[stock] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
[stock] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock] SUMMARY race: framed+override-redirect (BAD) 87/105
[stock] SUMMARY reuse after a redundant map: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[stock] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
  reuse trial=0 [restored by dom0]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4] | [the same once more]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[main] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
[main] SUMMARY reuse after a redundant map: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## final (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8))
-- install rmfinal
   /usr/bin/qubes-guid sha256 bd68ab18deedcc84
  reuse trial=0 [restored by dom0]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | [the same once more]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[final] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[final] SUMMARY reuse after a redundant map: override-redirect on root 0, framed and managed 5, other 0 (of 5)
[final] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## stock-again (stock packages restored after the run)
-- restore stock packages
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
[stock-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock-again] SUMMARY race: framed+override-redirect (BAD) 28/30
-- restore stock packages
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
```

</details>

<details><summary>Run 3, KVM virtual machine: immediate remap, main again, i3</summary>

```text
# dom0 (KVM virtual machine), as root, in the kit folder: bash t193a2c.sh
# main and this commit, test program: M193_TITLE=test-window python3 m193a2.py untrusted-test <domid> <build> shots-c 1 0 0 logs/guid-c-<build>.log 0 5
#   then the qube's own GUI agent: python3 mk193.py untrusted-test <build> shots-c (on this commit it stopped at the first
#   check: no xterm window in 20 s; runs 4 and 5 repeat the list)
# main again: python3 m193a2.py untrusted-test <domid> main-again - 5 15 1000,3000 logs/guid-c-main-again.log 0 5
# i3: python3 m193a2.py untrusted-test <domid> <build>-i3 - 0 15 0,500,1000,2000,3000,5000,10000 logs/guid-c-<build>-i3.log 0 0
# the quick SUMMARY counts override-redirect windows on the root window, mapped or not; the trial lines show the state
== 2026-12-15T22:17:53Z boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  quick trial=0 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
  quick trial=1 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
  quick trial=2 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
  quick trial=3 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
  quick trial=4 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 1/1
[main] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main] SUMMARY quick, the next remap with override-redirect: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main] xterm is managed: framed, not override-redirect            FAIL  (ovr=0 on-root unmapped 10x17 wm_state=None)
[main] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[main] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[main] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[main] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[main] orclient quick: reported                                   PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[main] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
[main] orclient grow: loses override-redirect when it grows       PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
[main] orclient demote: maps again as a managed window            PASS  (ovr=0 framed viewable 320x200 wm_state=1)
[main] zenity dialog is managed: framed, not override-redirect    PASS  (ovr=0 framed viewable 300x226 wm_state=1)
[main] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 2: ovr=1 on-root viewable 10x10 wm_state=None; ovr=1 on-root viewable 209x393 wm_state=None)
[main] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x1a0000d; ovr=0 framed viewable 22x22 wm_state=None)
[main] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
######## final (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8))
-- install rmfinal
   /usr/bin/qubes-guid sha256 bd68ab18deedcc84
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/1
[final] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 0, framed and managed 5, other 0 (of 5)
[final] SUMMARY quick, the next remap with override-redirect: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[final] xterm is managed: framed, not override-redirect            FAIL  (not found)
######## main-again (main 4d8c2519ec7037d4cf7199404505418d343e401d), after the revision
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
[main-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main-again] SUMMARY race: framed+override-redirect (BAD) 30/30
[main-again] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main-again] SUMMARY quick, the next remap with override-redirect: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
   installed: i3-4.25.1-1.fc41.x86_64 libev-4.33-12.fc41.x86_64 xcb-util-xrm-1.3-14.fc41.x86_64 
   window manager now: 157581 i3 -c /var/tmp/kit/i3.conf --replace
######## main-i3 (main 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
[main-i3] SUMMARY race: framed+override-redirect (BAD) 101/105
######## final-i3 (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8))
-- install rmfinal
   /usr/bin/qubes-guid sha256 bd68ab18deedcc84
[final-i3] SUMMARY race: framed+override-redirect (BAD) 0/105
   window manager now: 159129 xfwm4 --replace
-- restore stock packages
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
```

</details>

<details><summary>Run 4, KVM virtual machine: normal use, main and this commit</summary>

```text
# dom0 (KVM virtual machine), as root, in the kit folder: VM=test-qube bash t193a2d.sh
# for each build: qubes-guid started by qvm-start-daemon, then python3 mk193a2.py test-qube <build> shots-d
== 2026-12-15T22:39:57Z boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d), must-keep list
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
   GUI agent connected: yes (active)
[main] xterm is managed: framed, not override-redirect            FAIL  (not found)
######## final (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8)), must-keep list
-- install rmfinal
   /usr/bin/qubes-guid sha256 bd68ab18deedcc84
   GUI agent connected: yes (active)
[final] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] override-redirect popup (orclient menu) maps on root       FAIL  (not found)
[final] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[final] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[final] orclient quick: reported                                   PASS  (ovr=0 on-root unmapped 320x200 wm_state=0)
[final] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
[final] orclient grow: loses override-redirect when it grows       PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
[final] orclient demote: maps again as a managed window            PASS  (ovr=0 framed viewable 320x200 wm_state=1)
[final] zenity dialog is managed: framed, not override-redirect    FAIL  (ovr=0 on-root unmapped 1x1 wm_state=None)
[final] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 2: ovr=1 on-root viewable 10x10 wm_state=None; ovr=1 on-root viewable 209x393 wm_state=None)
[final] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x1800007; ovr=0 framed viewable 22x22 wm_state=None)
[final] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
-- restore stock packages
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
```

</details>

<details><summary>Run 5, KVM virtual machine: normal use, main and this commit, waiting for each state</summary>

```text
# dom0 (KVM virtual machine), as root, in the kit folder: bash t193a2e.sh
# for each build: qubes-guid started by qvm-start-daemon, then python3 mk193b.py test-qube <build> shots-e
# at the end the qube's shutdown timed out; it was removed right after the run
== 2026-12-15T22:52:23Z boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d), must-keep list
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
   GUI agent connected: yes (active)
   test-terminal: no window after 30 s, starting it once more
   test-terminal: no window after 30 s, starting it once more
[main] xterm is managed: framed, not override-redirect            FAIL  (not found)
######## final (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8)), must-keep list
-- install rmfinal
   /usr/bin/qubes-guid sha256 bd68ab18deedcc84
2026-12-15 22:56:31.777 qrexec-client[175524]: qrexec-client.c:408:main: qrexec connection timeout
   qvm-start-daemon exit 0: test-qube: Starting GUI test-qube: AUDIO process exists. Skipping. test-qube: Sending monitor layout test-qube: Failed to send monitor layout: b'2026-12-15 22:56:43.312 qrexec-client[175630]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout\n2026-12-15 22:56:43.312 qrexec-client[175630]: qrexec-client.c:408:main: qrexec connection timeout\n' 
2026-12-15 22:56:55.673 qrexec-client[175648]: qrexec-client.c:408:main: qrexec connection timeout
   GUI agent connected: yes ()
[final] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[final] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[final] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[final] orclient quick, 5 tries (withdrawn and mapped again with override-redirect at once): managed 5, popup 0, not shown after 15 s 0, other 0
   orclient-large: no window after 20 s, starting it once more
   orclient-large: no window after 20 s, starting it once more
[final] orclient large: loses override-redirect                    FAIL  (not found)
   orclient-grow: no window after 20 s, starting it once more
[final] orclient grow: loses override-redirect when it grows       PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
[final] orclient demote: maps again as a managed window            PASS  (ovr=0 framed viewable 320x200 wm_state=1)
[final] zenity dialog is managed: framed, not override-redirect    PASS  (ovr=0 framed viewable 300x226 wm_state=1)
[final] xfce4-terminal is managed                                  PASS  (ovr=0 framed viewable 717x305 wm_state=1)
[final] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 1: ovr=1 on-root viewable 10x10 wm_state=None)
[final] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x1800068; ovr=0 framed viewable 22x22 wm_state=None)
[final] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
-- restore stock packages
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: NO
```

</details>

<details><summary>Earlier run, bare metal: normal use on main</summary>

```text
# dom0 on another bare-metal host, as root: bash t193m.sh; for main: python3 mk193.py gui-test main shots
== 2026-12-15T14:13:43Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rmmain
   /usr/bin/qubes-guid sha256 69f405941e66641a
[main] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[main] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[main] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[main] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[main] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[main] orclient quick: reported                                   PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[main] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
[main] orclient grow: loses override-redirect when it grows       PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
[main] orclient demote: maps again as a managed window            PASS  (ovr=0 framed viewable 320x200 wm_state=1)
[main] zenity dialog is managed: framed, not override-redirect    PASS  (ovr=0 framed viewable 300x226 wm_state=1)
[main] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 2: ovr=1 on-root viewable 10x10 wm_state=None; ovr=1 on-root viewable 209x393 wm_state=None)
[main] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x220000d; ovr=0 framed viewable 22x22 wm_state=None)
[main] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
```

</details>

<details><summary>Build and lint</summary>

```text
# Fedora 41 container with the build dependencies of the package spec; /w holds the qubes-gui-daemon checkout
# (scripts: build/check.sh, build/rpmb.sh and build/check-rerun.sh in the proof)
# build and lint of main and of this commit (the branch here is the commit before signing, tree 1310f3d9):
$ bash /w/check.sh origin/main main
== main 4d8c2519ec7037d4cf7199404505418d343e401d
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
$ bash /w/check.sh fix/keep-managed-windows-non-or branch
== branch 73b5b928b700776131e9c923fc4279ab9c60d210
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
# the RPMs installed in the test runs (branch final = 756687c8, the same tree as this commit):
$ bash /w/rpmb.sh main rmmain
main 4d8c2519ec7037d4cf7199404505418d343e401d -> qubes-audio-daemon-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-audio-daemon-debuginfo-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-audio-dom0-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-gui-daemon-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-gui-daemon-debuginfo-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-gui-daemon-debugsource-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-gui-daemon-selinux-4.4.0-1.rmmain.fc41.x86_64.rpm qubes-gui-dom0-4.4.0-1.rmmain.fc41.x86_64.rpm 
$ bash /w/rpmb.sh final rmfinal
final 756687c885af1f2cddf41c7b5994ab99475e3730 -> qubes-audio-daemon-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-audio-daemon-debuginfo-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-audio-dom0-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-gui-daemon-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-gui-daemon-debuginfo-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-gui-daemon-debugsource-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-gui-daemon-selinux-4.4.0-1.rmfinal.fc41.x86_64.rpm qubes-gui-dom0-4.4.0-1.rmfinal.fc41.x86_64.rpm 
```

</details>

Fixes QubesOS/qubes-issues#11351

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Opus 5.5 (revised from a first version by Gemini 4 Carbon), review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
