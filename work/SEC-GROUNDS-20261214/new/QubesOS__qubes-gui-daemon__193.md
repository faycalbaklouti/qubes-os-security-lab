Prevents a qube from getting `qubes-guid` to set `override_redirect` on a window that the window manager still keeps inside a frame, which let the qube cover its own `[qube-name]` title bar and three colored borders. The title bar and colored borders are drawn in dom0 so the user can tell which qube a window belongs to, and a qube shouldn't be able to draw over them; with them covered, a compromised qube could paint a title bar naming another qube in their place. In the test below on a bare-metal 4.3.2 dom0, the framed window turned override-redirect in 5 of 5 tries with `main` and in none with this branch.

### Change

- In `handle_map()`, keep the window managed (do not apply `override_redirect`) when it is already mapped, has a pending non-override-redirect `MapRequest` (`XNextRequest()`), or is reparented inside a WM frame.
- As defense in depth (can be dropped if a smaller diff is preferred), require `root_win` as parent for `override_redirect` and clear it when a window is reparented into a frame.

### Verification

Bare-metal Qubes OS 4.3.2 dom0 (xfwm4 4.18, KSM off), RPMs built from `main` (`4d8c251`) and from this branch, `qubes-guid` started by `qvm-start-daemon`. A test program in the qube took the place of its GUI agent and asked for override-redirect on its framed window:

| 5 trials per build | `main` | this branch |
|---|---|---|
| framed window turned override-redirect | 5 of 5 | 0 of 5 |
| title bar covered by the qube's pixels (600x450 window) | 70.8% | 0% |

| `main`: the qube's green window covers its title bar and name | this branch: normal frame with the `[qube]` name |
|---|---|
| ![main](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/193-gdmain-t0-C-600x450.png) | ![this branch](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/193-gd193-t0-C-600x450.png) |

With the qube's normal agent and this branch, managed windows and an xterm's override-redirect menu still work. An earlier live run on Qubes OS 4.3.2 with the installed `qubes-gui-daemon` 4.3.20 gave the same 5 of 5 before and 0 of 5 with this patch.

Also tested with real `qubes-guid` (ASan/UBSan and `-O2`) under `Xvfb` with `xfwm4` 4.18 (stock and Qubes-patched) and `awesome`:
- 1 ms map/unmap race: reproduced 15 to 25 of 30 before, 0 of 30 after.
- Minimized window sequence: 5 of 5 before, 0 of 5 after.
- Post-frame sequence: 3 of 3 before, 0 of 3 after.
- Normal managed/override-redirect regression checks: 6 of 6 pass, 0 sanitizer reports.

Not tested: KDE or other window managers on a live system, a GUI domain other than dom0. dom0's other packages were not re-checked against `current` + `security-testing` for the bare-metal run. Affects 4.3.18 and 4.3.20; cherry-picks cleanly onto `release4.3`. Full log and screenshots (full dom0 screen; other test qubes' windows share it): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/README.md

Fixes QubesOS/qubes-issues#11351

Full traces of the live run (verbatim console output; lab host names removed):

<details><summary>Before and after: main 4d8c251 vs this branch (63761e0a), 5 trials each</summary>

```text
# in the qube (root): stop qubes-gui-agent, stub qubes.SetMonitorLayout, run /tmp/t42_guest_icccm (driven over qvm-run)
python3 t42_dom0_measure.py e2e-l2-app $DOMID QVM_START_DAEMON 193-<build> shots/193 5

== 2026-12-12T09:49:39Z qubes-gui-daemon#193 head 63761e0a605a
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
xfwm4-4.18.0-4.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
qube e2e-l2-app domid=674
83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392  /root/e2e/L2/harness/t42_guest_icccm
ed25fd071c13d19ecbe37654a7bd9efb727c1eceeac8a20cf76d0abf9d9bde72  /root/e2e/L2/harness/t42_dom0_measure.py
guest-ready

######## build gdmain
-- install gdmain
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmain.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmain.fc41.x86_64
   sha256 /usr/bin/qubes-guid cb058feca96e4103  /usr/bin/pacat-simple-vchan e124a095a598f34d
[193-gdmain] DISPLAY=:0 screen=1024x768 _NET_WORKAREA=[0, 31, 1024, 737] guid=QVM_START_DAEMON domid=674
[193-gdmain] guest: READY_LISTEN
e2e-l2-app: Starting GUI
e2e-l2-app: AUDIO process exists. Skipping.
e2e-l2-app: Sending monitor layout
e2e-l2-app: Failed to send monitor layout: b''
[193-gdmain] qvm-start-daemon wrote /var/run/qubes/guid-conf.674:
# Auto-generated file, do not edit!
global: {
}
[193-gdmain] guest: CONNECTED proto=1.8 screen=1024x768 depth=24 pages=1000 | active_guid_pid=528990 exe=/usr/bin/qubes-guid sha256=cb058feca96e4103
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=400x300 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=396x300+308+242 | border_0xcc0000(top=792/792 bottom=792/792 left=8/600 right=600/600) | wm_title_band(408x24@+308+235): qube_green=5910+guid_border=822/9792 (68.8% covered, upper_frame_rows_uncovered=7) | area=15.9%_workarea,15.3%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=600x450 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+308+242 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=35.8%_workarea,34.3%_screen
  trial=0 [D-fullscreen]: viewable ovr=1 framed(frame=1024x737+0+31 client@frame+0+24) client=1024x713 root+0+55 wm_state=1 extents=[0, 0, 24, 0] BAD(framed+ovr+mapped) | vis_qube=1024x713+0+55 | border_0xcc0000(top=1632/2048 bottom=2048/2048 left=1426/1426 right=1426/1426) | wm_title_band(1024x24@+0+31): qube_green=0+guid_border=0/24576 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.7%_workarea,92.8%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=600x450 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+308+242 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=35.8%_workarea,34.3%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=600x450 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+308+242 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=35.8%_workarea,34.3%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=600x450 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+308+242 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=35.8%_workarea,34.3%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=1 framed(frame=408x328+308+235 client@frame+-4+7) client=600x450 root+304+242 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+308+242 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=35.8%_workarea,34.3%_screen
[193-gdmain] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(cb058feca96e4103)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/trace-1-before.txt

```text
######## build gd193
-- install gd193
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd193.fc41.x86_64
   sha256 /usr/bin/qubes-guid bbf8b4aa1c87e3f6  /usr/bin/pacat-simple-vchan c9f079a60ed368e4
