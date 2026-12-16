# Facts: QubesOS/qubes-gui-daemon#193, description of the revised pull request (three commits)

## The pull request and the reviews

- QubesOS/qubes-gui-daemon#193 is open. It fixes QubesOS/qubes-issues#11351, which the maintainers labelled "security" and "P: major".
- Marek Marczykowski-Górecki, the maintainer, reviewed the first version on 15 Dec 2026 and asked for a simpler condition (refuse the override-redirect change while a map request is pending or the window is framed). The second version does that; it is the first commit on the branch.
- On 16 Dec 2026 he answered in the same thread (review comment 4946180773): the complicated interaction "seems to be caused by the gui-daemon not following ICCCM for transition from iconic to withdrawn state. Specifically, it's supposed to send a synthetic UnmapNotify event" (ICCCM 4.1.4). "Can you add the missing SendEvent too? Better move it to a new `handle_unmap`, to not extend `handle_message` too much."
- The branch now holds three commits: the override-redirect check (unchanged), the move of the MSG_UNMAP handling into handle_unmap(), and the withdraw. The diff file has the last two with their commit messages.
- The new description replaces the earlier one. A separate reply in his review thread answers his request.
- Title (unchanged): `xside: do not change override-redirect of a managed window [sec:high]`

## What goes wrong, for whom, when

- A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around that window, with its own pixels.
- Measured on `main` in the minimized case: 70.8% of the title bar area covered. The upper 7 pixel rows of the frame stayed uncovered, so a thin strip of the frame stays visible at the top. The sides and the bottom of the frame were covered.
- Drawing a fake title bar that names another qube was not shown.
- It works on the default desktop of Qubes OS 4.3.2 (xfwm4) without any user action: the qube can minimize its own window, or time its map and unmap messages.

## Security grounds

- Attacker: a malicious qube. It controls every GUI message its agent sends to qubes-guid in dom0.
- Boundary: dom0 draws the frame and the title bar around a qube's window so that the user can tell which qube owns it. The qube must not be able to draw over them.
- Precondition: the default xfwm4 desktop. No user action is needed.
- Shown on bare-metal Qubes OS 4.3.2: a program in a qube that replaced its GUI agent covered the title bar and most of the frame of its own window (on `main`: 5 of 5 minimized tries and 88 of 105 race tries).

## Cause

- qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change for a window that the qube has unmapped, but the window manager can still hold that window in a frame.
- The window manager holds it because qubes-guid doesn't follow ICCCM 4.1.4 when the qube unmaps a window: it only calls XUnmapWindow(). For a window the window manager has already unmapped (a minimized one), that call changes nothing, so the window manager keeps the window in its frame, in the window list and in the taskbar, with WM_STATE IconicState. ICCCM 4.1.4 requires the client to follow the unmap with a synthetic UnmapNotify sent to the root window, exactly so that the window manager learns of the change when the window is already unmapped (the spec's own rationale).
- If the qube unmaps a window before the window manager handles the MapRequest, XUnmapWindow() has no effect either, and the window manager frames and maps the window later.
- Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame.

## What the change does (three commits)

- Commit 1 (unchanged since the last revision): qubes-guid keeps override-redirect unchanged while the window is mapped (as before), while the window manager holds it in a frame (`local_frame_winid`), and while the window manager may still handle a MapRequest from qubes-guid (`map_request_pending`). Such a window is mapped as a managed window. The check is in validate_override_redirect(), next to the existing check for mapped windows. After XMapWindow() of a window without override-redirect, qubes-guid treats the map as pending until a MapNotify arrives with the serial of that request or a later one.
- Commit 2: the MSG_UNMAP handling moves out of handle_message() into a new handle_unmap(), next to handle_map(). No behaviour change; the length check stays in the dispatcher.
- Commit 3: handle_unmap() calls XWithdrawWindow() instead of XUnmapWindow(). XWithdrawWindow() is Xlib's function for the ICCCM 4.1.4 transition: it unmaps the window and sends the synthetic UnmapNotify to the root window (SubstructureRedirect|SubstructureNotify, event = root, window = the window, from_configure = False). The file already uses its counterpart XIconifyWindow() for the minimize request. With it the window manager withdraws a minimized window the qube unmaps: it reparents the window back to the root window, removes it from the window list and the taskbar and sets WM_STATE to WithdrawnState.
- The override-redirect check and the pending flag stay as they are: a map with override-redirect that arrives before the window manager has processed the withdraw still finds the frame or the pending request and gives a managed window.
- Three commits on `main`; commits 2 and 3 change 1 file, 21 insertions, 11 deletions together (the move is 18 insertions and 11 deletions; the withdraw 5 insertions and 2 deletions).

