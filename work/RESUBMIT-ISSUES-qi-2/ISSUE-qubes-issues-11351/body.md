### Qubes OS release

R4.3 (`qubes-gui-daemon-4.3.18-1.fc41` installed, `qubes-gui-daemon-4.3.20-1.fc41` from current-testing)

### Brief summary

A malicious qube that controls its GUI agent can cover the qube name and most of the colored frame that dom0 draws around one of its windows. This works with the default GUI settings on the default Xfce desktop. The qube could then draw a title bar that names another qube, but a thin band in its own color stays visible at the top.

I reproduced this on Qubes OS 4.3.2 in 5 of 5 tries with 4.3.18 and with 4.3.20. For that, I started the GUI daemon by hand and replaced the GUI agent with a test program that ran as root in the qube. I didn't draw a fake title bar, and I didn't test an unmodified application behind the stock agent.

### Steps to reproduce

Use an isolated test system and a throwaway qube without network. The [reproducer](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d99ad3fbd31c8735d513987f80ec8c77890721b6/reproducers/trace42-gui-p401) has the test program, the dom0 script and the build steps. Build the program as section 1 of its README says, and run the dom0 script as in section 2. The program replaces the GUI agent and does the following:

1. Shows a normal 400x300 window and minimizes it with a window-flags message. xfwm4 keeps the minimized window in its frame.
2. Sends an unmap message.
3. Sends three messages in one write: map without override-redirect, unmap, and map with override-redirect.
4. Sends two configure messages for position 0,0, the first with size 400x300 and the second with 600x450.

### Expected behavior

The qube name and the colored frame stay visible.

### Actual behavior

The window is override-redirect and still inside the xfwm4 frame. It covers the qube name and the frame on the left, right and bottom. Only a thin band at the top keeps the qube's color.

Full dom0 screen, installed 4.3.18:

| Normal window | After step 4 |
|---|---|
| ![Green test window in its red frame, with the qube name in the title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run1-stock-v4318-t0-0-normal.png) | ![Green window over the title text and three sides of the frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-shots/run1-stock-v4318-t0-C-600x450.png) |

### Additional information

QubesOS/qubes-gui-daemon#193 is the proposed fix. Its test starts the GUI daemon the normal way, through `qvm-start-daemon`, and compares `main` with the fix.

Workaround: `qvm-features <qube> gui-override-redirect disabled`. With this setting, the window stayed managed in 5 of 5 tries. In that run, I set the feature first, and then `qvm-start-daemon` started the installed 4.3.18 daemon.

This is a different bug from [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt). 4.3.20 fixes QSB-128, but this problem remains.

I didn't test other desktops.

<details><summary>Trace: unpatched 4.3.18 and 4.3.20 and the workaround, on the dom0 screen</summary>

Excerpt of the trace linked below: the version lines, then three of its five runs. The other two runs test patched builds. I replaced the name of the test qube with `test-qube`.

```text
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
qubes-gui-daemon-4.3.18-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xfwm4-4.18.0-4.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
[...]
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
[...]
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
[...]
=== [6. WORKAROUND Run 5: Live qvm-features gui-override-redirect=disabled via /usr/bin/qvm-start-daemon & stock /usr/bin/qubes-guid] ===
qvm-features test-qube gui-override-redirect => disabled
[run5-workaround-qvm-features] DISPLAY=:0 screen=1280x800 _NET_WORKAREA=[0, 31, 1280, 769] guid=QVM_START_DAEMON domid=255
[run5-workaround-qvm-features] guest: READY_LISTEN
test-qube: Starting GUI
test-qube: AUDIO process exists. Skipping.
test-qube: Sending monitor layout
test-qube: Failed to send monitor layout: b''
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
```

Full trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2 (model line updated by Claude Opus 5.5).

Written with AI assistance.
