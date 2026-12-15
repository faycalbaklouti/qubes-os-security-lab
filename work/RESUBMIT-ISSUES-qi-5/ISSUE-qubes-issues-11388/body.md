### Qubes OS release

R4.3, qubes-gui-agent-wayland built from `for-review` at `f1d8c106`

### Brief summary

Copying text from a Wayland app can add bytes of compositor memory to the global clipboard, or make the compositor abort and close every window of the qube. I reproduced both by making the app pause partway through the copy with a write shim. The Wayland GUI agent isn't shipped with Qubes OS 4.3.

### Steps to reproduce

1. Build the compositor from `for-review` at `f1d8c106` with meson on Fedora 44. I built it in a Fedora 44 container with [wl-build.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/wl-build.sh).
2. Copy the build into a qube based on `fedora-44-xfce`.
3. In that qube, stop `qubes-gui-agent` and start `qubes-compositor --xwayland=false` in its place as a user service.
4. In dom0, restart the GUI daemon of that qube. [twl2.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/twl2.sh) has the exact commands I used for steps 3 and 4.
5. Put the [test app](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/l2e_clip.py) and the [write shim](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/l2e_wshim.c), built as `~/l2e_wshim.so`, into the home directory of the qube. Start the app so that it offers a 20,000-byte text and pauses for 500 ms after writing 500 bytes of it:

   ```sh
   WAYLAND_DISPLAY=wayland-0 LD_PRELOAD=$HOME/l2e_wshim.so L2E_PAUSE_AT=500 GDK_BACKEND=wayland python3 ~/l2e_clip.py srcbig 20000
   ```

6. Click the app window and press Ctrl+Shift+C.
7. In dom0, run `stat -c %s /var/run/qubes/qubes-clipboard.bin`.

### Expected behavior

`stat` prints `20000`, the size of the text.

### Actual behavior

`stat` prints `20767`. The compositor inserts 767 bytes of its own memory after byte 500 of the text.

With a 40,000-byte text and a pause after 32,756 bytes, the compositor aborts instead, and the app window closes:

```text
#4  0x000079b21d27dd45 __assert_fail (libc.so.6 + 0x11d45)
#5  0x0000000000401b7d qubes_on_clipboard_data (qubes-compositor + 0x1b7d)
```

### Additional information

When its buffer is full, the [clipboard read callback](https://github.com/QubesOS/qubes-gui-agent-wayland/blob/f1d8c106146e45b3fee1aeae6f934f1e077a1935/cbits/qubes_clipboard.c#L53-L131) in the compositor grows the buffer before the next `read()`. It keeps the new size if that read returns `EAGAIN`, so the unwritten space counts as data. After a pause at 32,756 bytes, the counted size passes the message size limit, and the [size check](https://github.com/QubesOS/qubes-gui-agent-wayland/blob/f1d8c106146e45b3fee1aeae6f934f1e077a1935/cbits/qubes_clipboard.c#L65-L66) aborts the compositor.

I'm treating this as a bug, not a security issue. The extra bytes come from the compositor in the source qube, and the test showed no access to another qube's memory.

QubesOS/qubes-gui-agent-wayland#1 fixes the leak and the abort. With the fix, the 20,000- and 40,000-byte texts reached the global clipboard unchanged on Qubes OS 4.3.2 ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/README.md)). Without the shim, 30,000- and 60,000-byte texts copied correctly with and without the fix. I didn't test XWayland apps.

<details><summary>Output of the two base runs on bare-metal Qubes OS 4.3.2 (test record; test qube and service renamed, screenshot directory cut)</summary>

Raw traces: [trace-1-pause500.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/trace-1-pause500.txt), [trace-2-pause32756.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/trace-2-pause32756.txt). Ignore the counter of bytes outside the text pattern: it also counts bytes in correct copies. The script ran the 20,000-byte case of the fixed build between the two base runs, left out here. So in the 40,000-byte run, the clipboard file still holds that 20,000-byte copy, because the compositor aborted. Its writer line also shows the earlier 500-byte pause, because both base runs used the same service.

```text
# qube: qubes-compositor --xwayland=false -v info   (base or PR build)
# qube: LD_PRELOAD=l2e_wshim.so L2E_PAUSE_AT=500 GDK_BACKEND=wayland python3 l2e_clip.py srcbig 20000
# dom0: xdotool windowactivate <window>; xdotool key ctrl+shift+c; cmp <(pattern from the qube) /var/run/qubes/qubes-clipboard.bin

######## compositor wlbase, text of 20000 bytes, writer pauses 500 ms after 500 bytes
inactive
   compositor: 1020 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
wl2-wlbase-20000-500-source-window.png (1024, 768) colours 2551 black% 0.0
   app: 1 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=wl-test size=20767 sha256=e13a7f1d7e509a8e861dbb29492bf75969d807c184c069d39de0968fbf462043
   expected sha256 from the app:                              
   bytes that are not part of the expected text pattern: 3100; NUL bytes: 650; first difference: /dev/fd/63 /var/run/qubes/qubes-clipboard.bin differ: byte 501, line 15
   writer: l2e_wshim: pipe paused 500 ms after 500 bytes 
   first 16 bytes after byte 500 in the dom0 clipboard:  00 00 00 00 00 00 00 00 30 00 00 00 00 00 00 00
   compositor alive: 1; compositor log tail:
     Started compositor-base.service - [systemd-run] /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info.
     00:00:00.000 [INFO] [render/pixman/renderer.c:515] Creating pixman renderer
     00:00:00.000 [INFO] [../cbits/main.c:869] Socket path: wayland-0
     00:00:00.005 [INFO] [../cbits/main.c:949] Running Wayland compositor on WAYLAND_DISPLAY=wayland-0
     00:00:00.010 [INFO] [../cbits/qubes_input.c:559] GUI daemon reconnected, protocol version 1.7
     00:00:09.212 [INFO] [../cbits/qubes_input.c:293] Window 1 has gained keyboard focus
     00:00:09.212 [INFO] [../cbits/qubes_input.c:232] Giving keyboard focus to window 1
wl2-wlbase-20000-500-after-copy.png (1024, 768) colours 2790 black% 0.0

######## compositor wlbase, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
inactive
   compositor: 1920 /home/user/wl/wlbase/qubes-compositor --xwayland=false -v info
wayland-0 wayland-0.lock 
   source app: SRC bigtext set again on focus-in
   dom0 window for the Wayland app: 67109256
wl2-wlbase-40000-32756-source-window.png (1024, 768) colours 2825 black% 0.0
   app: 2 clipboard set(s) after focus-in
   dom0 Qubes clipboard after Ctrl+Shift+C: source=wl-test size=20000 sha256=4f8568058734ca460d7b3a5f75075f0713af6480d6d5fe7138d0a9b887a9e029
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
     
     compositor-base.service: Main process exited, code=dumped, status=6/ABRT
     compositor-base.service: Failed with result 'core-dump'.
wl2-wlbase-40000-32756-after-copy.png (1024, 768) colours 2038 black% 0.0
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Gemini 4 Carbon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, title wording by Gemini 4 Neon.

Written with AI assistance.
