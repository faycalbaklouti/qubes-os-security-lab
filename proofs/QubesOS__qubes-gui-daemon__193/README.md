# qubes-gui-daemon#193: with the PR, a qube can no longer cover the title bar and frame of its own window

A malicious qube can make its window cover the title bar that names the qube, and the colored frame on three sides. dom0 draws both so that the user can tell which qube a window belongs to. With the pull request the window stays managed, and the frame and the name stay visible.

This was shown on physical hardware with Qubes OS 4.3.2 and xfwm4, the default window manager. The framed window got `override_redirect=1` in 5 of 5 trials with a build of `main`, and in 0 of 5 with the PR build. A test program took the place of the GUI agent in the qube, as a compromised qube could. The full log is [`t193.log`](t193.log).

Pull request: [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193), for issue [QubesOS/qubes-issues#11351](https://github.com/QubesOS/qubes-issues/issues/11351). The test used its head `63761e0a605abae5f6953e249faac4764a43d88d` unchanged. Its base is `main` at `4d8c2519`.

## Result

The qube gets `qubes-guid` to turn on `override_redirect` for a window that xfwm4 still keeps in its frame. The window then covers the `[qube-name]` title bar and the colored frame on three sides. Only a thin band in the qube's color stays visible at the top.

Two RPM builds ran 5 trials each: `main` at 4d8c251 and the PR head 63761e0a. In the first trial the framed window was resized to 400x300, to 600x450 and to full screen. The other four trials repeated only the 600x450 case. A trial counts when the framed window has `override_redirect=1`, which the log marks as BAD.

| Measured | `main` | PR |
|---|---|---|
| Trials in which the framed window became override-redirect | 5/5 | 0/5 |
| Title-bar band covered by pixels of the qube, 600x450 case | 70.8% | 0.0% |

![Build of main: the green test window covers its own title bar](193-gdmain-t0-C-600x450.png)

Build of `main`, 600x450 case. The green rectangle is the test window. The qube's green area lies over the title bar, and no qube name is shown.

![PR build: the green test window has its normal frame and title bar](193-gd193-t0-C-600x450.png)

PR build, same case. The window has its normal frame, with the qube name and the window title in the title bar.

With the PR build and the qube's normal GUI agent, an xterm is managed normally ([`193-regress-managed.png`](193-regress-managed.png)). Its Ctrl+click menu is a real override-redirect window, and it still opens on top ([`193-regress-or-menu.png`](193-regress-or-menu.png)). [`t193r.log`](t193r.log) lists that window as `218x430`.

## How the test works

The test is assisted: a test program plays the part of the compromised qube.

1. Inside the throwaway qube, `qubes-gui-agent` is stopped. The test program `t42_guest_icccm` speaks the GUI protocol over the real vchan and grant pages and paints its windows green.
2. `qubes.SetMonitorLayout` is stubbed in the qube, so that `qvm-start-daemon` doesn't wait for the stopped agent.
3. In dom0, `qubes-guid` is started the normal way by `/usr/bin/qvm-start-daemon <qube>` from the installed RPM.
4. The measurement script reads the X11 state of the window: `override_redirect`, the frame and `_NET_FRAME_EXTENTS`. It also counts pixels in the title band and the borders on `:0`.

The harness is the same as in traces [42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) and [43](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt), unchanged: [`t42_guest_icccm.c`](t42_guest_icccm.c) and [`t42_dom0_measure.py`](t42_dom0_measure.py). The guest binary was rebuilt bit-identical, sha256 `83129ced...`.

Both builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. They are `qubes-gui-daemon-4.4.0-1.gdmain.fc41` and `...gd193.fc41`. Each was installed over the stock 4.3.20 set. Afterwards the official 4.3.20 RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen `4.19.6-7` and dom0 kernel `6.18.64-1.qubes.fc41`.
- dom0 display: `xorg-x11-server-Xorg-21.1.23-3.fc41` with `xfwm4-4.18.0-4.fc41`. The screen is 1024x768 with a 31-pixel top panel.
- Test qube: a throwaway qube on the `fedora-44-xfce` template, with no network.
- Kernel samepage merging (KSM) was off in dom0. Nothing in this test depends on timing or memory accounting.
- This run did not check the dom0 packages against the `current` and `security-testing` repositories.

## Files

- [`t193.log`](t193.log): the before and after runs.
- [`t193r.log`](t193r.log): the regression run.
- `trace-*.txt` in [this folder](./): the before, after and regression parts of those logs. [`traces.md`](traces.md) holds the same parts.
- `193-<build>-t0-{0-normal,B-400x300,C-600x450,D-fullscreen}.png` in [this folder](./): the four screenshots of the first trial of each build.
- [`193-regress-managed.png`](193-regress-managed.png) and [`193-regress-or-menu.png`](193-regress-or-menu.png): the two regression screenshots.
- [`t193.sh`](t193.sh) and [`t193r.sh`](t193r.sh): the test scripts.

The screenshots show the full dom0 screen. Windows of other tests share it.

## Not covered

- Other window managers. The PR body reports a test under Xvfb with the awesome window manager.
- KDE.
- An interface qube other than dom0, such as `sys-gui`.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
