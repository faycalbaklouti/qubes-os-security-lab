A malicious qube controls every GUI message its agent sends to qubes-guid. It can cover the qube name in its own title bar and most of dom0's colored frame. On Qubes OS 4.3.2's default xfwm4 desktop, the qube can do this without user action by minimizing its window or timing its map and unmap messages.

qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Override-redirect lets the qube move its window over its own frame without involving the window manager.

qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps them as managed windows. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

The window manager has already unmapped a minimized window, so another unmap does nothing. ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after unmapping to withdraw a window. qubes-guid now sends it with XWithdrawWindow(). The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry now disappears until the next map.

[collapsed: Testing and verification]

[collapsed: Minimized window after unmap, first try per build (logs/run-7.log)]

[collapsed: Summary lines (logs/run-7.log)]

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patches, the test programs and this text, built the packages and ran the tests on Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model used for each step.
