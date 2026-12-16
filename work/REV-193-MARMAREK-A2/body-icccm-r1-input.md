A malicious qube controls every GUI message its agent sends to qubes-guid, and it can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it, with its own pixels. I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 with a program that replaced the qube's GUI agent, without any user action: it minimizes its window, or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered).

qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change for a window the qube has unmapped, but the window manager can still hold that window in a frame: xfwm4 keeps a minimized window in its frame, and if the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

The first commit is unchanged since the last revision. qubes-guid keeps override-redirect unchanged while the window manager holds the window in a frame, or may still handle a MapRequest from qubes-guid, next to the existing check for mapped windows. It then maps the window as a managed window. After XMapWindow() of a window without override-redirect, the map counts as pending until a MapNotify with the serial of that request or a later one arrives.

The second commit moves the MSG_UNMAP handling into handle_unmap(), as requested in review, with no functional change. The third makes handle_unmap() call XWithdrawWindow() instead of XUnmapWindow(). The window manager keeps a minimized window in its frame because qubes-guid only unmaps it, and that changes nothing for a window the window manager has already unmapped. ICCCM 4.1.4 requires the client to follow the unmap with a synthetic UnmapNotify to the root window for exactly this case. XWithdrawWindow() does both, as XIconifyWindow() already does the ICCCM request for minimize. With it xfwm4 withdraws the window: it reparents it to the root window, drops it from the client list and the taskbar, and sets WM_STATE to WithdrawnState. The override-redirect check stays, because a map with override-redirect that arrives before the window manager has processed the withdraw still finds the frame or the pending request.

One change a user can see: a qube that minimizes a window and then unmaps it used to keep its taskbar entry until the next map. Now the entry goes away on the unmap and comes back when the qube maps the window again, as for any X client that withdraws a window.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs from the package spec in a Fedora 41 container for `main`, the PR head before the withdraw and this branch, and ran them in one session on bare-metal Qubes OS 4.3.2 (xfwm4 4.18.0), each installed in dom0 in place of the stock packages. A test program in a throwaway qube took the place of its GUI agent and a script in dom0 read the X state of the window after every step. After the qube minimized a window and then unmapped it, `main` and the PR head kept it in its frame, IconicState, in the client list (5 of 5 each); this branch withdrew it (5 of 5), and the qube's next map gave a managed window (5 of 5). The reproducer of the earlier rounds on this branch: 0 of 5 minimized tries and 0 of 105 race tries ended with an override-redirect window in a frame, and no try on any build did. A window the qube unmaps before xfwm4 handles the MapRequest and maps again with override-redirect 1.5 s later still comes up managed, because xfwm4 maps it on the MapRequest before it sees the synthetic UnmapNotify, so the request stays pending until the next map; that is the fail-safe side of the check from the last revision. Normal use with the qube's own GUI agent passed 13 of 13 checks: terminals and a zenity dialog managed, minimize and restore, menus on the root window, a tray icon docking, the xterm framed again after `xfwm4 --replace`. `make all` with `-Werror` and black are clean on both new commits. Not tested: KDE and window managers other than xfwm4, and an interface qube other than dom0.

Full logs, the test kit and the screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md

Taskbar after the qube unmapped its minimized window, on `main` (the entry stays): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-main-wd-2-after-unmap.png and on this branch (the entry is gone): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-final-wd-2-after-unmap.png

</details>

<details><summary>Window state after the unmap of the minimized window, first try of each build (logs/run-7.log)</summary>

The build tag in front of each line is the section header above it in the log.

```text
[main]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[head]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[final] withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 on-root client=400x300 root+308+235 wm_state=0 extents=[4, 4, 24, 4] in_client_list=no => WITHDRAWN
[final] withdraw trial=0 [3-mapped again by the qube]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] in_client_list=yes => managed
```

</details>

<details><summary>Summary lines (logs/run-7.log)</summary>

```text
[main] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 5, other 0 (of 5)
[head] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 5, other 0 (of 5)
[final] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 5, kept in the frame 0, other 0 (of 5)
[final] SUMMARY withdraw, mapped again by the qube: managed and shown 5 (of 5)
[final] SUMMARY withdraw, unmap and map with override-redirect at once: popup 5, managed 0, BAD 0, other 0 (of 5)
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
```

</details>

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: AI models found the bug by reading the code, wrote the patches, the test programs and this text, built the packages and ran the tests on Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model used for each step.
