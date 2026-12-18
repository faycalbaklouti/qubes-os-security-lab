# qubes-gui-agent-linux#280: with the PR, the qube's Xorg used about half the CPU for the same GTK load

With the PR, the qube's Xorg used about half the CPU time for the same GTK repaint load. All tested window types displayed normally in dom0. This rerun installed the agent the way it ships, as Fedora 44 RPMs built from the PR head and from its base `2ff799ab`. It repeated the CPU check from the PR's linked results with one GTK load, on bare-metal Qubes OS 4.3.2. The raw output is in [`t280.log`](t280.log).

Pull request: [QubesOS/qubes-gui-agent-linux#280](https://github.com/QubesOS/qubes-gui-agent-linux/pull/280), open on 18 December 2026. This page covers head `595931b12e8f82f4a19df717b8c04ebfaa9ab07b`, tested unchanged. The pull request now has head `99f6d81e`. A later record tests that revision on Fedora 44 and Debian 13: [QubesOS__qubes-gui-agent-linux__280-v3](../QubesOS__qubes-gui-agent-linux__280-v3/README.md).

## Result

The load was a 30 fps GTK repaint of a 480x320 area in the test qube, 20 s per round. CPU time is the utime+stime of the qube's Xorg from `/proc/<Xorg>/stat`, in ticks of 10 ms.

| | base `2ff799a` | PR |
|---|---|---|
| qube Xorg CPU, 3 rounds | 32 / 37 / 30 (1.5-1.8% of a CPU) | 18 / 17 / 17 (0.8-0.9%) |
| windows on dom0 | normal xterm, GTK window, RGBA-visual GTK window, tray icon, xterm Ctrl+click menu (override-redirect) | same set, same look |

The base build is `qubes-gui-agent-4.4.2-1.gamain` and the PR build is `qubes-gui-agent-4.4.2-1.ga280`. The loaded `dummyqbs_drv.so` hash and three rounds per build, base first, from [`trace-1-before.txt`](trace-1-before.txt) and [`trace-2-after.txt`](trace-2-after.txt):

```text
42a83a8930503f986edc49b1405b15f6dbdf87fcf116a2b36169c53cd63ddf35  /usr/lib64/xorg/modules/drivers/dummyqbs_drv.so
   round 1: qube Xorg CPU over 20 s of 30 fps GTK repaint: 32 ticks (1.6% of one CPU)
   round 2: qube Xorg CPU over 20 s of 30 fps GTK repaint: 37 ticks (1.8% of one CPU)
   round 3: qube Xorg CPU over 20 s of 30 fps GTK repaint: 30 ticks (1.5% of one CPU)
```

```text
4eb411d5d3965aa9b3e9cdf193e8b3821b37d91feb271394369231dd31f821a1  /usr/lib64/xorg/modules/drivers/dummyqbs_drv.so
   round 1: qube Xorg CPU over 20 s of 30 fps GTK repaint: 18 ticks (.9% of one CPU)
   round 2: qube Xorg CPU over 20 s of 30 fps GTK repaint: 17 ticks (.8% of one CPU)
   round 3: qube Xorg CPU over 20 s of 30 fps GTK repaint: 17 ticks (.8% of one CPU)
```

The screenshots show the full dom0 screen with all five window types open: [`280-gamain-windows.png`](280-gamain-windows.png) with the base build and [`280-ga280-windows.png`](280-ga280-windows.png) with the PR. The screen recording of the run is `280-screen-recording-4x.mp4` / `.gif`.

## How the test was run

- The template is a clone of fedora-44-xfce with the base RPMs installed (`qubes-gui-agent`, `qubes-gui-agent-xfce`, `pipewire-qubes` 4.4.2 from `main` 2ff799a). The test AppVM is based on it and has no network.
- For the PR run, the PR RPMs were installed in the AppVM's non-persistent root with `rpm -Uvh --oldpackage`, and `qubes-gui-agent` was restarted. Then dom0's `qubes-guid` for the qube was restarted with `qvm-start-daemon`.
- The RPMs were built from `rpm_spec/gui-agent.spec.in` in a Fedora 44 container with the Qubes R4.3 VM repositories and `qubes-gui-common-devel` 4.4.0. The build script, `rpmb.sh`, is not included in this folder.
- The test load is [`l2e_gtkload.py`](l2e_gtkload.py), and [`lib.sh`](lib.sh) holds the shared helpers.

## Environment

- dom0: stock `qubes-gui-daemon-4.3.20-1.fc41`, Xen `4.19.6-7`, kernel `6.18.64-1.qubes.fc41`, on bare metal.
- KSM is off in this dom0, so it doesn't change the CPU time measured here.
- The dom0 screen was on (screensaver and DPMS disabled for the run).

## Not covered

- Only one load (GTK repaint). The PR's linked results also cover a terminal and Firefox. No grant counting in this rerun.
- Other templates, Qubes 4.4, real GPUs.
- Only three 20 s rounds per build, with 10 ms CPU ticks.

## Files

- [`t280.log`](t280.log): the whole run with both builds.
- [`trace-1-before.txt`](trace-1-before.txt), [`trace-2-after.txt`](trace-2-after.txt) and [`traces.md`](traces.md): the two runs as files and in folded blocks.
- [`280-gamain-windows.png`](280-gamain-windows.png) and [`280-ga280-windows.png`](280-ga280-windows.png): the full dom0 screen with the five window types. Notifications and windows of other tests on the same machine are visible too.
- `280-screen-recording-4x.mp4` and `280-screen-recording-4x.gif`: the screen recording of the run at four times the speed.
- [`l2e_gtkload.py`](l2e_gtkload.py) and [`lib.sh`](lib.sh): the test load and the helpers.
- [`tested-paragraph.md`](tested-paragraph.md): the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
