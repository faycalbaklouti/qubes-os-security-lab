A malicious qube can cover the qube name in its own title bar and most of dom0's colored frame. The qube controls every GUI message its agent sends to qubes-guid. This was demonstrated on Qubes OS 4.3.2's default xfwm4 desktop without user action: the qube minimized its window or timed its map and unmap messages.

qubes-guid blocks override-redirect changes only on mapped windows. After unmap it accepts them even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later. Override-redirect lets the qube bypass the window manager and move its window over its frame.

qubes-guid now rejects override-redirect changes on mapped or framed windows and those with a pending map request. It maps these windows as managed. A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one.

To withdraw a window, qubes-guid now uses XWithdrawWindow() to send the synthetic UnmapNotify to the root window after unmapping, as ICCCM 4.1.4 requires. The check remains necessary because an override-redirect map can arrive before withdrawal completes, while the frame or map request still exists.

When a qube unmaps a minimized window, its taskbar entry now disappears until the next map.

<details><summary><strong>Testing and verification</strong></summary>

I built RPMs from the package spec in a Fedora 41 container for `main`, the previous PR head and this branch. I installed each build in dom0 in place of the stock packages and ran them in one session (run 7) on bare-metal Qubes OS 4.3.2 (xfwm4 4.18.0). A test program replaced a throwaway qube's GUI agent. A dom0 script read the window's X state after each step. After minimize and unmap, `main` and the PR head kept the window framed, in IconicState and in the client list (5/5 each). This branch withdrew it (5/5) and managed it on remap (5/5). No build produced a framed override-redirect window in this run.

In run 1, on the same host and boot the day before, the reproducer succeeded on `main` in 5/5 minimized and 88/105 race trials (70.8% of the title bar covered). In run 7 this branch gave 0/5 and 0/105. If the qube unmaps before xfwm4 handles MapRequest, a remap with override-redirect 1.5 s later still yields a managed window. xfwm4 maps it before seeing the synthetic UnmapNotify, so the request stays pending until the next map.

Normal use with the qube's own GUI agent passed 13 of 13 checks: window management for terminals and a zenity dialog, minimization and restoration, root-window menus, tray docking. The xterm was framed again after `xfwm4 --replace`. `make all` with `-Werror` and black are clean on both new commits. Not tested: KDE and window managers other than xfwm4, and an interface qube other than dom0.

Full logs, test kit and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md

Taskbar after the qube unmapped its minimized window, on `main` (the entry stays):

![Taskbar on main after the qube unmapped its minimized window: the entry stays](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-main-wd-2-after-unmap.png)

On this branch (the entry is gone):

![Taskbar on this branch after the qube unmapped its minimized window: the entry is gone](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1229df2587836343fd383a3546045f5b52830c8e/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-final-wd-2-after-unmap.png)

</details>

<details><summary>Minimized window after unmap, first try per build (logs/run-7.log)</summary>

Command, run in dom0 as root with `KIT` set to the kit folder: `$KIT/t193wd.sh`. Build tags come from the log's section headers.

```text
[main]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[head]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[final] withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 on-root client=400x300 root+308+235 wm_state=0 extents=[4, 4, 24, 4] in_client_list=no => WITHDRAWN
[final] withdraw trial=0 [3-mapped again by the qube]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] in_client_list=yes => managed
```

</details>

<details><summary>Summary lines (logs/run-7.log)</summary>

Command, run in dom0 as root with `KIT` set to the kit folder: `$KIT/t193wd.sh`.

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

<details><summary>Reproducer on `main` in run 1 (logs/run-1.log)</summary>

Command, run in dom0 as root with `KIT` set to the kit folder: `$KIT/t193a2.sh`. The results of this branch in run 7 are the last two lines of the summary fold above. The third line is the title-bar measurement of the first minimized try, cut from a longer log line.

```text
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
wm_title_band(408x24@+308+235): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7)
```

</details>

<details><summary>Normal use on this branch, all 13 checks (logs/run-7-must-keep.log)</summary>

Command, run in dom0 as root with `KIT` set to the kit folder: `$KIT/t193wd-mk.sh`.

```text
[final] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[final] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[final] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] orclient released: override-redirect on root               PASS  (ovr=1 on-root viewable 320x200 wm_state=0)
[final] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
[final] orclient grow: loses override-redirect when it grows       PASS  (ovr=0 framed viewable 1024x713 wm_state=1)
[final] orclient demote: maps again as a managed window            PASS  (ovr=0 framed viewable 320x200 wm_state=1)
[final] zenity dialog is managed: framed, not override-redirect    PASS  (ovr=0 framed viewable 300x226 wm_state=1)
[final] xfce4-terminal is managed                                  PASS  (ovr=0 framed viewable 717x305 wm_state=1)
[final] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 2: ovr=1 on-root viewable 10x10 wm_state=None; ovr=1 on-root viewable 209x393 wm_state=None)
[final] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x2200007; ovr=0 framed viewable 22x22 wm_state=None)
[final] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
```

</details>

<details><summary>Build and lint of the two new commits (build/check-icccm.log)</summary>

The build log uses the commit IDs from before the rebase onto the signed PR head. Their trees match b3116024 and b128b31c.

```text
$ podman run --rm -v /srv/build:/w:Z localhost/build-image bash /w/check.sh b267d96e move
== move b267d96ed337800ac0aab3fd4aea232a9a448c43
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
$ podman run --rm -v /srv/build:/w:Z localhost/build-image bash /w/check.sh 6dc76f10 withdraw
== withdraw 6dc76f10b0d0aa27e99cf9ec4fd8e0ffbfc1d0fe
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
```

</details>

Fixes QubesOS/qubes-issues#11351

Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.
