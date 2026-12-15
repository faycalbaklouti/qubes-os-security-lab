### Qubes OS release

Qubes OS 4.3.2, `qubes-gui-daemon` 4.3.18 (installed) and 4.3.20 (current-testing), default Xfce (xfwm4 4.18).

### Brief summary

A qube can make `qubes-guid` set override-redirect on one of its windows while xfwm4 still keeps that window in a frame. `qubes-guid` then positions the window itself, relative to the frame, so the window covers the `[qube-name]` text of its title bar and the coloured frame on the left, right and bottom. A band in the qube's colour, 9 pixels high, stays visible at the top.

The title bar and coloured frame are drawn in dom0 so that the user can tell which qube a window belongs to, and a qube shouldn't be able to draw over them. With them covered, a compromised qube could paint a title bar naming another qube in their place. The runs below show the covering itself, not a painted fake, in 5 of 5 tries on a 4.3.2 dom0; `qubes-guid` was started by hand, not through a full attack.

### Steps to reproduce

Needs a test client in place of the qube's GUI agent (root in the qube is enough). Client, dom0 script and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/reproducers/trace42-gui-p401

1. Show a normal 400x300 window and minimize it (xfwm4 keeps it framed).
2. Send `MSG_UNMAP`. `qubes-guid` calls `XUnmapWindow()`, which does nothing for an already unmapped window, so it stays in the frame.
3. In one write send `MSG_MAP` (override_redirect=0), `MSG_UNMAP`, `MSG_MAP` (override_redirect=1).
4. Send `MSG_CONFIGURE` for (0,0), 600x450.

### Expected behavior

A managed window with its full frame and title, or an unframed override-redirect window with the 2-pixel border in the qube's colour.

### Actual behavior

The window is mapped with override_redirect=1 inside the xfwm4 frame and covers the title text and three sides of the frame: 5 of 5 tries each with the 4.3.18 and 4.3.20 binaries on a 4.3.2 dom0, 0 of 5 with the patch. `qubes-guid` was started by hand for the test qube, so this was not an end-to-end attack run. `qvm-features <qube> gui-override-redirect disabled` prevents it. Minimizing is not required: `MSG_MAP` (0), `MSG_UNMAP`, `MSG_CONFIGURE`, `MSG_MAP` (1) sent 1 ms apart reach the same state in 17 to 22 of 30 tries (Xvfb + xfwm4).

### Additional information

PR: QubesOS/qubes-gui-daemon#193

Full dom0 screen, stock qubes-guid 4.3.18: the qube window covers its title text and frame (only a thin red band is left on top).

![Stock qubes-guid 4.3.18: the 600x450 window covers its own title bar and frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run1-stock-v4318-t0-C-600x450.png)

Same step with the patched qubes-guid: the window stays managed, with its `[t42-gui-vm]` title bar and red frame.

![Patched qubes-guid: the same window keeps its title bar and red frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run2-post-v4318-t0-C-600x450.png)

Per-run result lines from the live dom0 run (5 tries each):

```text
[run1-stock-v4318] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
[run2-post-v4318] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4(770320dee8293dc6)
[run3-stock-v4320] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/var/tmp/t42/qubes-guid.rpm-v4320(dbc928611de9af1a)
[run4-post-v4320] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4(ed5197145fdb14cd)
[run5-workaround-qvm-features] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

Full trace (verbatim; only lab host names removed):

<details><summary>Live dom0 :0 on Qubes OS 4.3.2: stock 4.3.18 and 4.3.20, patched builds, and the qvm-features workaround</summary>

```text
=== Trace 42: Live Qubes OS 4.3.2 dom0 :0 stock qubes-guid ICCCM border clipping & title-bar coverage (P4-01) pre-fix vs post-fix & qvm-features workaround ===
Date: 2026-12-08T02:24:00Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
qubes-gui-daemon-4.3.18-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xfwm4-4.18.0-4.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN (0 modified files)
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
770320dee8293dc633e4f0e04b0fb5959fb43aa86ea733f9fb4f1285b940dd62  /var/tmp/t42/qubes-guid.plain-v4318-post-p4
dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04  /var/tmp/t42/qubes-guid.rpm-v4320
ed5197145fdb14cd8a64afd6f50d0b02e43e2f5e9f97c4b5f0dd84b43b4e53b0  /var/tmp/t42/qubes-guid.plain-v4320-post-p4
83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392  /var/tmp/t42/t42_guest_icccm
ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  /var/tmp/t42/t42_dom0_measure.py

=== [1. Start isolated red AppVM t42-gui-vm (fedora-44-xfce, netvm='', label=red)] ===
t42-gui-vm running: domid=255 label=red netvm=
83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392  /tmp/t42_guest_icccm
qubes-gui-agent-4.3.21-1.fc44.x86_64
6.18.64-1.qubes.fc41.x86_64
--- Default auto-generated /var/run/qubes/guid-conf.255 ---
# Auto-generated file, do not edit!

global: {
}

