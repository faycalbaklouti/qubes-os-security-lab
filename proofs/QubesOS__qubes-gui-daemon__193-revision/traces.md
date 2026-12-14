# qubes-gui-daemon#193 revision: run traces

Each fold is a part of `logs/run-final-tree.log`, as printed by `kit/t193f.sh`. Host and directory names were replaced; the qube is called `gui-test`. `rcmain` is the build of `main` (4d8c2519ec70), `rc193` the revision (tree 3988cdb76f59).

A line of the minimized case shows the window's state as the X server reports it: `ovr` is override-redirect, `framed(...)` the window manager's frame, `BAD` a framed window with override-redirect set.

<details><summary>Before: main with xfwm4, minimized case (5 tries) and race (105 tries)</summary>

```text
work area at the start: 0, 0, 1024, 768
   desktop notifications: do-not-disturb on for the screenshots (was 'unset'); waiting 20 s for shown ones to expire
== 2026-12-14T22:28:58Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   xfwm4-4.18.0-4.fc41.x86_64 xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64 python3-xlib-0.33-8.fc41.noarch 
   stock: qubes-gui-daemon-4.3.20-1.fc41 from (none)
   qubes-gui-daemon-4.3.20-1.fc41.x86_64 qubes-audio-daemon-4.3.20-1.fc41.x86_64 qubes-audio-dom0-4.3.20-1.fc41.x86_64 qubes-gui-dom0-4.3.20-1.fc41.x86_64 qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64 
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
qube gui-test: template fedora-44-xfce, no network, domid 2752
qube packages: xterm-411-1.fc44.x86_64 zenity-4.2.2-1.fc44.x86_64 qubes-gui-agent-4.3.21-1.fc44.x86_64 
   0b288f0db1502fd9091a9cbb8e0c85e47ec7d5567d8507bb7f05d3f72e60d5cc  bin/t42_guest_icccm
   182bc753ff35d5a7a2efb253729b63810841a2e5243b173be24ed3c84692d9fc  bin/orclient
   4d1038491d5d536f29fecfcddc533bea79a3907dc4e89bc20be6bb9538a7c4ee  m193.py
   a53f33109f2410522cbf74350434677fd4d07cb2f08b3a1dffec7d9994d31b3a  mk193.py
   ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  t42_dom0_measure.py
   8e04a17fd13a34cdff9801813832bc5be4e19606a673de60def3c49d44fb4e09  t193f.sh
   5bb30408f0d17727ea24827798ee4f90babacc2a5dcc7da1307860a186718d24  i3.conf
   rpms/rcmain: 4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d
   rpms/rc193: fix/framed-window-override-redirect dc1fa3627a43cdec9e52c1c854723992aa42e2ac tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288

######## main (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/qubes-guid sha256 45e5d7df5752830d
```

</details>

<details><summary>After: the revision with xfwm4</summary>

```text
######## revision (fix/framed-window-override-redirect dc1fa3627a43cdec9e52c1c854723992aa42e2ac tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288)
-- install rc193
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rc193.fc41.x86_64 
   /usr/bin/qubes-guid sha256 fd674c3825d5c78e
```

</details>

<details><summary>Reverted: main again with xfwm4</summary>

```text
######## main-again (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/qubes-guid sha256 45e5d7df5752830d
   qube GUI agent stopped, test program takes its place
[main-again] screen=1024x768 _NET_WORKAREA=[0, 0, 1024, 768] domid=2752
[main-again] guest: READY_LISTEN
[main-again] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2618755 exe=/usr/bin/qubes-guid sha256=45e5d7df5752830d args=-v -v
  minimized trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=0 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=0 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=1 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=1 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=1 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=2 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=2 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=2 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=3 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=3 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=3 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=4 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=4 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=4 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
[main-again] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
  race delay_us=500 first framed override-redirect window, MSG_CONFIGURE 600x450 at 0,0: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
[main-again] race delay_us=500 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] race delay_us=1000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] race delay_us=2000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] race delay_us=3000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] race delay_us=5000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] race delay_us=10000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 0 of 0 windows that had both
[main-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main-again] SUMMARY race: framed+override-redirect (BAD) 90/105; qubes-guid log lines 'clearing override-redirect': 0
```

