### Qubes OS release

R4.3, qubes-gui-agent-wayland `for-review` f1d8c106, dom0 qubes-gui-daemon 4.3.20

### Brief summary

In a qube running the Wayland GUI agent, copying to dom0 with Ctrl+Shift+C can corrupt the text or close all the qube's windows. A slow or busy app can trigger this if its clipboard pipe runs empty just after the compositor grows its buffer. Normal copies of 30,000 and 60,000 bytes arrived intact.

### Steps to reproduce

1. Build `qubes-compositor` from `for-review` (f1d8c106). In a Fedora 44 qube, run it in place of the X11 GUI agent: `qubes-compositor --xwayland=false`
2. In the qube, start an app that owns the clipboard with a 20,000-byte text and pauses 500 ms after the first 500 bytes: `LD_PRELOAD=l2e_wshim.so L2E_PAUSE_AT=500 GDK_BACKEND=wayland python3 l2e_clip.py srcbig 20000`
3. In dom0, focus the window of the app and press Ctrl+Shift+C. Compare `/var/run/qubes/qubes-clipboard.bin` with the text of the app using `cmp`.
4. Repeat with `L2E_PAUSE_AT=32756` and a 40,000-byte text.

The proof page has `l2e_clip.py`, the shim source `l2e_wshim.c` and the comparison script. The shim only makes the pause repeatable.

### Expected behavior

The dom0 clipboard holds exactly the text of the app, and its window stays open.

### Actual behavior

A 20,000-byte copy reaches dom0 as 20,767 bytes: 767 bytes of compositor memory appear after byte 500. With 40,000 bytes, the compositor aborts on an assertion, all windows of the qube close and the dom0 clipboard isn't updated.

### Additional information

Before the non-blocking `read()`, `wl_array_add()` grows the buffer and counts the new space as data. That count stays if the read returns `EAGAIN`: https://github.com/QubesOS/qubes-gui-agent-wayland/blob/f1d8c106146e45b3fee1aeae6f934f1e077a1935/cbits/qubes_clipboard.c#L67-L81

The buffer fills at 500 and 32,756 bytes: 512 and 32,768 minus the 12-byte message header.

Fix: QubesOS/qubes-gui-agent-wayland#1 counts only the bytes actually read. Both copies arrive intact and the window stays open with the fix. I didn't test XWayland apps.

<details><summary>Decisive lines from the run</summary>

```
dom0 Qubes clipboard after Ctrl+Shift+C: source=<qube> size=20767
/dev/fd/63 /var/run/qubes/qubes-clipboard.bin differ: byte 501, line 15
first 16 bytes after byte 500 in the dom0 clipboard:  00 00 00 00 00 00 00 00 30 00 00 00 00 00 00 00

#4  0x000079b21d27dd45 __assert_fail (libc.so.6 + 0x11d45)
l2e-comp-wlbase.service: Failed with result 'core-dump'.
```

</details>

Proof (Qubes OS 4.3.2 on bare metal, both cases before and after the fix, regression check, screenshots): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/README.md

Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.
