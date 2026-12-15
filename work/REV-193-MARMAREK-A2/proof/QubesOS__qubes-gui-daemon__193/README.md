# qubes-gui-daemon#193: a window in a window manager's frame keeps its frame

A malicious qube can cover the title bar with its name and the colored frame of its own window. qubes-guid lets the qube turn on override-redirect for a window that the window manager still holds in a frame, and the qube can then move the window over that frame. This folder holds the live test of the revised fix in [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193) for [QubesOS/qubes-issues#11351](https://github.com/QubesOS/qubes-issues/issues/11351).

The revision follows the maintainer's suggestion in [his review](https://github.com/QubesOS/qubes-gui-daemon/pull/193#discussion_r4928925920): qubes-guid refuses the change while a map request of its own may still be pending or while the window is in a frame. It is one commit on `main` (4d8c2519), tree `1310f3d931f58919048412c6a993e728455a8cf7`, in [patch/](patch/).

## Result

RPMs of each build were installed in dom0 one after the other, in place of the stock 4.3.20 packages. Each cell counts the tries that ended with an override-redirect window inside a frame.

Bare-metal Qubes OS 4.3.2, xfwm4 4.18.0 ([logs/run-a2-1.log](logs/run-a2-1.log)):

| Build | Minimized window, 5 tries | Map, unmap, map with override-redirect, 105 tries |
|---|---|---|
| stock 4.3.20 | 5 | 87 |
| `main` | 5 | 88 |
| this commit | 0 | 0 |
| stock again, after this commit | 5 | 28 of 30 |

Qubes OS 4.3.2 in a KVM virtual machine ([logs/run-a2-3.log](logs/run-a2-3.log)):

| Build | Minimized window, xfwm4 | Race, xfwm4 | Race, i3 4.25.1, 105 tries |
|---|---|---|---|
| `main` | 1 of 1 (the screenshot try) | | 101 |
| this commit | 0 of 1 (the screenshot try) | | 0 |
| `main` again, after this commit | 5 of 5 | 30 of 30 | |

With this commit every race try ends with a managed window, because its first map request still counts as pending. On `main` the 15 tries without a wait end with a popup on the root window under xfwm4, as a menu does, and all other tries end inside the frame. i3 has no minimized state, so only the race ran there.

`main`, after the qube asked for override-redirect on its minimized window and moved it to 0,0. Its green window covers its own title bar:

![main: the qube's window covers the title bar of its frame](screenshots/main-minimized-then-override-redirect.png)

This commit, same messages. xfwm4 still manages the window, and the title bar shows the qube's name:

![this commit: the window keeps its frame and title bar](screenshots/this-commit-minimized-then-override-redirect.png)

## The two cases that change

Both give a managed window where `main` gives a popup. In both, the remap after that gives a popup again.

| Case, 5 tries each | `main` | this commit |
|---|---|---|
| A framed window unmapped and mapped again with override-redirect in one write ([logs/run-a2-3.log](logs/run-a2-3.log)) | unmapped, on the root window (not shown) | managed, in its frame |
| The same window mapped again with override-redirect 1.5 s later | popup on the root window | popup on the root window |
| A window unmapped while minimized, restored by dom0, mapped by the qube, then mapped again with override-redirect ([logs/run-a2-1.log](logs/run-a2-1.log)) | popup on the root window | managed, in its frame |
| The same window mapped again with override-redirect 1.5 s later | popup on the root window | popup on the root window |

The second case needs no race. When the qube maps a window that the window manager has already mapped again, the map has no effect and the X server sends no MapNotify. So the pending flag stays set until the next map of that window, and that next map is the managed one.

## Must keep working

MUSTKEEP_SECTION

## How the test works

- In the qube, [kit/t42_guest_icccm.c](kit/t42_guest_icccm.c) runs in place of the GUI agent and speaks the GUI protocol over the real vchan. It paints its windows green and stands in for a compromised qube.
- Minimized case: the program maps a window, minimizes it and unmaps it, then sends a map, an unmap and a map with override-redirect in one write, and at last a configure to 600x450 at 0,0.
- Race: for a window that was never mapped, one write with a map and an unmap, a wait of 0 to 10 ms, then one write with a map with override-redirect and a configure to 0,0. 15 tries for each of 7 waits.
- Quick case and reuse case: as in the table above. The quick case is the same three messages as the minimized case, sent to a framed window that is not minimized.
- In dom0, [kit/m193a2.py](kit/m193a2.py) starts the installed qubes-guid with `-v -v` and reads the state of each window from the X server after every try: override-redirect, parent, map state and position. It takes screenshots of the whole screen.
- [kit/mk193a2.py](kit/mk193a2.py) runs the must-keep list with the qube's own GUI agent, and [kit/orclient.c](kit/orclient.c) is the small X client it starts in the qube.
- [kit/t193a2.sh](kit/t193a2.sh), [kit/t193a2c.sh](kit/t193a2c.sh) and [kit/t193a2d.sh](kit/t193a2d.sh) run the parts. They hold the screen awake for the whole run, stop if a root capture is black, and put the stock packages back at the end, with `rpm -V` clean. For i3 they install i3 4.25.1 for the time of that part ([kit/i3.conf](kit/i3.conf)).
- Builds: [build/rpmb.sh](build/rpmb.sh) builds the RPMs from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container. `make all BACKEND_VMM=xen` with `-Werror` and `black -l80 --check` pass on `main` and on this commit ([build/](build/)).

## Runs and files

| Run | Where | Builds | Log |
|---|---|---|---|
| A2-1 | bare-metal Qubes OS 4.3.2, KSM off | stock, `main`, this commit, stock again | [logs/run-a2-1.log](logs/run-a2-1.log) |
| A2-2 | same host | none: stopped before any test, because qubes-guid could not open the display | [logs/run-a2-2-aborted.log](logs/run-a2-2-aborted.log) |
| A2-3 | Qubes OS 4.3.2 in a KVM virtual machine, dom0 KSM off | `main`, this commit, `main` again | [logs/run-a2-3.log](logs/run-a2-3.log) |
| A2-4 | same virtual machine | `main`, this commit | [logs/run-a2-4.log](logs/run-a2-4.log) |
| earlier | another bare-metal Qubes OS 4.3.2 host | `main`, an earlier tree with the same code, and this tree; the dom0 screen was locked during part of the later runs | [logs/earlier/](logs/earlier/) |

The qubes-guid `-v -v` logs of the bare-metal run and of the i3 part are in [logs/](logs/). In the logs and scripts, the lab's names of the test qubes are replaced by role names (`test-qube`, `other-qube`), and host names and lab paths are removed. So the sha256 of the run scripts printed in the logs is of the files before that change.

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Opus 5.5 (revised from a first version by Gemini 4 Carbon), review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.
