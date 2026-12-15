# qubes-gui-daemon#196: with the PR, qubes-guid survives a work-area property that is too short

A qube's GUI daemon exits when the work-area property of the screen has no entry for the current desktop, and all windows of that qube disappear with it. With the pull request the daemon logs the problem, keeps the old work area and keeps running.

Both builds ran as installed RPMs in dom0 of Qubes OS 4.3.2 on physical hardware. The bug state was produced on a nested X server, not by a window manager. The full log is [`t196.log`](t196.log).

Pull request: [QubesOS/qubes-gui-daemon#196](https://github.com/QubesOS/qubes-gui-daemon/pull/196), for issue [QubesOS/qubes-issues#11356](https://github.com/QubesOS/qubes-issues/issues/11356). The test used its head `bd2b839cbe816bb15254ffb40c36cec220674ed1` unchanged. Its base is `main` at `4d8c2519`. The steps from the issue were also run on the real dom0 screen: see the [record for the issue](../QubesOS__qubes-issues__11356/README.md).

## Result

`qubes-guid` reads `_NET_WORKAREA` starting at the entry of the current desktop. If `_NET_CURRENT_DESKTOP` points past the end of that property, the X server answers `BadValue`. `qubes-guid` then exits. Such a state is a window-manager bug.

The test set `_NET_WORKAREA` to one entry and then set `_NET_CURRENT_DESKTOP` to 2.

### `qubes-guid` of the test qube

| Build | What happened |
|---|---|
| `main` 4d8c251 RPM | exits: `ErrorHandler: BadValue (integer parameter out of range for operation)`, `Major opcode: 20 (X_GetProperty)` |
| PR bd2b839c RPM | keeps running, logs `nitems 4 (expected 12)` and "Using old values" |

With the PR the log message is "Invalid _NET_WORKAREA property". The lines are in [`trace-1-before.txt`](trace-1-before.txt) and [`trace-2-after.txt`](trace-2-after.txt).

### The qube's window

![Build of main: the nested X server is empty after the change](196-gdmain-2-after-change.png)

Build of `main`, after the change. The nested X server in the middle is empty: the qube's window is gone.

![PR build: the nested X server still shows the qube's window](196-gd196-2-after-change.png)

PR build, after the change. The qube's window is still shown in the nested X server.

### Normal use

The PR build was also run on the real `:0` session with xfwm4 and 4 workspaces. Switching workspaces keeps `qubes-guid` running. A maximized qube window stops at the 31-pixel panel: `Position: 0,55` and `1024x713`. The screenshot is [`196-regress-maximized-gd196.png`](196-regress-maximized-gd196.png).

## How the test was run

1. Both builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. Each was installed over the stock 4.3.20 set.
2. The bug state was produced on a nested X server, `Xephyr :17` at 800x560 on `:0`. On the shared `:0`, the GUI daemons of the other qubes would have seen the invalid properties too.
3. Xephyr ran as the desktop user with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so`, like the dom0 Xorg wrapper. `xorg-x11-server-Xephyr-21.1.23-3.fc41` was installed for the test and removed afterwards.
4. The installed `qubes-guid` was started for the test qube on `DISPLAY=:17`. It got the arguments that `qvm-start-daemon` uses, plus `-f`.
5. The root-window properties were set with `xprop -root -f ... 32c -set ...`. There is no window manager on `:17`, so they stay as set.
6. Afterwards the official RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

Two earlier attempts are not counted. Without the preloaded `shmoverride.so`, Xephyr couldn't host `qubes-guid`. Without `-noreset`, Xephyr dropped the root properties between `xprop` calls.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6 and dom0 kernel `6.18.64-1.qubes.fc41`.
- dom0 display: `xorg-x11-server-Xorg-21.1.23-3.fc41` with `xfwm4-4.18.0-4.fc41`.
- Kernel samepage merging (KSM) was off in dom0. Nothing in this test depends on timing or memory accounting.

## Files

- [`t196.log`](t196.log): the full log, with the script [`t196.sh`](t196.sh).
- `trace-*.txt` in [this folder](./): the before, after and regression parts of that log. [`traces.md`](traces.md) holds the same parts.
- `196-<build>-{1-before-change,2-after-change}.png` in [this folder](./): the screenshots before and after the change, for both builds.
- [`196-regress-maximized-gd196.png`](196-regress-maximized-gd196.png): the maximized window in the regression check.

The screenshots show the full dom0 screen.

## Not covered

A real window manager that produces this state. xfwm4 4.18 doesn't when it switches from 4 workspaces to 1, as the PR body says.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