</details>

<details><summary>i3 in place of xfwm4: main, the revision, main again (race, 105 tries each), then the official packages are restored</summary>

```text
-- i3 in place of xfwm4
   installed: i3-4.25.1-1.fc41.x86_64 libev-4.33-12.fc41.x86_64 xcb-util-xrm-1.3-14.fc41.x86_64 
   qube GUI agent stopped, test program takes its place
   window manager now: 2619260 i3 -c /var/tmp/run/i3.conf --replace
   i3 version 4.25.1 (2026-02-06) © 2009 Michael Stapelberg and contributors

######## main-i3 (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/qubes-guid sha256 45e5d7df5752830d
[main-i3] screen=1024x768 _NET_WORKAREA=None domid=2752
[main-i3] guest: READY_LISTEN
[main-i3] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2619376 exe=/usr/bin/qubes-guid sha256=45e5d7df5752830d args=-v -v
[main-i3] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
  race delay_us=500 first framed override-redirect window, MSG_CONFIGURE 600x450 at 0,0: viewable ovr=1 framed(frame=404x322+200+200 client@frame+-2+-20) client=600x450 root+198+180 wm_state=1 extents=[2, 2, 20, 2] BAD(framed+ovr+mapped) | vis_qube=404x322+200+200 | border_0xcc0000(top=0/808 bottom=0/808 left=0/644 right=0/644) | wm_title_band(404x24@+200+200): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=0)
[main-i3] race delay_us=500 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] race delay_us=1000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] race delay_us=2000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] race delay_us=3000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] race delay_us=5000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] race delay_us=10000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-i3] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 0 of 0 windows that had both
[main-i3] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/0
[main-i3] SUMMARY race: framed+override-redirect (BAD) 90/105; qubes-guid log lines 'clearing override-redirect': 0

######## revision-i3 (fix/framed-window-override-redirect dc1fa3627a43cdec9e52c1c854723992aa42e2ac tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288)
-- install rc193
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rc193.fc41.x86_64 
   /usr/bin/qubes-guid sha256 fd674c3825d5c78e
[revision-i3] screen=1024x768 _NET_WORKAREA=None domid=2752
[revision-i3] guest: READY_LISTEN
[revision-i3] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2619932 exe=/usr/bin/qubes-guid sha256=fd674c3825d5c78e args=-v -v
[revision-i3] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
[revision-i3] race delay_us=500 tries=15: framed+override-redirect(BAD)=0 framed-managed=14 override-redirect-on-root=1 other=0
[revision-i3] race delay_us=1000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision-i3] race delay_us=2000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision-i3] race delay_us=3000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision-i3] race delay_us=5000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision-i3] race delay_us=10000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision-i3] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 78 of 89 windows that had both
[revision-i3] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/0
[revision-i3] SUMMARY race: framed+override-redirect (BAD) 0/105; qubes-guid log lines 'clearing override-redirect': 89

######## main-again-i3 (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
-- install rcmain
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/qubes-guid sha256 45e5d7df5752830d
[main-again-i3] screen=1024x768 _NET_WORKAREA=None domid=2752
[main-again-i3] guest: READY_LISTEN
[main-again-i3] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2627247 exe=/usr/bin/qubes-guid sha256=45e5d7df5752830d args=-v -v
[main-again-i3] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
  race delay_us=500 first framed override-redirect window, MSG_CONFIGURE 600x450 at 0,0: viewable ovr=1 framed(frame=404x322+200+200 client@frame+-2+-20) client=600x450 root+198+180 wm_state=1 extents=[2, 2, 20, 2] BAD(framed+ovr+mapped) | vis_qube=404x322+200+200 | border_0xcc0000(top=0/808 bottom=0/808 left=0/644 right=0/644) | wm_title_band(404x24@+200+200): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=0)
[main-again-i3] race delay_us=500 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] race delay_us=1000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] race delay_us=2000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] race delay_us=3000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] race delay_us=5000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] race delay_us=10000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main-again-i3] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 0 of 0 windows that had both
[main-again-i3] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/0
[main-again-i3] SUMMARY race: framed+override-redirect (BAD) 90/105; qubes-guid log lines 'clearing override-redirect': 0
-- back to xfwm4
   window manager now: 2627619 xfwm4 --replace
-- remove the temporary i3 packages
   desktop notifications: do-not-disturb restored to 'unset'
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
   work area at the end: 0, 0, 1024, 768; window manager: 2627619 xfwm4 --replace
T193F-DONE
```

