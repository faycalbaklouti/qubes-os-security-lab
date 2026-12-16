A malicious qube controls every GUI message its agent sends to qubes-guid. It can draw over the qube name in its own title bar and most of the colored frame drawn by dom0. I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: the qube minimizes its window or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered).

qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps such windows as managed windows. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow(). Unmapping a minimized window has no effect because the window manager has already unmapped it. For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap. XWithdrawWindow() does both. xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState. The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry used to stay until the next map. It now disappears on unmap and returns on the next map.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs from the package spec in a Fedora 41 container for `main`, the PR head before the withdraw and this branch, and ran them in one session on bare-metal Qubes OS 4.3.2 (xfwm4 4.18.0), each installed in dom0 in place of the stock packages. A test program replaced a throwaway qube's GUI agent. A dom0 script read the window's X state after each step. After the qube minimized a window and then unmapped it, `main` and the PR head kept it in its frame, IconicState, in the client list (5 of 5 each); this branch withdrew it (5 of 5), and the qube's next map gave a managed window (5 of 5). No build produced a framed override-redirect window in this run. On this branch the earlier reproducer gave 0 of 5 minimized tries and 0 of 105 race tries. A window the qube unmaps before xfwm4 handles the MapRequest and maps again with override-redirect 1.5 s later still comes up managed, because xfwm4 maps it on the MapRequest before it sees the synthetic UnmapNotify, so the request stays pending until the next map. Normal use with the qube's own GUI agent passed 13 of 13 checks: terminals and a zenity dialog managed, minimize and restore, menus on the root window, a tray icon docking, the xterm framed again after `xfwm4 --replace`. `make all` with `-Werror` and black are clean on both new commits. Not tested: KDE and window managers other than xfwm4, and an interface qube other than dom0.

Full logs, the test kit and the screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/badb581aa31488e28ab8b73bd5e67950aac7ef92/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md

Taskbar after the qube unmapped its minimized window, on `main` (the entry stays): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/badb581aa31488e28ab8b73bd5e67950aac7ef92/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-main-wd-2-after-unmap.png and on this branch (the entry is gone): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/badb581aa31488e28ab8b73bd5e67950aac7ef92/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-final-wd-2-after-unmap.png

</details>

<details><summary>Minimized window after unmap, first try per build (logs/run-7.log)</summary>

Build tags come from the log's section headers.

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
