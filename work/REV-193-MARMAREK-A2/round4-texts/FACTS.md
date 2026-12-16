# Facts: QubesOS/qubes-gui-daemon#193, description of the revised pull request

## The pull request and the review

- QubesOS/qubes-gui-daemon#193 is open. It fixes QubesOS/qubes-issues#11351, which the maintainers labelled "security" and "P: major".
- Marek Marczykowski-Górecki, the maintainer, reviewed the earlier version on 15 Dec 2026 with one inline comment on gui-daemon/xside.c: "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"
- The branch now holds one commit that does what he suggested (the diff file has it with its commit message). The earlier version also asked the X server for the window's attributes before deciding; this one asks nothing.
- The new description replaces the earlier one. A separate reply in his review thread answers his question.
- Title: `xside: do not change override-redirect of a managed window [sec:high]`

## What goes wrong, for whom, when

- A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around that window, with its own pixels.
- Measured on `main` in the minimized case: 70.8% of the title bar area covered. The upper 7 pixel rows of the frame stayed uncovered, so a thin strip of the frame stays visible at the top. The sides and the bottom of the frame were covered.
- Drawing a fake title bar that names another qube was not shown.
- It works on the default desktop of Qubes OS 4.3.2 (xfwm4) without any user action: the qube can minimize its own window, or time its map and unmap messages.

## Security grounds

- Attacker: a malicious qube. It controls every GUI message its agent sends to qubes-guid in dom0.
- Boundary: dom0 draws the frame and the title bar around a qube's window so that the user can tell which qube owns it. The qube must not be able to draw over them.
- Precondition: the default xfwm4 desktop. No user action is needed.
- Shown on Qubes OS 4.3.2: a program in a qube that replaced its GUI agent covered the title bar and most of the frame of its own window (on `main`: 5 of 5 minimized tries and 88 of 105 race tries).

## Cause

- qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change for a window that the qube has unmapped, but the window manager can still hold that window in a frame. xfwm4 keeps a minimized window in its frame.
- If the qube unmaps a window before the window manager handles the MapRequest, XUnmapWindow() has no effect, and the window manager can still frame and map the window later.
- Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

## What the change does

- qubes-guid keeps override-redirect unchanged while the window is mapped (as before), while the window manager holds it in a frame (`local_frame_winid`), and while the window manager may still handle a MapRequest from qubes-guid (`map_request_pending`). Such a window is mapped as a managed window.
- The check is in validate_override_redirect(), next to the existing check for mapped windows. The existing rule that turns override-redirect off for a window that gets too big still applies.
- After XMapWindow() of a window without override-redirect, qubes-guid treats the map as pending until a MapNotify arrives with the serial of that request or a later one. An older MapNotify may still be queued, so it compares request serials.
- One commit, 2 files changed, 27 insertions, 5 deletions.

## Behaviour changes (both measured)

- A window that the qube withdraws and maps again with override-redirect at once, while the window manager still holds it in its frame, now comes up as a managed window instead of a popup. With this commit: managed in 5 of 5 tries with the test program, and in 5 of 5 tries with a real X client in the qube under the qube's own GUI agent. On `main`: the test program's window stayed unmapped on the root window (5 of 5), and the real client got a popup (one try in each of two runs).
- After the user restores from the taskbar a window that the qube unmapped while it was minimized, and the qube then maps it, the next remap of that window with override-redirect is managed instead of a popup (5 of 5 with this commit; popup 5 of 5 on `main`; in the test a dom0 script restored the window in place of the user). The qube's map of the restored window has no effect, so the X server sends no MapNotify, and the pending flag stays set until the next map.
- In both cases the remap after that, 1.5 s after the unmap, gives a popup again, with this commit and on `main` (5 of 5 each).

## Testing

- Built as shipped: RPMs of `main` (4d8c2519) and of this commit from the package spec, in a Fedora 41 container. `make all` with `-Werror` gives no warnings, and black finds nothing to change, on `main` and on this commit. The tested build and this commit have the same tree (1310f3d9); they differ only in the commit message.
- Each run installed the RPMs in dom0 in place of the stock 4.3.20 packages and put the stock packages back at the end, with `rpm -V` clean.
- Where: bare-metal Qubes OS 4.3.2 with xfwm4 4.18.0 (run 1), and Qubes OS 4.3.2 in a KVM virtual machine (runs 3 to 5). In run 3, i3 4.25.1 took the place of xfwm4 for the race.
- Method: a test program in a throwaway qube took the place of its GUI agent and sent the message sequences. In dom0, a script read the X state of each window after every try (override-redirect, parent window, map state, position) and took whole-screen screenshots.
- Tries that ended with an override-redirect window inside a frame:

| Case | stock 4.3.20 | `main` | this commit |
|---|---|---|---|
| xfwm4, bare metal: a minimized window mapped again with override-redirect (5 tries) | 5 | 5 | 0 |
| xfwm4, bare metal: map, unmap, then map with override-redirect after 7 different delays (105 tries) | 87 | 88 | 0 |
| i3 4.25.1, virtual machine: the same race (105 tries) | not tested | 101 | 0 |

