# qubes-gui-agent-linux#280: dummyqbs grant-shares only window pixmaps, RPM rerun on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-agent-linux/pull/280, head `595931b12e8f82f4a19df717b8c04ebfaa9ab07b` (tested unchanged).

This rerun installs the agent the way it ships (Fedora 44 RPMs built from the PR head and from its base `2ff799ab`) and repeats the CPU check from the PR's linked results with one GTK load. The qube's Xorg used about half the CPU with the PR, and every window type still shows normally in dom0.

| Qube `e2e-l2-ga`, 30 fps GTK repaint of a 480x320 area, 20 s | base `2ff799a` (`qubes-gui-agent-4.4.2-1.gamain`) | PR (`qubes-gui-agent-4.4.2-1.ga280`) |
|---|---|---|
| qube Xorg CPU, 3 rounds (`/proc/<Xorg>/stat` utime+stime, ticks of 10 ms) | 32 / 37 / 30 (1.5-1.8% of a CPU) | 18 / 17 / 17 (0.8-0.9%) |
| windows on dom0 | normal xterm, GTK window, RGBA-visual GTK window, tray icon, xterm Ctrl+click menu (override-redirect) | same set, same look |

Screenshots (full dom0 screen) with all five window types open: `280-gamain-windows.png`, `280-ga280-windows.png`. The screen recording of the run is `280-screen-recording-4x.mp4` / `.gif`.

## Setup

- Template `e2e-l2-tpl`: clone of fedora-44-xfce with the base RPMs (`qubes-gui-agent`, `qubes-gui-agent-xfce`, `pipewire-qubes` 4.4.2 from `main` 2ff799a) installed; AppVM `e2e-l2-ga` on it, no network.
- For the PR run, the PR's RPMs were installed into the AppVM's (non-persistent) root with `rpm -Uvh --oldpackage`, `qubes-gui-agent` was restarted, and dom0's `qubes-guid` for the qube was restarted with `qvm-start-daemon`. The `dummyqbs_drv.so` hash in the log shows which driver ran.
- RPMs were built from `rpm_spec/gui-agent.spec.in` in a Fedora 44 container with the Qubes R4.3 VM repositories and `qubes-gui-common-devel` 4.4.0 (`rpmb.sh`).
- dom0: stock `qubes-gui-daemon-4.3.20-1.fc41`, Xen `4.19.6-7`, kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0. The dom0 screen was on (screensaver and DPMS disabled for the run).

## Not covered

- Only one load (GTK repaint); the PR's linked results also cover a terminal and Firefox. No grant counting in this rerun.
- Other templates, Qubes 4.4, real GPUs.
- Small numbers: three 20 s rounds per build; CPU ticks have 10 ms resolution.
