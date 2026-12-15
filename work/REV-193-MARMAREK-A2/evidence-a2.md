# REV-193-MARMAREK-A2: verbatim summary lines of runs A2-1 and A2-3 (scrubbed copies in the proof folder)

## Run A2-1: bare-metal Qubes OS 4.3.2, xfwm4

```text
== 2026-12-15T21:43:21Z boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.66-2.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   xfwm4-4.18.0-4.fc41.x86_64 xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64 python3-xlib-0.33-8.fc41.noarch xdotool-3.20211022.1-6.fc41.x86_64 
######## stock (installed qubes-gui-daemon-4.3.20-1.fc41.x86_64)
[stock] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock] SUMMARY race: framed+override-redirect (BAD) 87/105
[stock] SUMMARY reuse after a redundant map: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[stock] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d)
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
[main] SUMMARY reuse after a redundant map: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## final (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8))
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[final] SUMMARY reuse after a redundant map: override-redirect on root 0, framed and managed 5, other 0 (of 5)
[final] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
######## stock-again (stock packages restored after the run)
   rpm -V qubes-gui-daemon: clean
[stock-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock-again] SUMMARY race: framed+override-redirect (BAD) 28/30
   rpm -V qubes-gui-daemon: clean
-- throwaway qube removed: yes
```

## Run A2-3: Qubes OS 4.3.2 in a KVM virtual machine (xfwm4, then i3)

```text
== 2026-12-15T22:17:53Z boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   xfwm4-4.18.0-4.fc41.x86_64 xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64 python3-xlib-0.33-8.fc41.noarch xdotool-3.20211022.1-6.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch 
######## main (main 4d8c2519ec7037d4cf7199404505418d343e401d)
  quick trial=0 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 1/1
[main] SUMMARY race: framed+override-redirect (BAD) 0/0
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
  quick trial=0 [unmap and map with override-redirect at once]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/1
[final] SUMMARY race: framed+override-redirect (BAD) 0/0
[final] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 0, framed and managed 5, other 0 (of 5)
[final] SUMMARY quick, the next remap with override-redirect: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[final] xterm is managed: framed, not override-redirect            FAIL  (not found)
######## main-again (main 4d8c2519ec7037d4cf7199404505418d343e401d), after the revision
  quick trial=0 [unmap and map with override-redirect at once]: unmapped ovr=1 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] | [map, unmap, 1.5 s, map with override-redirect]: viewable ovr=1 on-root client=400x300 root+-4+7 wm_state=0 extents=[4, 4, 24, 4]
[main-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main-again] SUMMARY race: framed+override-redirect (BAD) 30/30
[main-again] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[main-again] SUMMARY quick, the next remap with override-redirect: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
   installed: i3-4.25.1-1.fc41.x86_64 libev-4.33-12.fc41.x86_64 xcb-util-xrm-1.3-14.fc41.x86_64 
######## main-i3 (main 4d8c2519ec7037d4cf7199404505418d343e401d)
[main-i3] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/0
[main-i3] SUMMARY race: framed+override-redirect (BAD) 101/105
######## final-i3 (fix/keep-managed-windows-non-or tree 1310f3d931f58919048412c6a993e728455a8cf7 (commit 756687c8))
[final-i3] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/0
[final-i3] SUMMARY race: framed+override-redirect (BAD) 0/105
   rpm -V qubes-gui-daemon: clean
-- throwaway qube removed: yes
```
