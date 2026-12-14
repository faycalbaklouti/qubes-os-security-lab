# qubes-gui-daemon#193, revision: a window in a window manager's frame is not override-redirect

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/193. Tested: tree `3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288`, one commit on `main` `4d8c2519ec70`. It replaces the PR's first commit, whose record is [QubesOS__qubes-gui-daemon__193](../QubesOS__qubes-gui-daemon__193/README.md).

A qube can get `qubes-guid` to set override-redirect on a window that the window manager still holds in a frame, and then have `qubes-guid` move the window over the frame's title bar. On `main` the title bar with the qube's name disappears behind the qube's own pixels. With the revision the window stays managed and keeps its frame and name.

## Result

Bare-metal Qubes OS 4.3.2 with xfwm4 4.18.0, then the same dom0 with i3 4.25.1 in place of xfwm4. RPMs of each build were installed in dom0 one after the other. The cell says in how many tries the window ended in a frame with override-redirect set.

| Build | Minimized window, 5 tries (xfwm4) | Race, 105 tries (xfwm4) | Race, 105 tries (i3) |
|---|---|---|---|
| `main` | 5 | 90 | 90 |
| revision | 0 | 0 | 0 |
| `main` again | 5 | 90 | 90 |

On `main` every wait from 0.5 ms to 10 ms gave 15 of 15 with both window managers, which is why both show 90. The 15 tries without a wait end the same on every build: the flag is set before the window manager frames the window, and the window maps override-redirect on the root window, as a menu does. With the revision and i3 one try at 0.5 ms also ended there.

`main`, after the qube asked to be moved to 0,0 with size 600x450. Its green window covers the title bar:

![main: the qube's window covers the title bar of its frame](screenshots/main-min-4-configure-600x450.png)

The revision at the same step. xfwm4 still manages the window, and the title bar shows the qube's name:

![revision: the window keeps its frame and title bar](screenshots/revision-min-4-configure-600x450.png)

With xfwm4 the revision cleared the flag before `qubes-guid` handled the qube's move in all 95 windows that had both. With i3 it did so in 78 of 89. In the others the move was applied first, and the window was framed again when `qubes-guid` processed the `ReparentNotify`.

Why two checks: an earlier run on a build with only the check in `handle_map()` left 0 of 105 xfwm4 race tries framed with the flag, but 30 of 105 with i3, which frames a window without grabbing the X server (`logs/earlier-tree/`).

## Must keep working

With the qube's normal GUI agent and `qubes-guid` started by `qvm-start-daemon`, on `main` and on the revision. The list ran twice on this tree: in the run above, and again alone with the panel in its normal state (`logs/run-must-keep.log`).

| Check | `main` | revision |
|---|---|---|
| An xterm is framed and not override-redirect | pass | pass |
| An override-redirect popup maps on the root window | pass | pass |
| The xterm minimizes (`WM_STATE` 3) and restores into its frame | pass | pass |
| A window that was withdrawn 1 s earlier maps again with override-redirect | pass | pass |
| A window withdrawn and mapped with override-redirect at once | on the root window, override-redirect, both runs | framed and managed in the first run, on the root window with override-redirect in the second |
| An override-redirect window as large as the screen loses the flag and gets a frame | pass | pass |
| A tray icon docks in the panel | pass | pass |
| After `xfwm4 --replace` the xterm is framed again | pass | pass |

The fifth row depends on timing: when the window manager still holds the window as the qube maps it again, the revision maps it as a normal window. That is the one behaviour change.

In the first run the tray check failed on both builds, because the panel had lost its space at the top of the screen before the run started (an earlier `xfwm4 --replace` by this test). In the second run, with the panel restarted, it passed on both. `handle_dock()` clears override-redirect before it docks a window, so the new check returns at once for tray icons.

## How the test works

- In the qube, `kit/t42_guest_icccm.c` runs in place of the GUI agent and speaks the GUI protocol over the real vchan. It paints its windows green. That stands in for a compromised qube.
- Minimized case: the program maps a window, minimizes it, sends `MSG_UNMAP`, then `MSG_MAP`, `MSG_UNMAP` and `MSG_MAP` with override-redirect in one write, and at last `MSG_CONFIGURE` for 600x450 at 0,0.
- Race: for a window that was never mapped, one write with `MSG_MAP` and `MSG_UNMAP`, a wait of 0, 0.5, 1, 2, 3, 5 or 10 ms, then one write with `MSG_MAP` with override-redirect and `MSG_CONFIGURE` to 0,0. 15 tries per wait.
- In dom0, `kit/m193.py` starts the installed `qubes-guid` with `-v -v`, reads each window's state from the X server after every try (override-redirect, parent, map state, position) and takes screenshots of the whole screen.
- `kit/mk193.py` runs the must-keep list. `kit/orclient.c` is a small X client that runs in the qube for it.
- `kit/t193f.sh` runs it all. For the i3 part it installs i3 4.25.1 in dom0 for the time of the part and starts it with `--replace`, and every window floats with a title bar (`kit/i3.conf`). Desktop notifications are paused during the run, so they don't cover the screenshots.
- Builds: `kit/rpmb.sh` builds the RPMs from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container. The logs call them `rcmain` (`main`) and `rc193` (the revision). At the end the official 4.3.20-1 packages are installed again and `rpm -V` is clean.
- `make all BACKEND_VMM=xen` (with `-Werror`) and `black -l80 --check` pass on `main` and on the revision (`logs/ci-checks.txt`). The repository has no C tests.

## Environment

Bare-metal Qubes OS 4.3.2 dom0, Xen 4.19.6, dom0 kernel 6.18.64, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `xfwm4-4.18.0-4.fc41`, screen 1024x768. The stock package is `qubes-gui-daemon-4.3.20-1.fc41`. Qube: `gui-test`, from `fedora-44-xfce`, no network, `qubes-gui-agent-4.3.21-1.fc44`. Runs of 14 Dec 2026, 22:17 to 22:43 UTC and 22:54 to 22:57 UTC. Host and directory names were replaced in the logs and in the kit files, so the kit files' checksums differ from those the logs print.

The builds in the logs are commit `dc1fa362`. The commit that is submitted has the same tree and a reworded message.

## Files

- `logs/run-final-tree.log`: the three builds with xfwm4 and with i3, and the must-keep list. `logs/run-must-keep.log`: the must-keep list again, with the panel in its normal state.
- `logs/qubes-guid/`: the `-v -v` log of `qubes-guid` for each build and window manager.
- `logs/earlier-tree/`: the earlier run on tree `e074fc74`, with the evidence build that has only the check in `handle_map()` (`patches/evidence-build-map-time-check-only.diff`).
- `logs/ci-checks.txt`, `logs/build/`: build, lint and RPM build output.
- `screenshots/`: the whole dom0 screen, per build: the normal state, the state after the qube's move, and one per must-keep check.
- `kit/`: the run scripts, the test programs and the build scripts. `patches/`: the commit as a patch.
- `traces.md`: the same runs as folds, ready for the PR text.

## Not covered

- KWin and other window managers, and a GuiVM other than dom0.
- The Ctrl+click menu of xterm, which the first record used as its override-redirect check. The synthetic click did not open the menu on this host with either build. The popup row above replaces it.
- `release4.3`: the commit cherry-picks cleanly onto it. The runs used builds of `main` on a 4.3.2 system.

Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
