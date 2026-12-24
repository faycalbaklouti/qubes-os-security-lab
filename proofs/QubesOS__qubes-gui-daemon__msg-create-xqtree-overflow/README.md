# X11 XQueryTree child count width check under Xvfb

This note records an isolated test of the 16-bit child count in the X11 core protocol.

## Source location

The inspected file is `gui-daemon/xside.c` in `qubes-gui-daemon`, at commit `04fa479dd3b6`:

- [`handle_create`](https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6/gui-daemon/xside.c#L3249-L3307)
- [`restack_windows`](https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6/gui-daemon/xside.c#L3785-L3815)

## Protocol background

The X11 `XQueryTree` reply encodes `nChildren` as a `CARD16`, with a maximum value of 65,535.

## Test environment

The test ran in an isolated Xvfb instance:

- Xvfb 21.1.12
- libX11 1.8.7
- libxcb 1.15

## Observed result

The test created 65,540 children of the root window.

The two-client test has CLIENT_A create 65,540 unmapped child windows under the root window, after which CLIENT_B calls XQueryTree(root).

The three-client test has client lv run XQueryTree(root) once more than 65,535 root children exist while an override-redirect popup triggers restacking, which hits a libX11 XCB-transport assertion in _XReply.

| Test | Result |
| --- | --- |
| Two-client | `nChildren` wrapped to 4 |
| Three-client | A libX11 XCB-transport assertion (`xcb_io.c:673: _XReply`) caused an exit with code 134 |

Raw stdout:

```text
CLIENT_A created 65540 unmapped root children
CLIENT_B calling XQueryTree(root)...
CLIENT_B survived: st=1 n=4
CLIENT_B exit_code=0
```

```text
[BASELINE] XQueryTree n=2 cur=1 goal=0 -> RESTACKED_BELOW_LOCKER
[xcb] Extra reply data still left in queue
[xcb] This is most likely caused by a broken X extension library
[xcb] Aborting, sorry about that.
lv: ../../src/xcb_io.c:673: _XReply: Assertion `!xcb_xlib_extra_reply_data_left' failed.
exit_code=134
```

## Scope and limits

Live `qubes-guid` and Qubes OS dom0 were not tested. No end-to-end security impact was demonstrated. The results above apply to the standalone Xvfb test in the listed environment.

Written with AI assistance: Gemini 4 Neon noted the source location, Gemini Helium ran the isolated Xvfb test, Claude Sonnet 5.6 rewrote this note, Gemini 4 Carbon reviewed it, and no human checked it by hand.
