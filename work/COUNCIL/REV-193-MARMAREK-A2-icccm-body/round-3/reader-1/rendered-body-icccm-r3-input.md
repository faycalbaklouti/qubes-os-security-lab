A malicious qube controls every GUI message its agent sends to qubes-guid. It can cover the qube name in its own title bar and most of dom0's colored frame. On Qubes OS 4.3.2's default xfwm4 desktop, the qube did this without user action by minimizing its window or timing its map and unmap messages.

qubes-guid blocks override-redirect changes only on mapped windows. After unmap it accepts them even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Override-redirect lets the qube bypass the window manager and move its window over its frame.

qubes-guid now rejects override-redirect changes on mapped or framed windows and those with a pending map request. It maps these windows as managed. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

To withdraw a window, qubes-guid now uses XWithdrawWindow() to send the synthetic UnmapNotify to the root window after unmapping, as ICCCM 4.1.4 requires. The check remains necessary because an override-redirect map can arrive before withdrawal completes, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry now disappears until the next map.

[collapsed: Testing and verification]

[collapsed: Minimized window after unmap, first try per build (logs/run-7.log)]

[collapsed: Summary lines (logs/run-7.log)]

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.
