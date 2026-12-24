# qubes-gui-daemon: unbounded MSG_CREATE can truncate or abort XQueryTree in restack_windows

`handle_create()` in `qubes-gui-daemon/gui-daemon/xside.c` (`r43:2995-3053`, `r44:3249-3307`) enforces no limit on the number of windows a VM can create. Each `MSG_CREATE` creates a child window of `g->root_win`.

When any qube maps an `override_redirect` window, `restack_windows()` (`r43:3526-3555`, `r44:3790`) calls `XQueryTree(g->display, g->root_win, ..., &children_count)`. In the X11 core protocol, `QueryTree` encodes `nChildren` as a 16-bit `CARD16` (maximum 65,535).

## Isolated X11 reproduction (Xvfb, not yet run through qubes-guid)

Environment:
- `xserver-xorg-xvfb=2:21.1.12-1ubuntu1.9`
- `libx11-6=2:1.8.7-1ubuntu0.1`
- `libxcb1=1.15-1ubuntu2`
- Reference live Qubes OS 4.3.2 versions checked on dom0: `xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64`, `libX11-1.8.11-1.fc41.x86_64`, `libxcb-1.17.0-3.fc41.x86_64`, `qubes-gui-dom0-4.3.18-1.fc41.x86_64`.

Two-client test (attacker client creates 65,540 unmapped children of the root window; victim client calls `XQueryTree(root)`):

```text
CLIENT_A created 65540 unmapped root children
CLIENT_B calling XQueryTree(root)...
CLIENT_B survived: st=1 n=4
CLIENT_B exit_code=0
```

Three-client locker/popup test (baseline vs 65,536 unmapped attacker windows, then victim creates a `xfce4-screensaver` window and a popup and runs the `restack_windows()` scan):

```text
[BASELINE] XQueryTree n=2 cur=1 goal=0 -> RESTACKED_BELOW_LOCKER
[xcb] Extra reply data still left in queue
[xcb] This is most likely caused by a broken X extension library
[xcb] Aborting, sorry about that.
lv: ../../src/xcb_io.c:673: _XReply: Assertion `!xcb_xlib_extra_reply_data_left' failed.
exit_code=134
```

## Untested scope

- Not yet reproduced through a running `qubes-guid` binary and a guest GUI agent sending `MSG_CREATE` on Qubes OS 4.3.2 dom0 (to avoid crashing the shared desktop display).
- Does not establish a privilege escalation beyond `qubes-guid` abort / restack bypass.

Written with AI assistance: Gemini 4 Neon discovered and triaged the lead, Gemini Helium ran the isolated Xvfb test and wrote this proof note, and no human checked it by hand.

