A malicious qube controls every GUI message its agent sends to qubes-guid. It can draw over the qube name in its own title bar and most of the colored frame drawn by dom0. On the default xfwm4 desktop of Qubes OS 4.3.2, the qube needs no user action: it minimizes its window or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered).

qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

 qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps such windows as managed windows. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow(). Unmapping a minimized window has no effect because the window manager has already unmapped it. For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap. XWithdrawWindow() does both. xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState. The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry used to stay until the next map. It now disappears on unmap and returns on the next map.

[collapsed: Testing and verification]

[collapsed: Minimized window after unmap, first try per build (logs/run-7.log)]

[collapsed: Summary lines (logs/run-7.log)]

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patches, the test programs and this text, built the packages and ran the tests on Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model used for each step.
