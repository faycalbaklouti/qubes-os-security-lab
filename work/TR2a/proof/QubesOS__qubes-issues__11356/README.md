# qubes-issues#11356: qubes-guid exits on a short _NET_WORKAREA, on the real dom0 screen, 2026-12-12

Issue: https://github.com/QubesOS/qubes-issues/issues/11356 (fix: QubesOS/qubes-gui-daemon#196, head `bd2b839cbe816bb15254ffb40c36cec220674ed1`).

On the real dom0 display (`:0`, xfwm4) of a bare-metal Qubes OS 4.3.2 machine, the issue's two `xprop` commands make
the shipped `qubes-guid` 4.3.20 exit with status 1 and its qube's window disappears. The `qubes-guid` from the PR's
package logs `Invalid _NET_WORKAREA property (window manager bug?)`, keeps the old work area, and the window stays.

| `qubes-guid` of the test qube | after the two `xprop` commands | qube window on screen |
|---|---|---|
| shipped `qubes-gui-daemon-4.3.20-1.fc41` (`/usr/bin/qubes-guid`, sha256 `dbc92861...`) | `ErrorHandler: BadValue` (`X_GetProperty`, value `0x8`), `qubes-guid exit status: 1` | gone |
| PR #196 package `qubes-gui-daemon-4.4.0-1.gd196.fc41` (its `qubes-guid`, sha256 `4a5ac251...`) | `Invalid _NET_WORKAREA property (window manager bug?)`, `Using old values`, still running | still shown |

Full-screen captures of dom0's root window (1024x768), before and after the commands:

| | before | after |
|---|---|---|
| shipped 4.3.20 | `screenshots/stock-4.3.20-1-before.png` | `screenshots/stock-4.3.20-2-after.png` (test window gone) |
| PR #196 | `screenshots/pr196-bd2b839-1-before.png` | `screenshots/pr196-bd2b839-2-after.png` (byte-identical to before) |

The other window on screen (KeePassXC with a dummy entry) belongs to another throwaway test qube.

## How it was run

- Machine: bare-metal Qubes OS 4.3.2, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, KSM off; `xfwm4-4.18.0-4.fc41`,
  `xorg-x11-server-Xorg-21.1.23-3.fc41`. Test qube `e2e-tr2a-gui` (fedora-44-xfce, `qubes-gui-agent-4.3.21-1.fc44`)
  showing one `xterm`.
- For each arm, `run11356.sh` (driver `all11356.sh`, run while holding the screen for exclusive use) stops the test qube's
  `qubes-guid`, starts the binary under test as the dom0 user with the same arguments `qvm-start-daemon` uses plus `-f`
  (`... ; echo "qubes-guid exit status: $?"`), opens the window, captures the screen (`shot.py`), runs
  `xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768` and
  `xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2`, waits 4 s, restores both properties to their
  original values, and captures the screen again. The second capture is taken after the restore, so the panel shows the
  normal desktop again. Full output: `run11356.log`.
- While the properties were wrong, the `qubes-guid` of every other running qube was paused (`SIGSTOP`) and resumed
  after the restore, so only the test qube's `qubes-guid` saw the bad values. All of them were still running afterwards.
- PR binary: the PR head built as a Fedora 41 RPM from `rpm_spec/gui-daemon.spec.in` (the PR targets `main`, so the package
  is 4.4.0); only its `/usr/bin/qubes-guid` was run, from `/var/tmp`. The installed package was not changed.
- `attempt1/` is an earlier run of the same test a few minutes before. It had the same result (window gone with 4.3.20, kept with the PR binary), but it read the
  exit status through `runuser` and reported `0`; this run reads it in the shell that runs `qubes-guid` directly and gets `1`.
- Cleanup: the test qube and all test files were removed.

## Not covered

- Which window managers set these properties inconsistent on their own. Here an X client set them directly, as in the issue.
- The PR package was not installed through `dnf`, and the regression cases from the PR's own table (3 entries, xfwm4
  changing the number of desktops) were not repeated here.
