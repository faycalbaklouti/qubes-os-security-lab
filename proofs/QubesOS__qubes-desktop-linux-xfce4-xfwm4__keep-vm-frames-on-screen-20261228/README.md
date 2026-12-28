# A qube window can fill the workarea with no title bar or colored frame [sec:high]

This record covers [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM) and the pull request [QubesOS/qubes-desktop-linux-xfce4-xfwm4#PR_NUM](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/PR_NUM). A compromised qube can hide the title bar and colored frame that dom0 draws around its window and cover the whole workarea, with plain X11 calls and no root access. `qubes-guid` passes the request to the dom0 window manager, and a default Qubes OS 4.3.2 Xfce setup needs no user action. I reproduced this on a live dom0: the stock window manager put the frame of the qube's window at `-14,-25` with size 1308x848 on a 1280x800 display. With the patch the same request leaves it at `0,31` with size 1280x769.

## Result

| Request from the qube | Stock `xfwm4` | Patched `xfwm4` |
|---|---|---|
| Position `-10,-1`, size 1300x820 | frame `-14,-25`, size 1308x848: title bar and all four borders off screen | frame `0,31`, size 1280x769: all visible |
| Minimum size 3000x2000, then position `-20,-20` with that size | not run | frame `0,31`, size 1280x769: all visible |
| Position `240,160`, size 560x340 | not run | frame `236,136`, size 568x368: as asked |

The stock numbers are in [`live-qubes-4.3.2.log`](live-qubes-4.3.2.log) and the patched ones in [`live-qubes-4.3.2-after-r2.log`](live-qubes-4.3.2-after-r2.log). The second half of the first log, from the line `=== AFTER`, ran an earlier build of the patch. Only the second log is for the final patch.

![Whole dom0 screen: the red test window below the top panel inside its black frame, with the [vault] title bar](./before-normal-managed.png)

Stock `xfwm4`, before the request.

![Whole dom0 screen: red fills everything below the top panel, with no title bar and no frame](./before-configure-request-bypass.png)

Stock `xfwm4`, after the request. Only the top panel is still visible.

![Whole dom0 screen: the window fills the workarea inside its black frame and the [vault] title bar](./after-configure-request-clamped.png)

Patched `xfwm4`, after the same request.

## Setup

| Item | Value |
|---|---|
| Package repository | `QubesOS/qubes-desktop-linux-xfce4-xfwm4`, `main` at `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f` |
| Tested tree | `7c638e32ee6116c4e954dc1a864d06a82c0b65bc`, one commit on `main` |
| Commit when tested | `52a144925f5eba4b9e138eb143c7ca555919c585`, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` |
| Files changed | the new `0010-Keep-VM-window-frames-on-screen.patch`, one `Patch9:` line in `xfwm4.spec.in`, one line in `series-debian.conf` |
| dom0 | Qubes OS 4.3.2, `xfwm4-4.18.0-4.fc41`, `qubes-gui-dom0-4.3.18-1`, display 1280x800 with a 31 px panel |

The stock binary in dom0 has the SHA-256 `1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161`. The patched binary was built with `rpmbuild` on Fedora 41 and has the SHA-256 `13ca8a93ed6e03ed52f6a77a87ca59fbacddfb47eaa8eef5f3f93479eecfbfa8`.

Adding the issue line to the commit message and signing the commit changes the commit hash but not the tree. `git rev-parse HEAD^{tree}` on the pull request branch gives the tree above while the branch sits on that `main` commit. The patched binary hash holds for builds in the same directory only, because a build in another directory embeds other paths.

## What the patch changes

The patch changes `src/client.c` of xfwm4 4.18.0 in four places. A helper shrinks the window of a qube to the workarea of the monitor it ends up on, and the existing constrain code then moves it inside. The helper runs after xfwm4 applies the size hints, so a minimum size can't undo it. Windows of dom0 and fullscreen windows are skipped.

## Behavior changes and limits

- A qube's window can no longer span more than one monitor through its own requests, even in a qube that may use fullscreen. A user can still drag it across.
- A resize that the qube asked for is answered with the smaller size. A window shrunk on a small monitor can stay small after it lands on a bigger one, because the fit only shrinks.
- A size hint change that grows a window now also moves it onto the workarea, as a resize request did before. A minimum size that fits is still honored.
- New windows are placed as before. A window that is too big in one direction only, or one that sets a large minimum size before it is mapped, can still have its right or bottom border off screen. Its title bar and top left corner stay on the workarea.
- When a monitor disappears, windows of qubes that are bigger than what is left are now shrunk as well as moved. I read this in the code and didn't run it.
- With configured margins, the frame ends up inside the monitor and no bigger than the workarea minus the margins, but it can still overlap the margin area. No test layout sets margins.

## How the live test was run

1. The display was 1280x800 and the panel reserved 31 px at the top, so the workarea was 1280x769 from y=31. The qube `vault` had fullscreen disallowed, which is the default.
2. For the stock run, [`repro_guest_x11.py`](repro_guest_x11.py) ran in `vault`. [`observe_dom0_x11.py`](observe_dom0_x11.py) printed the geometry of the qube's windows in dom0 after each step. The screenshots are captures of dom0's whole screen.
3. For the patched run, `/tmp/xfwm4-patched --replace` replaced the running window manager. The same request was sent again. Then the qube set a minimum size of 3000x2000, asked for the position `-20,-20` with that size, and moved the window to `240,160` with size 560x340. The installed `xfwm4` was started again at the end, and its SHA-256 matched the one from before the test.
4. A terminal ran in the qube with two geometries, logged in [`live-realapp-regression.log`](live-realapp-regression.log). The small one, `90x28+120+100`, got the frame `120,99` with size 925x701. The large one, `300x100-10-1`, opened maximized.

The two size hint runs in the second log came from a driver that isn't kept in this folder. The test program below sends the same kind of request.

## Automated checks

[`tests/xfwm4_constrain_test.c`](tests/xfwm4_constrain_test.c) talks to a running xfwm4 with no mocks. It sends the requests a qube can cause, with and without the frame shift that `qubes-guid` applies, and reads where the frame and the title bar end up. It also covers size hints, maximize, fullscreen, dom0 windows and black-labeled qubes. [`tests/run-tests.sh`](tests/run-tests.sh) runs it against one xfwm4 binary on five virtual layouts in a Fedora 41 container. The test program isn't part of the pull request, because the package repository has no tests.

| Layout | X server | Patched | Unpatched |
|---|---|---|---|
| `single`: 1280x800, 31 px panel | Xvfb | 27 of 27 pass | 17 of 27 fail |
| `multi`: two 1920x1080 | dummy Xorg | 4 of 4 pass | 2 of 4 fail |
| `mixed`: 1920x1080 and 1280x720 | dummy Xorg | 8 of 8 pass | 4 of 6 fail |
| `mixed-rev`: 1280x720 and 1920x1080 | dummy Xorg | 3 of 3 pass | 2 of 3 fail |
| `multi-panel`: two 1920x1080, panel on the left one | dummy Xorg | 3 of 3 pass | 2 of 3 fail |

The results come from [`tests/final-all.log`](tests/final-all.log) and [`tests/base-all.log`](tests/base-all.log). The log [`tests/asan-all.log`](tests/asan-all.log) is the run against a build of xfwm4 with ASan and UBSan, and its output is the same. The window manager logs of that run hold only the two usual start-up warnings. The test program is always built with ASan and UBSan.

## Reviews

The independent code review of the final patch ended with `SHIP` ([`code-review.md`](code-review.md)). It ran the tests above, 40 more probes on four layouts and 24 on a layout of three monitors.

The independent check before posting rebuilt the patch from the tarball, read the live logs, viewed the screenshots and searched for duplicates. Its verdict is `VERIFIED_REAL_QSB_READY` ([`verification.md`](verification.md)). It recommended the tag `[sec:high]`.

## Not covered

- KWin and i3 in dom0, a GUI domain such as `sys-gui`, and a live multi-monitor display. The multi-monitor layouts are virtual.
- Xfce 4.20. The patch applies to xfwm4 4.20.0 with small offsets, but I didn't compile it there.
- Debian builds. Only the `debian-quilt` series file was dry-run.
- Real applications other than the terminal. An application that keeps asking for a minimum size above the workarea could resize in a loop, and I didn't try one.
- User drags on the live dom0. By code reading, only three callers set the constrain flag, and none of them is in the move and resize code. The code review dragged windows on a virtual X server with XTest, and they weren't shrunk.
- A fake dialog meant to fool a user.

## Files

- [`0001-Keep-VM-window-frames-on-screen.patch`](0001-Keep-VM-window-frames-on-screen.patch): the tested commit as a patch file.
- [`repro_guest_x11.py`](repro_guest_x11.py): the program that runs in the qube.
- [`observe_dom0_x11.py`](observe_dom0_x11.py): the program that prints the window geometry in dom0.
- [`live-qubes-4.3.2.log`](live-qubes-4.3.2.log): the stock run, with an earlier build of the patch in its second half.
- [`live-qubes-4.3.2-after-r2.log`](live-qubes-4.3.2-after-r2.log): the run of the final patch.
- [`live-realapp-regression.log`](live-realapp-regression.log): the terminal runs.
- [`before-normal-managed.png`](before-normal-managed.png): stock, before the request.
- [`before-configure-request-bypass.png`](before-configure-request-bypass.png): stock, after the request.
- [`after-configure-request-clamped.png`](after-configure-request-clamped.png): patched, after the request.
- [`tests/`](tests/): the test program, its runner, the X server configuration and the logs of the three runs.
- [`code-review.md`](code-review.md): the independent code review.
- [`verification.md`](verification.md): the independent check before posting.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery and initial analysis | Gemini 4 Carbon |
| Triage and duplicate check | Gemini 4 Neon |
| Patch, tests and build | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Code review inside the patch work, two rounds | GPT 6.3 Astra |
| Independent code review, two rounds | Gemini 4 Neon |
| Independent check before posting | Claude Opus 5.5 |
| Issue, PR and proof text | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Independent prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bug, Claude Sonnet 5.6 and 5.5 wrote the patch and text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed, nobody checked by hand.
