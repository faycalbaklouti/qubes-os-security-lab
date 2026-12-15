Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output; trials 1-4 have the same lines as trial 0):

<details><summary>Before: main 4d8c251 RPM</summary>

```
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

</details>

<details><summary>After: this branch (63761e0a) RPM</summary>

```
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

</details>

<details><summary>Regression: normal agent, managed xterm and its override-redirect menu</summary>

```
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

</details>
