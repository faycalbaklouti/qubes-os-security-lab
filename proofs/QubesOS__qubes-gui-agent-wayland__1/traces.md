Full traces of the live run (bare-metal Qubes OS 4.3.2; verbatim output of `twl2.sh` and `twl1.sh`):

<details><summary>Writer pauses after 500 bytes: base vs this branch</summary>

```
# qube: qubes-compositor --xwayland=false -v info   (base or PR build)
# qube: LD_PRELOAD=l2e_wshim.so L2E_PAUSE_AT=500 GDK_BACKEND=wayland python3 l2e_clip.py srcbig 20000
# dom0: xdotool windowactivate <window>; xdotool key ctrl+shift+c; cmp <(pattern from the qube) /var/run/qubes/qubes-clipboard.bin

######## compositor wlbase, text of 20000 bytes, writer pauses 500 ms after 500 bytes
inactive
   compositor: 1020 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
/root/e2e/L2/shots/wl2/wl2-wlbase-20000-500-source-window.png (1024, 768) colours 2551 black% 0.0
   app: 1 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=20767 sha256=e13a7f1d7e509a8e861dbb29492bf75969d807c184c069d39de0968fbf462043
   expected sha256 from the app:                              
   bytes that are not part of the expected text pattern: 3100; NUL bytes: 650; first difference: /dev/fd/63 /var/run/qubes/qubes-clipboard.bin differ: byte 501, line 15
   writer: l2e_wshim: pipe paused 500 ms after 500 bytes 
   first 16 bytes after byte 500 in the dom0 clipboard:  00 00 00 00 00 00 00 00 30 00 00 00 00 00 00 00
   compositor alive: 1; compositor log tail:
     Started l2e-comp-wlbase.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info.
     00:00:00.000 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.000 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.010 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.212 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.212 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl2/wl2-wlbase-20000-500-after-copy.png (1024, 768) colours 2790 black% 0.0

######## compositor wlpr1, text of 20000 bytes, writer pauses 500 ms after 500 bytes
inactive
   compositor: 1482 /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
/root/e2e/L2/shots/wl2/wl2-wlpr1-20000-500-source-window.png (1024, 768) colours 2976 black% 0.0
   app: 1 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=20000 sha256=4f8568058734ca460d7b3a5f75075f0713af6480d6d5fe7138d0a9b887a9e029
   expected sha256 from the app:                              
   bytes that are not part of the expected text pattern: 2353; NUL bytes: 0; first difference: 
   writer: l2e_wshim: pipe paused 500 ms after 500 bytes 
   first 16 bytes after byte 500 in the dom0 clipboard:  6e 65 2d 30 30 30 30 31 34 0a 6c 32 65 2d 77 61
   compositor alive: 1; compositor log tail:
     Started l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     00:00:00.001 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.002 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.012 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.081 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.081 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl2/wl2-wlpr1-20000-500-after-copy.png (1024, 768) colours 2853 black% 0.0
```

</details>

<details><summary>Writer pauses after 32,756 bytes: base vs this branch</summary>

```
######## compositor wlbase, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
inactive
   compositor: 1920 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
/root/e2e/L2/shots/wl2/wl2-wlbase-40000-32756-source-window.png (1024, 768) colours 2825 black% 0.0
   app: 2 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=20000 sha256=4f8568058734ca460d7b3a5f75075f0713af6480d6d5fe7138d0a9b887a9e029
   expected sha256 from the app:                              
   bytes that are not part of the expected text pattern: 2353; NUL bytes: 0; first difference: cmp: EOF on /var/run/qubes/qubes-clipboard.bin after byte 20000, in line 589
   writer: l2e_wshim: pipe paused 500 ms after 500 bytes l2e_wshim: pipe paused 500 ms after 32756 bytes 
   first 16 bytes after byte 32756 in the dom0 clipboard: 
   compositor alive: 0; compositor log tail:
     #4  0x000079b21d27dd45 __assert_fail (libc.so.6 + 0x11d45)
     #5  0x0000000000401b7d qubes_on_clipboard_data (qubes-compositor + 0x1b7d)
     #6  0x000079b21d6f1812 wl_event_loop_dispatch (libwayland-server.so.0 + 0x6812)
     #7  0x000079b21d6f3975 wl_display_run (libwayland-server.so.0 + 0x8975)
     #8  0x000000000040a27d main (qubes-compositor + 0xa27d)
     #9  0x000079b21d26f681 __libc_start_call_main (libc.so.6 + 0x3681)
     #10 0x000079b21d26f798 __libc_start_main@@GLIBC_2.34 (libc.so.6 + 0x3798)
     #11 0x000000000040a6d5 _start (qubes-compositor + 0xa6d5)
     ELF object binary architecture: AMD x86-64
     
     l2e-comp-wlbase.service: Main process exited, code=dumped, status=6/ABRT
     l2e-comp-wlbase.service: Failed with result 'core-dump'.
/root/e2e/L2/shots/wl2/wl2-wlbase-40000-32756-after-copy.png (1024, 768) colours 2038 black% 0.0

######## compositor wlpr1, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
inactive
   compositor: 2367 /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
/root/e2e/L2/shots/wl2/wl2-wlpr1-40000-32756-source-window.png (1024, 768) colours 2849 black% 0.0
   app: 2 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=40000 sha256=45baf52d0c56845763edf00dab543e3b32951ed6c5a0ab0320121b991a633377
   expected sha256 from the app:                              
   bytes that are not part of the expected text pattern: 4706; NUL bytes: 0; first difference: 
   writer: l2e_wshim: pipe paused 500 ms after 500 bytes l2e_wshim: pipe paused 500 ms after 32756 bytes 
   first 16 bytes after byte 32756 in the dom0 clipboard:  69 70 62 6f 61 72 64 2d 6c 69 6e 65 2d 30 30 30
   compositor alive: 1; compositor log tail:
     00:00:09.081 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.081 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
     Stopping l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info...
     00:00:31.637 [ERROR] [../cbits/main.c:299] Terminating due to signal SIGTERM
     Stopped l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     Started l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     00:00:00.001 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.001 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.006 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.013 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.044 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.044 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl2/wl2-wlpr1-40000-32756-after-copy.png (1024, 768) colours 3005 black% 0.0
```