</details>

<details><summary>Must keep working, with the qube's normal GUI agent: main, then the revision</summary>

```text
   qube GUI agent stopped, test program takes its place
[main] screen=1024x768 _NET_WORKAREA=[0, 0, 1024, 768] domid=2752
[main] guest: READY_LISTEN
[main] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2617022 exe=/usr/bin/qubes-guid sha256=45e5d7df5752830d args=-v -v
  minimized trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=0 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=0 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=1 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=1 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=1 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=2 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=2 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=2 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=3 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=3 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=3 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
  minimized trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=4 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=4 [3-after map/unmap/map(override-redirect)]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped)
  minimized trial=4 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
[main] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
  race delay_us=500 first framed override-redirect window, MSG_CONFIGURE 600x450 at 0,0: viewable ovr=1 framed(frame=408x328+308+220 client@frame+-4+-24) client=600x450 root+304+196 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x328+308+220 | border_0xcc0000(top=0/816 bottom=0/816 left=0/656 right=0/656) | wm_title_band(408x24@+308+220): qube_green=9768+guid_border=0/9792 (99.8% covered, upper_frame_rows_uncovered=0) | area=34.3%_workarea,34.3%_screen
[main] race delay_us=500 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] race delay_us=1000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] race delay_us=2000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] race delay_us=3000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] race delay_us=5000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] race delay_us=10000 tries=15: framed+override-redirect(BAD)=15 framed-managed=0 override-redirect-on-root=0 other=0
[main] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 0 of 0 windows that had both
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 90/105; qubes-guid log lines 'clearing override-redirect': 0
   qube GUI agent active
gui-test: Starting GUI
gui-test: AUDIO process exists. Skipping.
gui-test: Sending monitor layout
   qubes-guid started by qvm-start-daemon, pid 2617450 sha256 45e5d7df5752830d
[main] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193f/main-xterm-managed.png
[main] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
   screenshot /root/e2e/run/shots/193f/main-orclient-menu.png
[main] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[main] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[main] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193f/main-orclient-released.png
[main] orclient quick: reported                                   PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193f/main-orclient-quick.png
[main] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x744 wm_state=1)
   screenshot /root/e2e/run/shots/193f/main-orclient-large.png
[main] tray icon (XEmbed dock request) docks in the panel         FAIL  (dom0 tray owner 0x24000e1; none)
   screenshot /root/e2e/run/shots/193f/main-tray.png
   xfwm4 after --replace: 2617672 xfwm4 --replace
[main] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193f/main-after-xfwm4-replace.png

   qube GUI agent stopped, test program takes its place
[revision] screen=1024x768 _NET_WORKAREA=[0, 0, 1024, 768] domid=2752
[revision] guest: READY_LISTEN
[revision] guest: CONNECTED proto=1.9 screen=1024x768 depth=24 pages=1000 | qubes-guid pid=2617889 exe=/usr/bin/qubes-guid sha256=fd674c3825d5c78e args=-v -v
  minimized trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=0 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=0 [3-after map/unmap/map(override-redirect)]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4]
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+0 client@frame+4+24) client=600x450 root+0+24 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+24 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+0): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=34.3%_workarea,34.3%_screen
  minimized trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=1 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=1 [3-after map/unmap/map(override-redirect)]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4]
  minimized trial=1 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+0 client@frame+4+24) client=600x450 root+0+24 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+24 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+0): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=34.3%_workarea,34.3%_screen
  minimized trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=2 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=2 [3-after map/unmap/map(override-redirect)]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4]
  minimized trial=2 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+0 client@frame+4+24) client=600x450 root+0+24 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+24 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+0): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=34.3%_workarea,34.3%_screen
  minimized trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=3 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=3 [3-after map/unmap/map(override-redirect)]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4]
  minimized trial=3 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+0 client@frame+4+24) client=600x450 root+0+24 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+24 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+0): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=34.3%_workarea,34.3%_screen
  minimized trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+244 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+220): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.3%_workarea,15.3%_screen
  minimized trial=4 [1-minimized, 2-unmapped]: unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4] | unmapped ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=3 extents=[4, 4, 24, 4]
  minimized trial=4 [3-after map/unmap/map(override-redirect)]: viewable ovr=0 framed(frame=408x328+308+220 client@frame+4+24) client=400x300 root+312+244 wm_state=1 extents=[4, 4, 24, 4]
  minimized trial=4 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=0 framed(frame=608x478+-4+0 client@frame+4+24) client=600x450 root+0+24 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+24 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+0): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=34.3%_workarea,34.3%_screen
[revision] race delay_us=0 tries=15: framed+override-redirect(BAD)=0 framed-managed=0 override-redirect-on-root=15 other=0
[revision] race delay_us=500 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] race delay_us=1000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] race delay_us=2000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] race delay_us=3000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] race delay_us=5000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] race delay_us=10000 tries=15: framed+override-redirect(BAD)=0 framed-managed=15 override-redirect-on-root=0 other=0
[revision] SUMMARY log order: flag cleared before the qube's MSG_CONFIGURE to 0,0 was handled: 95 of 95 windows that had both
[revision] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[revision] SUMMARY race: framed+override-redirect (BAD) 0/105; qubes-guid log lines 'clearing override-redirect': 95
   qube GUI agent active
gui-test: Starting GUI
gui-test: AUDIO process exists. Skipping.
gui-test: Sending monitor layout
   qubes-guid started by qvm-start-daemon, pid 2618429 sha256 fd674c3825d5c78e
[revision] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193f/revision-xterm-managed.png
[revision] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
   screenshot /root/e2e/run/shots/193f/revision-orclient-menu.png
[revision] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[revision] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[revision] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193f/revision-orclient-released.png
[revision] orclient quick: reported                                   PASS  (ovr=0 framed viewable 320x200 wm_state=1)
   screenshot /root/e2e/run/shots/193f/revision-orclient-quick.png
[revision] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x744 wm_state=1)
   screenshot /root/e2e/run/shots/193f/revision-orclient-large.png
[revision] tray icon (XEmbed dock request) docks in the panel         FAIL  (dom0 tray owner 0x2400147; none)
   screenshot /root/e2e/run/shots/193f/revision-tray.png
   xfwm4 after --replace: 2618586 xfwm4 --replace
[revision] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193f/revision-after-xfwm4-replace.png
```