## Behaviour change that a user can see

- A qube that minimizes a window and then unmaps it: before, the window stayed in the taskbar as a minimized entry (the qube's later map brought it back). Now the taskbar entry goes away when the qube unmaps the window, and comes back when the qube maps it again. This is what ICCCM asks for and what every X client that withdraws a window gets.

## Testing (run 7, 16 Dec 2026)

- Built as shipped: RPMs from the package spec in a Fedora 41 container for `main` (4d8c2519), the PR head before this change (e8336df4, tree acc76afa) and this branch (tree 04b30a80). The debugsource of the installed RPM has the same xside.c as tree 04b30a80, byte for byte. `make all` with `-Werror` gives no warnings, and black finds nothing to change, on each of the two new commits.
- Ran on bare-metal Qubes OS 4.3.2 (dom0 kernel 6.18.66, Xen 4.19.6, xfwm4 4.18.0, KSM off), on the real display, in one session: `main`, the PR head, this branch, the PR head again (the branch without the withdraw commit, as the reverted check) and the stock 4.3.20 packages. Each build was installed in dom0 in place of the stock packages; the stock packages were put back at the end, with `rpm -V` clean.
- Method: a test program in a throwaway qube took the place of its GUI agent and sent the message sequences. In dom0, a script read the X state of the window after every step (parent window, map state, override-redirect, WM_STATE, whether the window is in the window manager's client list) and took whole-screen captures.
- The withdraw check, 5 tries per build (2 for the reverted and the stock runs): the qube maps a window (framed by xfwm4), minimizes it (xfwm4 unmaps it, WM_STATE IconicState, still in the client list), then unmaps it.

| Build | After the unmap of the minimized window | The qube maps it again | Unmap, then map with override-redirect at once | Unmap, 1.5 s, map with override-redirect |
|---|---|---|---|---|
| `main` | kept in its frame, IconicState, in the client list: 5 of 5 | shown, managed: 5 of 5 | popup on the root window: 5 of 5 | popup: 5 of 5 |
| PR head before this change | kept in its frame: 5 of 5 | shown, managed: 5 of 5 | popup: 5 of 5 | popup: 5 of 5 |
| this branch | withdrawn (parent the root window, WithdrawnState, not in the client list): 5 of 5 | shown, managed: 5 of 5 | popup: 5 of 5 | popup: 5 of 5 |
| PR head again (reverted) | kept in its frame: 2 of 2 | shown: 2 of 2 | popup: 2 of 2 | popup: 2 of 2 |
| stock 4.3.20 | kept in its frame: 2 of 2 | shown: 2 of 2 | popup: 2 of 2 | popup: 2 of 2 |

- No try on any build ended with an override-redirect window inside a frame.
- The override-redirect reproducer of the earlier rounds on this branch: the minimized case 0 of 5, the race 0 of 105 (15 tries at each of 7 delays from 0 to 10 ms, all managed), the quick case (a framed window unmapped and mapped again with override-redirect in one write) managed 5 of 5, then a popup 5 of 5 on the next remap 1.5 s later. The reuse case (map, unmap in one write, 1.5 s, map with override-redirect, on a window the qube had withdrawn) gave a managed window 5 of 5 and again 5 of 5 on the next try: the qube's first map there is redundant, because xfwm4 maps the window on the MapRequest before it sees the synthetic UnmapNotify, so no MapNotify follows and the pending flag stays set until the next map. That is the fail-safe case of the earlier revision; it never gives an override-redirect window in a frame.
- `main`'s numbers for the reproducer are from the earlier runs on the proof page (bare metal, run 1: 5 of 5 minimized tries and 88 of 105 races ended with an override-redirect window inside the frame; run 6 in a virtual machine: 5 of 5 and 30 of 30). This change doesn't touch that path, so they weren't repeated.
- Normal use on this branch, with the qube's own GUI agent and the qubes-guid that qvm-start-daemon starts: all 13 checks passed. An xterm, an xfce4-terminal and a zenity dialog are managed; the xterm minimizes (IconicState) and restores into its frame; a menu popup and a GTK context menu map on the root window; a window withdrawn and mapped again with override-redirect 1 s later is a popup, and at once is managed (5 of 5); override-redirect windows as large as the screen, or growing to it, lose override-redirect; a popup mapped again as a normal window is managed; a tray icon docks; after `xfwm4 --replace` the xterm is framed again.
- Not tested: KDE and window managers other than xfwm4 (i3 ran only on the earlier tree), and an interface qube other than dom0.
- The run's first start stalled before any measurement because the test program lacked the new map command; it was stopped, the stock packages were restored and the run started again. The must-keep list needed a second start because qvm-start-daemon on that host compares the qube's GUI domain with the host name; the kit ran it under the name dom0. Both are on the proof page.
- Screenshots (whole-screen captures of the dom0 display, visually checked): after the qube unmapped its minimized window, on `main` the taskbar still shows the `test-window` entry; on this branch the entry is gone. Another qube's window was open on the same display behind the test window; its name is blacked out in the published captures, and so is the test qube's name in the title bars.

## Decisive lines from the logs, verbatim

Run 7 (logs/run-7.log), the withdraw check, first try of each build after the unmap of the minimized window; `final` is this branch, `head` the PR head before this change:

```text
[main]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[head]  withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=3 extents=[4, 4, 24, 4] in_client_list=yes => KEPT
[final] withdraw trial=0 [2-after MSG_UNMAP]: unmapped ovr=0 on-root client=400x300 root+308+235 wm_state=0 extents=[4, 4, 24, 4] in_client_list=no => WITHDRAWN
[final] withdraw trial=0 [3-mapped again by the qube]: viewable ovr=0 framed(frame=408x328+308+235 client@frame+4+24) client=400x300 root+312+259 wm_state=1 extents=[4, 4, 24, 4] in_client_list=yes => managed
```

(In the log the build tag is on the `######## ` line above each block, not on the trial lines.)

```text
[main] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 5, other 0 (of 5)
[head] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 5, other 0 (of 5)
[final] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 5, kept in the frame 0, other 0 (of 5)
[final] SUMMARY withdraw, mapped again by the qube: managed and shown 5 (of 5)
[final] SUMMARY withdraw, unmap and map with override-redirect at once: popup 5, managed 0, BAD 0, other 0 (of 5)
[final] SUMMARY minimized: framed+override-redirect after MSG_CONFIGURE 0/5
[final] SUMMARY race: framed+override-redirect (BAD) 0/105
[reverted] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 2, other 0 (of 2)
[stock-again] SUMMARY withdraw: after MSG_UNMAP of a minimized window: withdrawn 0, kept in the frame 2, other 0 (of 2)
```

Run 7, normal use on this branch (logs/run-7-must-keep.log), 13 of 13 passed; for example:

```text
[final] xterm is managed: framed, not override-redirect            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] xterm minimizes (WM_STATE IconicState)                     PASS  (ovr=0 framed unmapped 439x160 wm_state=3)
[final] xterm restores, framed again                               PASS  (ovr=0 framed viewable 439x160 wm_state=1)
[final] override-redirect popup (orclient menu) maps on root       PASS  (ovr=1 on-root viewable 320x200 wm_state=None)
[final] GTK context menu (xfce4-terminal right-click) maps on root PASS  (override-redirect windows 0 -> 2: ovr=1 on-root viewable 10x10 wm_state=None; ovr=1 on-root viewable 209x393 wm_state=None)
[final] tray icon (XEmbed dock request) docks in the panel         PASS  (dom0 tray owner 0x2200007; ovr=0 framed viewable 22x22 wm_state=None)
[final] after xfwm4 --replace the xterm is framed again            PASS  (ovr=0 framed viewable 439x160 wm_state=1)
```

Build and lint of the two new commits (build/check-icccm.log):

```text
== move b267d96ed337800ac0aab3fd4aea232a9a448c43
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
== withdraw 6dc76f10b0d0aa27e99cf9ec4fd8e0ffbfc1d0fe
make all BACKEND_VMM=xen: OK (12 compiler calls with -Werror, 0 warnings)
black: OK (4 files would be left unchanged.)
```

(Those are the same two trees as the commits on the branch, before they were rebased onto the signed PR head.)

## Links

- Proof page, with the full logs, the test kit, all screenshots and the model used for each step: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/README.md
- Screenshot, `main`, after the qube unmapped its minimized window (the taskbar still lists `test-window`): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-main-wd-2-after-unmap.png
- Screenshot, this branch, same step (the entry is gone): https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-gui-daemon__193-r4/screenshots/run-7-final-wd-2-after-unmap.png
- The earlier screenshots of the minimized case (`main` covering the frame; the fix keeping the title bar) stay on the r3 proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8abb59f5913f2e27279d0884cf280db6c7ec0003/proofs/QubesOS__qubes-gui-daemon__193-r3/README.md
- Issue line: `Fixes QubesOS/qubes-issues#11351`
- TRACKER_SHA is the tracker commit that publishes the r4 proof; the executor fills it in.

## AI use

- AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages, and ran the tests on Qubes OS 4.3.2. Nothing was checked by hand. The proof page lists the model used for each step.