</details>

<details><summary>Regression: normal writer, 30000 and 60000 bytes</summary>

```
######## compositor wlbase, text of 30000 bytes
inactive
   compositor: 926 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext 30000 bytes sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 79692168
/root/e2e/L2/shots/wl1/wl1-wlbase-30000-source-window.png (1024, 768) colours 5870 black% 0.0
   app: 1 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=30000 sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
   expected sha256 from the app:                              c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
   bytes that are not part of the expected text pattern: 3530; NUL bytes: 0; first difference: 
   compositor alive: 1; compositor log tail:
     Started l2e-comp-wlbase.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info.
     00:00:00.001 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.001 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.006 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.011 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.171 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.171 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl1/wl1-wlbase-30000-after-copy.png (1024, 768) colours 5768 black% 0.0

######## compositor wlpr1, text of 30000 bytes
inactive
   compositor: 1349 /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext 30000 bytes sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 79692168
/root/e2e/L2/shots/wl1/wl1-wlpr1-30000-source-window.png (1024, 768) colours 6238 black% 0.0
   app: 1 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=30000 sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
   expected sha256 from the app:                              c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
   bytes that are not part of the expected text pattern: 3530; NUL bytes: 0; first difference: 
   compositor alive: 1; compositor log tail:
     Started l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     00:00:00.001 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.001 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.013 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.019 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.019 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl1/wl1-wlpr1-30000-after-copy.png (1024, 768) colours 5733 black% 0.0

######## compositor wlbase, text of 60000 bytes
inactive
   compositor: 1752 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext 30000 bytes sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
SRC bigtext set again on focus-in
SRC bigtext 60000 bytes sha256=61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 79692168
/root/e2e/L2/shots/wl1/wl1-wlbase-60000-source-window.png (1024, 768) colours 5456 black% 0.0
   app: 2 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=60000 sha256=61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
   expected sha256 from the app:                              c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
   bytes that are not part of the expected text pattern: 7059; NUL bytes: 0; first difference: 
   compositor alive: 1; compositor log tail:
     00:00:09.171 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.171 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
     00:00:31.229 [ERROR] [../cbits/main.c:299] Terminating due to signal SIGTERM
     Stopping l2e-comp-wlbase.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info...
     Stopped l2e-comp-wlbase.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info.
     Started l2e-comp-wlbase.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info.
     00:00:00.001 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.001 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.015 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.059 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.060 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl1/wl1-wlbase-60000-after-copy.png (1024, 768) colours 5679 black% 0.0

######## compositor wlpr1, text of 60000 bytes
inactive
   compositor: 2153 /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext 30000 bytes sha256=c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
SRC bigtext set again on focus-in
SRC bigtext 60000 bytes sha256=61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 79692168
/root/e2e/L2/shots/wl1/wl1-wlpr1-60000-source-window.png (1024, 768) colours 6352 black% 0.0
   app: 2 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-l2-wl size=60000 sha256=61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
   expected sha256 from the app:                              c0c32249eb88782878911d2ef70e42086ac26a23aef6d6446935623faeee20cc
61e27219b3bb1c92262bf4e543ae1c27d0ab2e5e2588f04afc1b38e31cb1406b
   bytes that are not part of the expected text pattern: 7059; NUL bytes: 0; first difference: 
   compositor alive: 1; compositor log tail:
     00:00:09.019 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.019 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
     Stopping l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info...
     00:00:31.219 [ERROR] [../cbits/main.c:299] Terminating due to signal SIGTERM
     Stopped l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     Started l2e-comp-wlpr1.service - [systemd-run] /home/user/wl/wlpr1/qubes-compositor --xwayland=false -v info.
     00:00:00.000 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.000 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.010 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:08.929 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:08.929 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
/root/e2e/L2/shots/wl1/wl1-wlpr1-60000-after-copy.png (1024, 768) colours 5738 black% 0.0

######## restore the qube's X11 GUI agent
active
e2e-l2-wl shut down
```

</details>
