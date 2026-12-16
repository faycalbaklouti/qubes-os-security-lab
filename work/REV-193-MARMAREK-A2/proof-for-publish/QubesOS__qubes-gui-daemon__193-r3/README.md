# qubes-gui-daemon#193: a window in a window manager's frame keeps its frame

A malicious qube can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it. qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame, and the qube can then move the window over that frame. This folder holds the live test of the revised fix in [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) for [QubesOS/qubes-issues#11351](https://github.com/QubesOS/qubes-issues/issues/11351).

The revision follows the maintainer's suggestion in [his review](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920): qubes-guid refuses the change while a map request of its own may still be pending or while the window is in a frame. The change is one commit on `main`, in [patch/](patch/). Its tree is `acc76afad3e954f63625a59c3c0e0649288f4e60`.

## Result

RPMs of each build were installed in dom0 one after the other, in place of the stock 4.3.20 packages. Each cell counts the tries that ended with an override-redirect window inside a frame.

This commit ran in Qubes OS 4.3.2 in a KVM virtual machine, with xfwm4 4.18.0 and then with i3 4.25.1 ([logs/run-6.log](logs/run-6.log)). `main` ran before it and again after it in the same run:

| Build | Minimized window, 5 tries | Map, unmap, map with override-redirect, 105 tries | Same race under i3, 105 tries |
|---|---|---|---|
| `main` | 1 of 1 (screenshot try) | not run | not run |
| this commit | 0 | 0 | 0 |
| `main` again, after this commit | 5 | 30 of 30 | not run |

On bare-metal Qubes OS 4.3.2 with xfwm4 ([logs/run-1.log](logs/run-1.log)), the stock packages failed 5 of 5 minimized tries and 87 of 105 races, and `main` failed 5 of 5 and 88 of 105. Under i3 in the virtual machine ([logs/run-3.log](logs/run-3.log)), `main` failed 101 of 105 races. This commit did not run on bare metal, because that host was in use by another test at the time.

An earlier version of this commit had the same logic in other source lines (tree `1310f3d931f58919048412c6a993e728455a8cf7`). That version gave the same results. On bare metal it failed 0 of 5 minimized tries and 0 of 105 races in run 1. Under i3 it failed 0 of 105 races in run 3, and runs 4 and 5 gave the same must-keep results. Those logs stay here. In them, `final` and "this commit" mean that earlier tree.

With this commit every race try ends with a managed window, because its first map request still counts as pending. On `main` with xfwm4, the 15 tries without a wait gave a popup on the root window, as a menu does, and 88 of the other 90 tries ended inside the frame. i3 has no minimized state, so only the race ran there.

`main`, after the qube asked for override-redirect on its minimized window and asked to move it to 0,0. Its green window covers the qube name and most of the frame. A thin strip stays visible at the top of the frame:

![main: the qube's window covers the qube name and most of its frame](screenshots/main-minimized-then-override-redirect.png)

This commit, same messages. xfwm4 still manages the window, and the title bar shows the qube's name:

![this commit: the window keeps its frame and title bar](screenshots/this-commit-minimized-then-override-redirect.png)

## The two cases that change

Both cases give a managed window with this commit. On `main`, the first case left the test program's window unmapped and gave a popup with a real client, and the second case gave a popup. In both cases the remap after that gives a popup again.

| Case, 5 tries each | `main` | this commit ([logs/run-6.log](logs/run-6.log)) |
|---|---|---|
| A framed window unmapped and mapped again with override-redirect in one write | unmapped, on the root window (not shown) | managed, in its frame |
| The same window mapped again with override-redirect 1.5 s later | popup on the root window | popup on the root window |
| A window unmapped while minimized, restored by dom0, mapped by the qube, then mapped again with override-redirect (`main`: [logs/run-1.log](logs/run-1.log)) | popup on the root window | managed, in its frame |
| The same window mapped again with override-redirect 1.5 s later | popup on the root window | popup on the root window |

The second case needs no race. When the qube maps a window that the window manager has already mapped again, the map has no effect and the X server sends no MapNotify. So the pending flag stays set until the next map of that window, and that next map is the managed one.

## Must keep working

With the qube's own GUI agent and the qubes-guid that `qvm-start-daemon` starts. [kit/mk193b.py](kit/mk193b.py) waits for each expected state, for at most 15 s, and starts an app once more if no window appears.

| Check | this commit, virtual machine ([logs/run-6.log](logs/run-6.log)) | `main`, bare metal ([logs/earlier/t193m.log](logs/earlier/t193m.log)) |
|---|---|---|
| An xterm is managed, minimizes and restores into its frame | pass | pass |
| An override-redirect popup maps on the root window | pass | pass |
| A window withdrawn and mapped again with override-redirect 1 s later | popup | popup |
| A window withdrawn and mapped again with override-redirect at once | managed, 5 of 5 | popup |
| An override-redirect window as large as the screen loses the flag | pass | pass |
| A small popup that grows to the screen size loses the flag | pass | pass |
| A popup mapped again as a normal window | pass | pass |
| A zenity dialog and an xfce4-terminal are managed | pass | pass |
| A GTK context menu (xfce4-terminal right-click) maps on the root window | pass | pass |
| A tray icon docks in the panel | pass | pass |
| After `xfwm4 --replace` the xterm is framed again | pass | pass |

Screenshots of the checks on this commit:

- [xterm](screenshots/this-commit-must-keep-xterm-managed.png)
- [override-redirect popup](screenshots/this-commit-must-keep-orclient-menu.png)
- [withdrawn and mapped again 1 s later](screenshots/this-commit-must-keep-orclient-released.png)
- [withdrawn and mapped again at once](screenshots/this-commit-must-keep-orclient-quick.png)
- [as large as the screen](screenshots/this-commit-must-keep-orclient-large.png)
- [grows to the screen size](screenshots/this-commit-must-keep-orclient-grow.png)
- [mapped again as a normal window](screenshots/this-commit-must-keep-orclient-demote.png)
- [zenity dialog](screenshots/this-commit-must-keep-zenity-dialog.png)
- [GTK context menu](screenshots/this-commit-must-keep-gtk-context-menu.png)
- [tray icon](screenshots/this-commit-must-keep-tray.png)
- [after `xfwm4 --replace`](screenshots/this-commit-must-keep-after-xfwm4-replace.png)

## How the test works

- In the qube, [kit/t42_guest_icccm.c](kit/t42_guest_icccm.c) runs in place of the GUI agent and speaks the GUI protocol over the real vchan. It paints its windows green and stands in for a compromised qube.
- Minimized case: the program maps a window, minimizes it and unmaps it. Then it sends a map, an unmap and a map with override-redirect in one write. At last it asks to move the window to 0,0 with size 600x450.
- Race: the program creates a window and sends a map and an unmap in one write. It waits 0 to 10 ms and sends a map with override-redirect and a move to 0,0 in one more write. It does 15 tries for each of 7 waits.
- Quick case and reuse case: as in the table above. The quick case is the same three messages as the minimized case, sent to a framed window that is not minimized.
- In dom0, [kit/m193a2.py](kit/m193a2.py) starts the installed qubes-guid with `-v -v` and reads the state of each window from the X server after every try: override-redirect, parent, map state and position. It takes screenshots of the whole screen.
- [kit/mk193b.py](kit/mk193b.py) runs the must-keep list with the qube's own GUI agent, and [kit/orclient.c](kit/orclient.c) is the small X client it starts in the qube. The earlier versions [kit/mk193.py](kit/mk193.py) and [kit/mk193a2.py](kit/mk193a2.py) ran runs 3 and 4.
- [kit/t193re.sh](kit/t193re.sh) ran run 6. [kit/t193a2.sh](kit/t193a2.sh), [kit/t193a2c.sh](kit/t193a2c.sh), [kit/t193a2d.sh](kit/t193a2d.sh) and [kit/t193a2e.sh](kit/t193a2e.sh) ran the earlier runs. They hold the screen awake for the whole run, stop if a root capture is black, and put the stock packages back at the end, with `rpm -V` clean. For i3 they install i3 4.25.1 for the time of that part ([kit/i3.conf](kit/i3.conf)).
- Builds: [build/rpmb.sh](build/rpmb.sh) builds the RPMs from the package spec in a Fedora 41 container ([build/rpmbuild-rmre.log](build/rpmbuild-rmre.log) for this commit). The C build with `-Werror` has no warnings, and black finds nothing to change, on `main` and on this commit ([build/check-rerun-6.log](build/check-rerun-6.log), with the exact commands). The other files in [build/](build/) are the builds of the earlier tree.

## Runs and files

| Run | Where | Builds | Log |
|---|---|---|---|
| 1 | bare-metal Qubes OS 4.3.2 | stock, `main`, the earlier tree, stock again | [logs/run-1.log](logs/run-1.log) |
| 2 | same host | none: stopped before any test, because qubes-guid could not open the display | [logs/run-2-aborted.log](logs/run-2-aborted.log) |
| 3 | Qubes OS 4.3.2 in a KVM virtual machine | `main`, the earlier tree, `main` again | [logs/run-3.log](logs/run-3.log) |
| 4 | same virtual machine | `main`, the earlier tree (must-keep list) | [logs/run-4.log](logs/run-4.log) |
| 5 | same virtual machine | `main`, the earlier tree (must-keep list, waiting for each state) | [logs/run-5.log](logs/run-5.log) |
| 6 | same virtual machine | `main`, this commit (all cases and the must-keep list), `main` again, this commit under i3 | [logs/run-6.log](logs/run-6.log) |
| earlier | another bare-metal Qubes OS 4.3.2 host | `main`, an earlier tree with the same code, and the earlier tree; the dom0 screen was locked during part of the later runs | [logs/earlier/](logs/earlier/) |

The folder [logs/](logs/) also has the verbose qubes-guid logs. In the logs and scripts, role names replace the lab's names of the test qubes: `test-qube` and `other-qube`. The logs also drop or replace host names, lab paths and the local name of the build image. So the logs print the hashes of the run scripts as they were before that change.

Models used: finding by Gemini 4 Carbon, first version of the patch by Gemini 4 Carbon, an earlier revision of the patch (tree 1310f3d9) in a session whose record was lost, this commit written again by Claude Opus 5.5, review of the plan and the patches by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, review of this commit's final tree by GPT 6.3 Astra, tests, this page and the proof of the earlier version by Claude Opus 5.5, review of the tracker advisory by Claude Fable 5.2 and Gemini 4 Carbon, pull request description, commit message and review reply by Claude Opus 5.5, review of those texts by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. A few turns that fell back to GPT 6.3 Astra wrote nothing that was kept.

Written with AI assistance.