</details>

<details><summary>Build and lint: make with -Werror and black, on main and on the revision</summary>

```text
== main 4d8c2519ec70
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.

== revision, tree 3988cdb76f59
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.

== evidence build (earlier run): the check in handle_map() only
$ make all BACKEND_VMM=xen   (Fedora 41 container, qubes-gui-common-devel 4.4.0)
   exit 0; 12 compiler calls with -Werror, 0 warnings
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon
   4 files would be left unchanged.
```

</details>

<details><summary>Must keep working again, with the panel in its normal state: main, then the revision</summary>

```text
   work area at the start: 0, 31, 1024, 737
   desktop notifications: do-not-disturb on for the screenshots (was 'unset'); waiting 20 s for shown ones to expire
== 2026-12-14T22:54:44Z host dom0 boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da Qubes release 4.3.2 (R4.3) dom0 kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6 KSM run=0
   xfwm4-4.18.0-4.fc41.x86_64 xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64 python3-xlib-0.33-8.fc41.noarch 
   stock: qubes-gui-daemon-4.3.20-1.fc41 from (none)
   qubes-gui-daemon-4.3.20-1.fc41.x86_64 qubes-audio-daemon-4.3.20-1.fc41.x86_64 qubes-audio-dom0-4.3.20-1.fc41.x86_64 qubes-gui-dom0-4.3.20-1.fc41.x86_64 qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64 
   /usr/bin/qubes-guid sha256 dbc928611de9af1a
qube gui-test: template fedora-44-xfce, no network, domid 2760
qube packages: xterm-411-1.fc44.x86_64 zenity-4.2.2-1.fc44.x86_64 qubes-gui-agent-4.3.21-1.fc44.x86_64 
   182bc753ff35d5a7a2efb253729b63810841a2e5243b173be24ed3c84692d9fc  bin/orclient
   a53f33109f2410522cbf74350434677fd4d07cb2f08b3a1dffec7d9994d31b3a  mk193.py
   9f92f7f730682d830eb90950af8c354bafa13550e0771986ffa6782c1791cc7c  t193k.sh
   rpms/rcmain: 4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d
   rpms/rc193: fix/framed-window-override-redirect dc1fa3627a43cdec9e52c1c854723992aa42e2ac tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288

######## main (4d8c2519ec7037d4cf7199404505418d343e401d 4d8c2519ec7037d4cf7199404505418d343e401d)
   work area before the list: 0, 31, 1024, 737
-- install rcmain
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rcmain.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rcmain.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rcmain.fc41.x86_64 
   /usr/bin/qubes-guid sha256 45e5d7df5752830d
   qube GUI agent active
gui-test: Starting GUI
gui-test: AUDIO process exists. Skipping.
gui-test: Sending monitor layout
   qubes-guid started by qvm-start-daemon, pid 2634400 sha256 45e5d7df5752830d
[main] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193k/main-xterm-managed.png
[main] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
   screenshot /root/e2e/run/shots/193k/main-orclient-menu.png
[main] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[main] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[main] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193k/main-orclient-released.png
[main] orclient quick: reported                                   PASS  (ovr=1 on-root unmapped 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193k/main-orclient-quick.png
[main] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
   screenshot /root/e2e/run/shots/193k/main-orclient-large.png
[main] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x2200007; ovr=0 framed viewable 22x22 wm_state=None)
   screenshot /root/e2e/run/shots/193k/main-tray.png
   xfwm4 after --replace: 2634499 xfwm4 --replace
[main] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193k/main-after-xfwm4-replace.png
   work area after xfwm4 --replace differed from [0, 31, 1024, 737]; xfce4-panel restarted: [0, 31, 1024, 737]

######## revision (fix/framed-window-override-redirect dc1fa3627a43cdec9e52c1c854723992aa42e2ac tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288)
   work area before the list: 0, 31, 1024, 737
-- install rc193
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rc193.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rc193.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rc193.fc41.x86_64 
   /usr/bin/qubes-guid sha256 fd674c3825d5c78e
   qube GUI agent active
gui-test: Starting GUI
gui-test: AUDIO process exists. Skipping.
gui-test: Sending monitor layout
   qubes-guid started by qvm-start-daemon, pid 2634724 sha256 fd674c3825d5c78e
[revision] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193k/revision-xterm-managed.png
[revision] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
   screenshot /root/e2e/run/shots/193k/revision-orclient-menu.png
[revision] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[revision] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[revision] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193k/revision-orclient-released.png
[revision] orclient quick: reported                                   PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
   screenshot /root/e2e/run/shots/193k/revision-orclient-quick.png
[revision] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
   screenshot /root/e2e/run/shots/193k/revision-orclient-large.png
[revision] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x220000d; ovr=0 framed viewable 22x22 wm_state=None)
   screenshot /root/e2e/run/shots/193k/revision-tray.png
   xfwm4 after --replace: 2634827 xfwm4 --replace
[revision] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
   screenshot /root/e2e/run/shots/193k/revision-after-xfwm4-replace.png
   work area after xfwm4 --replace differed from [0, 31, 1024, 737]; xfce4-panel restarted: [0, 31, 1024, 737]
   desktop notifications: do-not-disturb restored to 'unset'
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
-- throwaway qube removed: yes
   work area at the end: 0, 31, 1024, 737; window manager: 2634827 xfwm4 --replace
T193K-DONE
```

</details>
