A malicious qube controls every GUI message its agent sends to qubes-guid. It can cover the qube name in its own title bar and most of dom0's colored frame. I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: the qube minimizes its window or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered).

qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Override-redirect lets the qube move its window over its own frame without involving the window manager.

qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps them as managed windows. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after unmapping to withdraw a window. qubes-guid now sends it with XWithdrawWindow(). The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry now disappears until the next map.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs from the package spec in a Fedora 41 container for `main`, the PR head before the withdraw and this branch, and ran them in one session on bare-metal Qubes OS 4.3.2 (xfwm4 4.18.0), each installed in dom0 in place of the stock packages. A test program replaced a throwaway qube's GUI agent. A dom0 script read the window's X state after each step. After minimize and unmap, `main` and the PR head kept the window framed, in IconicState and in the client list (5/5 each). This branch withdrew it (5/5) and managed it on remap (5/5). No build produced a framed override-redirect window in this run. The earlier reproducer succeeded on `main` in 5/5 minimized and 88/105 race trials (70.8% of the title bar covered), versus 0/5 and 0/105 on this branch. A window the qube unmaps before xfwm4 handles the MapRequest and maps again with override-redirect 1.5 s later still comes up managed, because xfwm4 maps it on the MapRequest before it sees the synthetic UnmapNotify, so the request stays pending until the next map. Normal use with the qube's own GUI agent passed 13 of 13 checks: terminals and a zenity dialog managed, minimize and restore, menus on the root window, a tray icon docking, the xterm framed again after `xfwm4 --replace`. `make all` with `-Werror` and black are clean on both new commits. Not tested: KDE and window managers other than xfwm4, and an interface qube other than dom0.

Full logs, the test kit and the screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md

Taskbar after the qube unmapped its minimized window, on `main` (the entry stays): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-main-wd-2-after-unmap.png and on this branch (the entry is gone): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-final-wd-2-after-unmap.png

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

Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.
