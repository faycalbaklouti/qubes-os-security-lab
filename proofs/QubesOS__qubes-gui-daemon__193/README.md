# qubes-gui-daemon#193: WM-managed windows stay non-override-redirect, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/193, head `63761e0a605abae5f6953e249faac4764a43d88d` (tested unchanged), base `main` `4d8c2519`.

A qube can get `qubes-guid` to turn on `override_redirect` for a window that xfwm4 still keeps in its frame. The window then covers the `[qube-name]` title bar and the coloured frame on three sides, leaving only a thin band of the qube's colour at the top. With the PR, the window stays managed and the frame and name stay visible.

| 5 trials per build, qube window resized to 400x300 / 600x450 / fullscreen while framed | `main` 4d8c251 RPM | PR 63761e0a RPM |
|---|---|---|
| framed window with `override_redirect=1` (BAD) | 5/5 | 0/5 |
| title-bar band covered by the qube's pixels (600x450 case) | 70.8% | 0.0% |
| screenshot of the 600x450 state | `193-gdmain-t0-C-600x450.png`: green qube area over the title, no name | `193-gd193-t0-C-600x450.png`: normal frame with `[e2e-l2-app] t42-193-gd193-0` |

Regression with the PR build and the qube's normal GUI agent: an xterm is managed normally (`193-regress-managed.png`), and its Ctrl+click menu, a real override-redirect window, still opens on top (`193-regress-or-menu.png`, override-redirect window `218x430` listed in `t193r.log`).

## How the test works

- Lab assistance, same harness as Trace 42/43 (`t42_guest_icccm.c`, `t42_dom0_measure.py`, unchanged; the guest binary was rebuilt bit-identical, sha256 `83129ced...`): inside the throwaway qube `qubes-gui-agent` is stopped and `t42_guest_icccm` speaks the GUI protocol over the real vchan and grant pages, painting its windows green. That stands in for a compromised qube. `qubes.SetMonitorLayout` is stubbed in the qube so `qvm-start-daemon` doesn't wait for the stopped agent.
- In dom0, `qubes-guid` is started the normal way by `/usr/bin/qvm-start-daemon <qube>` from the installed RPM; the measurement script reads X11 window state (`override_redirect`, frame, `_NET_FRAME_EXTENTS`) and counts pixels in the title band and borders on `:0`.
- Builds: RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories): `qubes-gui-daemon-4.4.0-1.gdmain.fc41` and `...gd193.fc41`, installed over the stock 4.3.20 set and restored afterwards (official 4.3.20 RPMs reinstalled, header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7`, dom0 kernel `6.18.64-1.qubes.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `xfwm4-4.18.0-4.fc41`, screen 1024x768 with a 31-pixel top panel. Qube `e2e-l2-app` (fedora-44-xfce, no network). KSM is off in this dom0. Package freshness against `current` + `security-testing` was not checked.

## Files

`t193.log` (before and after), `t193r.log` (regression), `trace-*.txt`, `traces.md`, the four t0 screenshots per build (`193-<build>-t0-{0-normal,B-400x300,C-600x450,D-fullscreen}.png`), the two regression screenshots, `t42_guest_icccm.c`, `t42_dom0_measure.py`, `t193.sh`, `t193r.sh`. Screenshots are the full dom0 screen; other test lanes' windows share it.

## Not covered

Other window managers (the PR body has awesome under Xvfb), KDE, a GUI domain other than dom0.
