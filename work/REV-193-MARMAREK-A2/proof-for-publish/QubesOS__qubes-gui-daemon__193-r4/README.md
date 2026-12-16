# qubes-gui-daemon#193: withdraw the window when the qube unmaps it

A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it. qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame, and the qube can then move the window over that frame. This folder holds the live test of the third version of [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) for [QubesOS/qubes-issues#11351](https://github.com/QubesOS/qubes-issues/issues/11351).

The maintainer's [second review comment](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4946180773) named the cause of the complicated interaction: qubes-guid doesn't follow ICCCM 4.1.4 when a qube unmaps a window. It only calls `XUnmapWindow()`, which changes nothing for a window the window manager has already unmapped (a minimized one), so the window manager keeps the window in its frame. ICCCM requires the client to follow the unmap with a synthetic UnmapNotify sent to the root window. He asked to add it, in a new `handle_unmap()`.

The branch now has three commits. The first is the override-redirect check of the second version, unchanged. The second moves the MSG_UNMAP handling into `handle_unmap()`. The third makes that handler call `XWithdrawWindow()`, Xlib's function for the ICCCM transition, instead of `XUnmapWindow()`. The two new commits are in [patch/0002-0003-handle_unmap-and-withdraw.patch](patch/0002-0003-handle_unmap-and-withdraw.patch). The tree of the branch is `04b30a8074be6f0fd1779143ac06015719b30f0e`.

## Result of run 7 (bare-metal Qubes OS 4.3.2, 16 Dec 2026)

Host: bare-metal Qubes OS 4.3.2, dom0 kernel 6.18.66, Xen 4.19.6, xfwm4 4.18.0, kernel samepage merging off, the real display. RPMs built from the package spec were installed in dom0 one after the other, in place of the stock 4.3.20 packages, in one session. The builds were `main` (4d8c2519), the PR head before this change (e8336df4, tree acc76afa), this branch (tree 04b30a80), the PR head again as the reverted check (it is the branch without the withdraw commit) and the stock packages. The stock packages were put back at the end, with `rpm -V` clean ([logs/run-7.log](logs/run-7.log)). The debugsource of the installed RPM has the same `xside.c` as tree 04b30a80, byte for byte.

The withdraw check ([kit/m193wd.py](kit/m193wd.py)): the qube maps a window (xfwm4 frames it), minimizes it (xfwm4 unmaps it, WM_STATE IconicState, the window stays in the client list and the taskbar), then unmaps it. The script reads the window's parent, map state, WM_STATE and whether it is in `_NET_CLIENT_LIST`. Then the qube maps it again, and then unmaps and maps it with override-redirect, at once and after 1.5 s.

| Build | After the unmap of the minimized window | The qube maps it again | Unmap and map with override-redirect at once | Unmap, 1.5 s, map with override-redirect |
|---|---|---|---|---|
| `main` | kept in its frame, IconicState, in the client list: 5 of 5 | shown, managed: 5 of 5 | popup on the root window: 5 of 5 | popup: 5 of 5 |
| PR head before this change | kept in its frame: 5 of 5 | shown, managed: 5 of 5 | popup: 5 of 5 | popup: 5 of 5 |
| this branch | withdrawn (parent the root window, WithdrawnState, not in the client list): 5 of 5 | shown, managed: 5 of 5 | popup: 5 of 5 | popup: 5 of 5 |
| PR head again (reverted) | kept in its frame: 2 of 2 | shown: 2 of 2 | popup: 2 of 2 | popup: 2 of 2 |
| stock 4.3.20 | kept in its frame: 2 of 2 | shown: 2 of 2 | popup: 2 of 2 | popup: 2 of 2 |

No try on any build ended with an override-redirect window inside a frame.

`main`, after the qube unmapped its minimized window: the taskbar still lists `test-window`, and the window is still in its frame:

![main: the taskbar still lists the window after the qube unmapped it](screenshots/run-7-main-wd-2-after-unmap.png)

This branch, same step: the entry is gone, the window is withdrawn:

![this branch: the window is withdrawn and gone from the taskbar](screenshots/run-7-final-wd-2-after-unmap.png)

The other captures of the sequence are `screenshots/run-7-<build>-wd-<step>.png` with build `main`, `head` or `final` and step `0-mapped`, `1-minimized`, `2-after-unmap`, `3-remapped`.

### The override-redirect reproducer on this branch

The reproducer of the earlier rounds ([kit/m193a2.py](kit/m193a2.py)) ran on this branch in the same session:

| Case | this branch |
|---|---|
| Minimized window mapped again with override-redirect, then moved to 0,0 (5 tries) | 0 inside a frame |
| Map, unmap, then map with override-redirect after 0 to 10 ms (105 tries) | 0 inside a frame (105 managed) |
| A framed window unmapped and mapped again with override-redirect in one write (5 tries) | managed 5; the next remap 1.5 s later: popup 5 |
| Reuse: a withdrawn window mapped, unmapped in one write, then mapped with override-redirect 1.5 s later (5 tries, twice) | managed 5 and 5 |

The reuse case is the fail-safe case of the second version. The qube's first map there is redundant: xfwm4 maps the window on the MapRequest before it processes the synthetic UnmapNotify, so no MapNotify follows and the pending flag stays set until the next map. It never gives an override-redirect window in a frame. The numbers of `main` for this reproducer are in the earlier runs below (run 1 on bare metal: 5 of 5 and 88 of 105, run 6: 5 of 5 and 30 of 30). This change doesn't touch that path.

Screenshots of the minimized case on this branch: [before](screenshots/run-7-final-min-0-normal.png) and [after the move to 0,0](screenshots/run-7-final-min-4-configure-600x450.png) (the window keeps its frame and title bar).

### Must keep working, on this branch

With the qube's own GUI agent and the qubes-guid that `qvm-start-daemon` starts ([logs/run-7-must-keep.log](logs/run-7-must-keep.log), [kit/mk193b.py](kit/mk193b.py)). All 13 checks passed:

| Check | result |
|---|---|
| An xterm is managed, minimizes (IconicState) and restores into its frame | pass |
| An override-redirect popup maps on the root window | pass |
| A window withdrawn and mapped again with override-redirect 1 s later | popup |
| A window withdrawn and mapped again with override-redirect at once | managed, 5 of 5 |
| An override-redirect window as large as the screen loses the flag | pass |
| A small popup that grows to the screen size loses the flag | pass |
| A popup mapped again as a normal window | pass |
| A zenity dialog and an xfce4-terminal are managed | pass |
| A GTK context menu (xfce4-terminal right-click) maps on the root window | pass |
| A tray icon docks in the panel | pass |
| After `xfwm4 --replace` the xterm is framed again | pass |

Screenshots: `screenshots/run-7-final-<check>.png` ([xterm](screenshots/run-7-final-xterm-managed.png), [popup](screenshots/run-7-final-orclient-menu.png), [released](screenshots/run-7-final-orclient-released.png), [quick](screenshots/run-7-final-orclient-quick.png), [large](screenshots/run-7-final-orclient-large.png), [grow](screenshots/run-7-final-orclient-grow.png), [demote](screenshots/run-7-final-orclient-demote.png), [zenity](screenshots/run-7-final-zenity-dialog.png), [GTK context menu](screenshots/run-7-final-gtk-context-menu.png), [tray](screenshots/run-7-final-tray.png), [after xfwm4 --replace](screenshots/run-7-final-after-xfwm4-replace.png)).

### What happened during run 7

- The first start ([logs/run-7-aborted-old-guest-binary.log](logs/run-7-aborted-old-guest-binary.log)) stalled on the first try on `main` because the kit still had the old test program without the new `MAP` command. It was stopped; its cleanup restored the stock packages (`rpm -V` clean) and removed the throwaway qube. The run started again with the new program.
- The must-keep list did not run in the main pass. On this host `qvm-start-daemon` compares the qube's GUI domain (`dom0`) with the local name, which falls back to the host name, and skips the qube. [kit/t193wd-mk.sh](kit/t193wd-mk.sh) ran the list afterwards with the same RPMs and `qvm-start-daemon` started under the name `dom0`, in a UTS namespace with an xauth entry for it. Two earlier starts of that script stopped before any check, one on an xauth lock in a root-owned directory and one on a pipe that kept the script waiting. Each restored the stock packages.
- Another qube's window was open on the same display, behind the test windows. Its name is blacked out in the published captures, and so is the test qube's name in the title bars. Nothing else in the images was changed.

### Build and lint

[build/check-icccm.log](build/check-icccm.log): `make all BACKEND_VMM=xen` with `-Werror` has 0 warnings and black finds nothing to change, on each of the two new commits (the same trees as on the branch, before the rebase onto the signed PR head). [build/rpmbuild-rmwd.log](build/rpmbuild-rmwd.log) is the RPM build of tree 04b30a80 ([build/BUILT-rmwd.txt](build/BUILT-rmwd.txt)). [build/style-check-shape-icccm.log](build/style-check-shape-icccm.log) is the mechanical check of the branch.

## Earlier runs (the second version, tree acc76afa, and the first trees)

Runs 1 to 6 tested the override-redirect check alone. Their logs, screenshots and scripts stay here unchanged; in them, `final` and "this commit" mean the tree of that run.

| Run | Where | Builds | Log |
|---|---|---|---|
| 1 | bare-metal Qubes OS 4.3.2 | stock, `main`, the earlier tree 1310f3d9, stock again | [logs/run-1.log](logs/run-1.log) |
| 2 | same host | none: stopped before any test, because qubes-guid could not open the display | [logs/run-2-aborted.log](logs/run-2-aborted.log) |
| 3 | Qubes OS 4.3.2 in a KVM virtual machine | `main`, the earlier tree, `main` again; i3 | [logs/run-3.log](logs/run-3.log) |
| 4 | same virtual machine | `main`, the earlier tree (must-keep list) | [logs/run-4.log](logs/run-4.log) |
| 5 | same virtual machine | `main`, the earlier tree (must-keep list, waiting for each state) | [logs/run-5.log](logs/run-5.log) |
| 6 | same virtual machine | `main`, tree acc76afa (all cases and the must-keep list), `main` again, acc76afa under i3 | [logs/run-6.log](logs/run-6.log) |
| 7 | bare-metal Qubes OS 4.3.2 | `main`, the PR head acc76afa, this branch 04b30a80, the PR head again, stock | [logs/run-7.log](logs/run-7.log), [logs/run-7-must-keep.log](logs/run-7-must-keep.log) |
| earlier | another bare-metal Qubes OS 4.3.2 host | `main` and earlier trees; the dom0 screen was locked during part of the later runs | [logs/earlier/](logs/earlier/) |

Results of the earlier runs, tries that ended with an override-redirect window inside a frame:

| Build | Minimized window, 5 tries | Map, unmap, map with override-redirect, 105 tries | Same race under i3, 105 tries |
|---|---|---|---|
| stock 4.3.20, bare metal (run 1) | 5 | 87 | not run |
| `main`, bare metal (run 1) | 5 | 88 | 101 (run 3, virtual machine) |
| `main`, virtual machine (run 6) | 5 | 30 of 30 | not run |
| tree acc76afa, virtual machine (run 6) | 0 | 0 | 0 |
| earlier tree 1310f3d9, bare metal (run 1) | 0 | 0 | 0 (run 3) |

The screenshots of the minimized case from run 6 (`main` covering the qube name and most of the frame; the fix keeping the title bar) are [screenshots/main-minimized-then-override-redirect.png](screenshots/main-minimized-then-override-redirect.png) and [screenshots/this-commit-minimized-then-override-redirect.png](screenshots/this-commit-minimized-then-override-redirect.png).

## How the test works

- In the qube, [kit/t42_guest_icccm.c](kit/t42_guest_icccm.c) runs in place of the GUI agent and speaks the GUI protocol over the real vchan. It paints its windows green and stands in for a compromised qube. Run 7 added a plain `MAP` command to it.
- Withdraw check: [kit/m193wd.py](kit/m193wd.py), as described above. Minimized case, race, quick and reuse cases: [kit/m193a2.py](kit/m193a2.py); the minimized case maps a window, minimizes it, unmaps it, then sends a map, an unmap and a map with override-redirect in one write and asks to move the window to 0,0 at 600x450; the race creates a window, sends a map and an unmap in one write, waits 0 to 10 ms and sends a map with override-redirect and a move to 0,0.
- In dom0 the scripts start the installed qubes-guid with `-v -v` and read the state of each window from the X server after every step. They take captures of the whole screen. [kit/mk193b.py](kit/mk193b.py) runs the must-keep list with the qube's own GUI agent; [kit/orclient.c](kit/orclient.c) is the small X client it starts in the qube.
- [kit/t193wd.sh](kit/t193wd.sh) and [kit/t193wd-mk.sh](kit/t193wd-mk.sh) ran run 7; [kit/t193re.sh](kit/t193re.sh) ran run 6, and the `t193a2*.sh` scripts the earlier runs. They hold the screen awake for the whole run, stop if a root capture is black, and put the stock packages back at the end, with `rpm -V` clean.
- Builds: [build/rpmb.sh](build/rpmb.sh) builds the RPMs from the package spec in a Fedora 41 container; [build/check.sh](build/check.sh) runs the build and lint commands of the repository's CI.

In the logs and scripts, role names replace the lab's names of the test qubes: `test-qube` and `other-qube`. The logs also drop or replace host names, lab paths and the local name of the build image, so they print the hashes of the run scripts as they were before that change.

## Models used, per step

Models used: finding by Gemini 4 Carbon, first version of the patch by Gemini 4 Carbon, the second version (the override-redirect check, tree acc76afa) in an earlier session whose record was lost and then written again by Claude Opus 5.5 with its final-tree review by GPT 6.3 Astra, the third version (the two commits that add handle_unmap() and the withdraw, with their commit messages, tree 04b30a80) written by Claude Fable 5.1 with plan and patch reviews by GPT 6.3 Astra and the review of the final tree 04b30a80 by Gemini 4 Neon (GPT 6.3 Astra failed to answer that round), the tests and test programs of run 7, run 7 itself and this page by Claude Fable 5.1, the earlier tests, test programs and the proof pages of the earlier versions by Claude Opus 5.5, the pull request description and the review reply of this revision drafted by Claude Fable 5.1 and revised by Claude Opus 5.5 after review (two paragraphs of the description, the reply's credits), with their reviews by GPT 6.3 Astra, the corrected credits on this page by Claude Opus 5.5, the earlier descriptions, commit messages and replies by Claude Opus 5.5, with their reviews by GPT 6.3 Astra and (for the earlier texts) Gemini 4 Neon and Gemini 4 Carbon, review of the tracker advisory by Claude Fable 5.2 and Gemini 4 Carbon, and a few turns of an earlier session that fell back to GPT 6.3 Astra and wrote nothing that was kept.

Written with AI assistance: AI models found the bug, wrote the patches, the test programs and this page, built the packages and ran the tests, with nothing checked by hand.