[193-gd193] DISPLAY=:0 screen=1024x768 _NET_WORKAREA=[0, 31, 1024, 737] guid=QVM_START_DAEMON domid=674
[193-gd193] guest: READY_LISTEN
e2e-l2-app: Starting GUI
e2e-l2-app: AUDIO process exists. Skipping.
e2e-l2-app: Sending monitor layout
e2e-l2-app: Failed to send monitor layout: b''
[193-gd193] qvm-start-daemon wrote /var/run/qubes/guid-conf.674:
# Auto-generated file, do not edit!
global: {
}
[193-gd193] guest: CONNECTED proto=1.8 screen=1024x768 depth=24 pages=1000 | active_guid_pid=532876 exe=/usr/bin/qubes-guid sha256=bbf8b4aa1c87e3f6
  trial=0 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen | xfwm4_title_dominant_rgb=0xff5948(41/820)
  trial=0 [1-minimized->2-unmap]: min=(unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4]) after_unmap=(unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] => STILL_IN_WM_FRAME)
  trial=0 [B-400x300@0,0]: viewable ovr=0 framed(frame=408x328+-4+31 client@frame+4+24) client=400x300 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+0+55 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+-4+31): qube_green=0+guid_border=0/9696 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=0 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=35.8%_workarea,34.3%_screen
  trial=0 [D-fullscreen]: viewable ovr=0 framed(frame=1024x737+0+31 client@frame+0+24) client=1024x713 root+0+55 wm_state=1 extents=[0, 0, 24, 0] | vis_qube=1024x713+0+55 | border_0xcc0000(top=0/2048 bottom=0/2048 left=0/1426 right=0/1426) | wm_title_band(1024x24@+0+31): qube_green=0+guid_border=0/24576 (0.0% covered, upper_frame_rows_uncovered=24) | area=96.7%_workarea,92.8%_screen
  trial=1 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=1 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=35.8%_workarea,34.3%_screen
  trial=2 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=2 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=35.8%_workarea,34.3%_screen
  trial=3 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=3 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=35.8%_workarea,34.3%_screen
  trial=4 [0-normal]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=400x300+312+259 | border_0xcc0000(top=0/800 bottom=0/800 left=0/600 right=0/600) | wm_title_band(408x24@+308+235): qube_green=0+guid_border=0/9792 (0.0% covered, upper_frame_rows_uncovered=24) | area=15.9%_workarea,15.3%_screen
  trial=4 [C-600x450@0,0]: viewable ovr=0 framed(frame=608x478+-4+31 client@frame+4+24) client=600x450 root+0+55 wm_state=1 extents=[4, 4, 24, 4] | vis_qube=600x450+0+55 | border_0xcc0000(top=0/1200 bottom=0/1200 left=0/900 right=0/900) | wm_title_band(608x24@+-4+31): qube_green=0+guid_border=0/14496 (0.0% covered, upper_frame_rows_uncovered=24) | area=35.8%_workarea,34.3%_screen
[193-gd193] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(bbf8b4aa1c87e3f6)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/trace-2-after.txt

</details>

<details><summary>Regression with this branch: normal agent, managed xterm and its override-redirect menu</summary>

```text
== 2026-12-12T11:42:25Z qubes-gui-daemon#193 head 63761e0a605a, regression
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
active
active
-- install gd193
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd193.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd193.fc41.x86_64
   sha256 /usr/bin/qubes-guid bbf8b4aa1c87e3f6  /usr/bin/pacat-simple-vchan c9f079a60ed368e4
guid pid 938945 sha256 bbf8b4aa1c87e3f6
xterm window: _QUBES_VMNAME(STRING) = "e2e-l2-app" WM_NAME(UTF8_STRING) = "L2E-193-regress" 
Window 79692171
  Position: 154,174 (screen: 0)
  Geometry: 439x160
override-redirect windows before the click: 0
/root/e2e/L2/shots/193/193-regress-managed.png (1024, 768) colours 6655 black% 0.3
override-redirect windows with the menu open (id x y w h):
   0x4c0018c 145 221 218 430 e2e-l2-app
/root/e2e/L2/shots/193/193-regress-or-menu.png (1024, 768) colours 6018 black% 1.4
guid alive: yes
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
shut down after the test: e2e-l2-app
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fc0fa85e9c9f56c82ab6ee65e5ff78dd9648e828/proofs/QubesOS__qubes-gui-daemon__193/trace-3-regression.txt

</details>

Written with AI assistance.
