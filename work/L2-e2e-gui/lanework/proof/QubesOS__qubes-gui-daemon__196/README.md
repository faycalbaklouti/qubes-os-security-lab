# qubes-gui-daemon#196: read _NET_WORKAREA from its start, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/196, head `bd2b839cbe816bb15254ffb40c36cec220674ed1` (tested unchanged), base `main` `4d8c2519`.

`qubes-guid` reads `_NET_WORKAREA` starting at the current desktop's entry. If `_NET_CURRENT_DESKTOP` points past the end of that property (a window-manager bug state), the X server answers `BadValue` and `qubes-guid` exits, taking all of that qube's windows with it. With the PR it logs "Invalid _NET_WORKAREA property", keeps the old work area and keeps running.

| X screen with `_NET_WORKAREA` = 1 entry, then `_NET_CURRENT_DESKTOP` set to 2 | `main` 4d8c251 RPM | PR bd2b839c RPM |
|---|---|---|
| `qubes-guid` for the test qube | exits: `ErrorHandler: BadValue (integer parameter out of range for operation)`, `Major opcode: 20 (X_GetProperty)` | keeps running, logs `nitems 4 (expected 12)` and "Using old values" |
| the qube's window | gone (`196-gdmain-2-after-change.png`) | still shown (`196-gd196-2-after-change.png`) |

Regression with the PR build on the real `:0` session (xfwm4, 4 workspaces): switching workspaces keeps `qubes-guid` running, and a maximized qube window stops at the 31-pixel panel (`Position: 0,55`, `1024x713`; `196-regress-maximized-gd196.png`).

## How the test was run

- To keep the stock exit from killing other qubes' GUI daemons on the shared `:0`, the bug state was produced on a nested X server: `Xephyr :17` (800x560) on `:0`, run as the desktop user with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so` like dom0's Xorg wrapper. `xorg-x11-server-Xephyr-21.1.23-3.fc41` was installed for the test and removed afterwards.
- `qubes-guid` (installed RPM) for the qube `e2e-l2-app` was started on `DISPLAY=:17` with the same arguments `qvm-start-daemon` uses, plus `-f`. Root-window properties were set with `xprop -root -f ... 32c -set ...`; there is no window manager on `:17`, so they stay as set.
- Builds: RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories), installed over the stock 4.3.20 set and restored afterwards (official RPMs reinstalled, header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `xfwm4-4.18.0-4.fc41`. KSM is off in this dom0.

## Files

`t196.log`, the before/after screenshots for both builds (`196-<build>-{1-before-change,2-after-change}.png`, full dom0 screen), `196-regress-maximized-gd196.png`, `trace-*.txt`, `traces.md`, `t196.sh`. Two earlier attempts are not counted: without the preloaded `shmoverride.so` Xephyr couldn't host `qubes-guid`, and without `-noreset` Xephyr dropped the root properties between `xprop` calls.

## Not covered

A real window manager producing this state; xfwm4 4.18 switching from 4 to 1 workspaces doesn't (PR body).