- With this commit every race try ends with a managed window, because its first map request still counts as pending.
- After this commit, `main` installed again still failed 5 of 5 minimized tries and 30 of 30 races (virtual machine). The stock packages installed again failed 5 of 5 and 28 of 30 (bare metal).
- Normal use with this commit, with the qube's own GUI agent and the qubes-guid that qvm-start-daemon starts (virtual machine, runs 4 and 5): an xterm and a zenity dialog are managed, and the xterm minimizes and restores into its frame. Override-redirect popups still map on the root window: a menu, a GTK context menu, and a window withdrawn and mapped again with override-redirect 1 s later. Override-redirect windows as large as the screen, or growing to it, lose override-redirect. A popup mapped again as a normal window is managed, a tray icon docks, and after `xfwm4 --replace` the xterm is framed again.
- In run 5 the check of the screen-sized window failed because the window opened only after the check gave up, while qrexec calls to the qube timed out. The same check passed in run 4. Run 4 saw the full GTK context menu (209x393); run 5 saw only a 10x10 override-redirect window of it. In run 4 the popup menu was not found and the zenity dialog was read before it was mapped; both passed in run 5.
- On `main`, runs 4 and 5 stopped at the first check, because the xterm opened no window. The same list ran earlier on `main` on bare-metal Qubes OS 4.3.2: all 13 checks passed.
- Not tested: KDE and window managers other than xfwm4 and i3, and an interface qube other than dom0.
- The commit cherry-picks cleanly onto `release4.3`.
- Screenshots (whole-screen captures of the dom0 display, visually checked), minimized case, after the qube asked for override-redirect and a move to 0,0. On `main`, the green test window covers the qube name and most of the frame, and a thin strip stays visible at the top of the frame. With this commit, the window stays managed, with its frame and the `[untrusted-test]` title bar.

## Decisive lines from the logs, verbatim

In the logs, `final` is this commit's build.

Run 1, bare metal, xfwm4 (logs/run-1.log):

```text
[stock] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock] SUMMARY race: framed+override-redirect (BAD) 87/105
[main] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main] SUMMARY race: framed+override-redirect (BAD) 88/105
[main] SUMMARY reuse after a redundant map: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[final] SUMMARY reuse after a redundant map: override-redirect on root 0, framed and managed 5, other 0 (of 5)
[final] SUMMARY reuse, the next remap with override-redirect: override-redirect on root 5, framed and managed 0, other 0 (of 5)
[stock-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[stock-again] SUMMARY race: framed+override-redirect (BAD) 28/30
```

Run 3, virtual machine (logs/run-3.log). The first line is the measured minimized try on `main`:

```text
  minimized trial=0 [4-MSG_CONFIGURE 600x450 at 0,0]: viewable ovr=1 framed(frame=408x328+436+251 client@frame+-4+7) client=600x450 root+432+258 wm_state=1 extents=[4, 4, 24, 4] BAD(framed+ovr+mapped) | vis_qube=408x321+436+258 | border_0xcc0000(top=816/816 bottom=0/816 left=4/642 right=4/642) | wm_title_band(408x24@+436+251): qube_green=6120+guid_border=816/9792 (70.8% covered, upper_frame_rows_uncovered=7) | area=27.4%_workarea,26.4%_screen
[main] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 5, framed and managed 0, other 0 (of 5)
[final] SUMMARY quick: unmap and map with override-redirect at once: framed+override-redirect (BAD) 0, override-redirect on root 0, framed and managed 5, other 0 (of 5)
[main-again] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 5/5
[main-again] SUMMARY race: framed+override-redirect (BAD) 30/30
[main-i3] SUMMARY race: framed+override-redirect (BAD) 101/105
[final-i3] SUMMARY race: framed+override-redirect (BAD) 0/105
```

The quick SUMMARY counts override-redirect windows on the root window, mapped or not. On `main` each quick try line reads `unmapped ovr=1 on-root`.

Run 5, virtual machine, normal use with this commit (logs/run-5.log), and the screen-sized window in run 4 (logs/run-4.log):

```text
[final] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[final] orclient quick, 5 tries (withdrawn and mapped again with override-redirect at once): managed 5, popup 0, not shown after 15 s 0, other 0
[final] orclient large: loses override-redirect                    FAIL  (not found)
[final] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 1: ovr=1 on-root viewable 10x10 wm_state=None)
[final] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
run 4:
[final] orclient large: loses override-redirect                    PASS  (ovr=0 framed viewable 1280x745 wm_state=1)
```

Build and lint of `main` and of this commit (build/check-rerun.log):

```text
$ podman run --rm -v /srv/build:/w:Z localhost/fedora41-gui-daemon-build bash /w/check.sh origin/main main
== main 4d8c2519ec7037d4cf7199404505418d343e401d
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
$ podman run --rm -v /srv/build:/w:Z localhost/fedora41-gui-daemon-build bash /w/check.sh fix/keep-managed-windows-non-or branch
== branch 73b5b928b700776131e9c923fc4279ab9c60d210
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
```

## Links

- Proof page, with the full logs, the test kit, all screenshots and the model used for each step: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__qubes-gui-daemon__193-r2/README.md
- Screenshot, `main`: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/main-minimized-then-override-redirect.png
- Screenshot, this commit: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/main/proofs/QubesOS__qubes-gui-daemon__193-r2/screenshots/this-commit-minimized-then-override-redirect.png
- Issue line: `Fixes QubesOS/qubes-issues#11351`

## AI use

- AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages, and ran the tests on Qubes OS 4.3.2. Nothing was checked by hand. The proof page lists the model used for each step.
