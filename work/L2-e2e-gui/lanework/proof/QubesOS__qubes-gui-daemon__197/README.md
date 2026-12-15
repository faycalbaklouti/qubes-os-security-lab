# qubes-gui-daemon#197: vchan read events only on a full ring, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/197, head `aa2cd1409908` (tested unchanged), base `main` `4d8c2519`.

With the `main` RPM, dom0's `qubes-guid` takes one event-channel interrupt per pointer move it sends to a qube. With the PR RPM it takes none for pointer moves and about a tenth as many for key presses, and input still reaches the qube.

| dom0 `qubes-guid`, one PVH qube (`e2e-l2-app`) | `main` 4d8c251 RPM | PR aa2cd140 RPM |
|---|---|---|
| 3000 pointer moves (3 rounds): event-channel interrupts | 3073, 3100, 2997 | 0, 0, 0 |
| 3000 pointer moves: `qubes-guid` voluntary context switches | 3801, 3750, 3507 | 2769, 2786, 2788 |
| 500 key presses: event-channel interrupts | 1060 | 113 |
| 500 key presses: voluntary context switches | 1055 | 213 |
| all 500 `a` keys arrive in the qube's xterm | yes (`197-gdmain-typed.png`) | yes (`197-gd197-typed.png`) |

The PR body's table (from 4.3.20 rebuilds) gives 0 interrupts for 500 key presses; in this run with the `main`-based RPM it was 113. One run per build here, so treat the numbers as a check of direction, not a benchmark.

## How the test was run

- RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories): `4.4.0-1.gdmain` and `4.4.0-1.gd197`, installed over the stock 4.3.20 set and restored afterwards (official RPMs reinstalled, header SHA-256 match, `rpm -V` clean).
- For each build, the qube's `qubes-guid` was restarted with `qvm-start-daemon`; its event-channel IRQ line in `/proc/interrupts` (`evtchn:qubes-guid`) and the voluntary context switches in `/proc/<pid>/status` were read before and after each batch.
- Input was sent with XTEST (`xtest_input.py`) to a focused xterm in the qube: 3000 pointer moves inside the window, then 500 `a` key presses into `xterm -e cat`.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`, boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`. KSM is off in this dom0. Other test lanes were idle on the display but may have been running qubes, so the context-switch numbers include some noise.

## Files

`t197.log`, `197-gdmain-typed.png`, `197-gd197-typed.png` (full dom0 screen), `t197.sh`, `xtest_input.py`, `trace-*.txt`, `traces.md`.

## Not covered

HVM qubes with a stubdomain; a GUI domain other than dom0; CPU time (no saving is claimed).