=== [2. PRE-FIX Run 1: Stock installed /usr/bin/qubes-guid (qubes-gui-daemon-4.3.18-1.fc41, current)] ===
[run1-stock-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/usr/bin/qubes-guid domid=255
[run1-stock-v4318] guest: READY_LISTEN
[run1-stock-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2552742 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
[run1-stock-v4318] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)

=== [3. POST-FIX Run 2: Patched qubes-guid.plain-v4318-post-p4 (v4.3.18 + revised P4)] ===
[run2-post-v4318] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 domid=255
[run2-post-v4318] guest: READY_LISTEN
[run2-post-v4318] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2553259 exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4 sha256=770320dee8293dc6
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
[run2-post-v4318] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4318-post-p4(770320dee8293dc6)

=== [4. PRE-FIX Run 3: Official signed qubes-gui-daemon-4.3.20-1.fc41 RPM binary (current-testing / security-testing)] ===
[run3-stock-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.rpm-v4320 domid=255
[run3-stock-v4320] guest: READY_LISTEN
[run3-stock-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554185 exe=/var/tmp/t42/qubes-guid.rpm-v4320 sha256=dbc928611de9af1a
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=400x300 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+436+258 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+436+251): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1280x745+0+55 | border_0xcc0000(top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
[run3-stock-v4320] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/var/tmp/t42/qubes-guid.rpm-v4320(dbc928611de9af1a)

=== [5. POST-FIX Run 4: Patched qubes-guid.plain-v4320-post-p4 (v4.3.20 + revised P4)] ===
[run4-post-v4320] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 domid=255
[run4-post-v4320] guest: READY_LISTEN
[run4-post-v4320] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2554609 exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4 sha256=ed5197145fdb14cd
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(44/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 on-root client=400x300 root+436+251 wm_state=0 extents=[4, 4, 24, 4] => WITHDRAWN_ON_ROOT)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
[run4-post-v4320] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/var/tmp/t42/qubes-guid.plain-v4320-post-p4(ed5197145fdb14cd)

=== [6. WORKAROUND Run 5: Live qvm-features gui-override-redirect=disabled via /usr/bin/qvm-start-daemon & stock /usr/bin/qubes-guid] ===
qvm-features t42-gui-vm gui-override-redirect => disabled
[run5-workaround-qvm-features] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=QVM_START_DAEMON domid=255
[run5-workaround-qvm-features] guest: READY_LISTEN
t42-gui-vm: Starting GUI
t42-gui-vm: AUDIO process exists. Skipping.
t42-gui-vm: Sending monitor layout
t42-gui-vm: Failed to send monitor layout: b''
[run5-workaround-qvm-features] qvm-start-daemon wrote /var/run/qubes/guid-conf.255:
# Auto-generated file, do not edit!

global: {
  override_redirect = "disabled";
}
[run5-workaround-qvm-features] guest: CONNECTED proto=1.8 screen=1280x800 depth=24 pages=1000 | active_guid_pid=2555071 exe=/usr/bin/qubes-guid sha256=9eb7fd934585c149
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen | xfwm4_title_dominant_rgb=0x000000(50/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1280x769+0+31 client@frame+0+24) client=1280x745 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1280x745+0+55 | border_0xcc0000(top=0/2560 bottom=0/2560 left=0/1490 right=0/1490) | wm_title_band(1280x24@+0+31): qube_green=0+guid_border=0/30720 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.9%_workarea,93.1%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+436+251 client@frame+4+24) client=400x300 root+440+275 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+440+275 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+436+251): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=12.2%_workarea,11.7%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=27.4%_workarea,26.4%_screen
[run5-workaround-qvm-features] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)

=== [7. Screenshot archive & temporary VM cleanup / stock integrity check] ===
total 856K
-rw-r--r-- 1 root root 47K Dec  8 02:24 run1-stock-v4318-t0-0-normal.png
-rw-r--r-- 1 root root 44K Dec  8 02:24 run1-stock-v4318-t0-B-400x300.png
-rw-r--r-- 1 root root 44K Dec  8 02:24 run1-stock-v4318-t0-C-600x450.png
-rw-r--r-- 1 root root 19K Dec  8 02:24 run1-stock-v4318-t0-D-fullscreen.png
-rw-r--r-- 1 root root 53K Dec  8 02:25 run2-post-v4318-t0-0-normal.png
-rw-r--r-- 1 root root 61K Dec  8 02:25 run2-post-v4318-t0-B-400x300.png
-rw-r--r-- 1 root root 56K Dec  8 02:25 run2-post-v4318-t0-C-600x450.png
-rw-r--r-- 1 root root 35K Dec  8 02:25 run2-post-v4318-t0-D-fullscreen.png
-rw-r--r-- 1 root root 52K Dec  8 02:26 run3-stock-v4320-t0-0-normal.png
-rw-r--r-- 1 root root 49K Dec  8 02:26 run3-stock-v4320-t0-B-400x300.png
-rw-r--r-- 1 root root 48K Dec  8 02:26 run3-stock-v4320-t0-C-600x450.png
-rw-r--r-- 1 root root 19K Dec  8 02:26 run3-stock-v4320-t0-D-fullscreen.png
-rw-r--r-- 1 root root 47K Dec  8 02:26 run4-post-v4320-t0-0-normal.png
-rw-r--r-- 1 root root 45K Dec  8 02:26 run4-post-v4320-t0-B-400x300.png
-rw-r--r-- 1 root root 40K Dec  8 02:26 run4-post-v4320-t0-C-600x450.png
-rw-r--r-- 1 root root 19K Dec  8 02:26 run4-post-v4320-t0-D-fullscreen.png
-rw-r--r-- 1 root root 48K Dec  8 02:38 run5-workaround-qvm-features-t0-0-normal.png
-rw-r--r-- 1 root root 47K Dec  8 02:38 run5-workaround-qvm-features-t0-B-400x300.png
-rw-r--r-- 1 root root 42K Dec  8 02:38 run5-workaround-qvm-features-t0-C-600x450.png
-rw-r--r-- 1 root root 20K Dec  8 02:38 run5-workaround-qvm-features-t0-D-fullscreen.png
53951769323d5cb1f750f05e73221c892a2cd7d03ed2def3969585d390d0721d  /var/tmp/t42/shots.tar.zst
POST_TEST_RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN
9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e  /usr/bin/qubes-guid
TRACE_42_COMPLETE
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt

</details>

Written with AI assistance.
