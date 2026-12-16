# qubes-issues#11356: with the PR, a short `_NET_WORKAREA` no longer makes qubes-guid exit

The shipped GUI daemon of a qube exits when two commands from the issue set an inconsistent work area on the dom0 root window, and the qube's window disappears from the screen. The daemon built from the pull request logs a warning and keeps its old work area, so the window stays. Both ran on the real dom0 display (`:0`, xfwm4) of Qubes OS 4.3.2 on physical hardware on 12 December 2026. The full log is [`run11356.log`](run11356.log).

Issue: [QubesOS/qubes-issues#11356](https://github.com/QubesOS/qubes-issues/issues/11356). Fix: [QubesOS/qubes-gui-daemon#196](https://github.com/QubesOS/qubes-gui-daemon/pull/196). The test used its head `bd2b839cbe816bb15254ffb40c36cec220674ed1`. The same PR was also tested with installed RPMs in the [record for QubesOS/qubes-gui-daemon#196](../QubesOS__qubes-gui-daemon__196/README.md).

## Result

The test qube showed one `xterm`. Each build of `qubes-guid` was started for that qube by hand. Then the two commands set a four-value `_NET_WORKAREA` and a current desktop of 2 on the root window.

| Build | After the two commands |
|---|---|
| Shipped 4.3.20 | `ErrorHandler: BadValue` (`X_GetProperty`, value `0x8`), then `qubes-guid exit status: 1`. The window is gone. |
| PR #196 | `Invalid _NET_WORKAREA property (window manager bug?)`, then `Using old values`. The daemon keeps running, and the window is still shown. |

The shipped build is `qubes-gui-daemon-4.3.20-1.fc41`. Its `/usr/bin/qubes-guid` has sha256 `dbc92861...`. The PR build is the package `qubes-gui-daemon-4.4.0-1.gd196.fc41`. Its `qubes-guid` has sha256 `4a5ac251...`.

### Screenshots

Full-screen captures of dom0's root window (1024x768). The other window on screen (KeePassXC with a dummy entry) belongs to another throwaway test qube.

![Full dom0 screen with only the KeePassXC window](screenshots/stock-4.3.20-2-after.png)

Shipped 4.3.20, after the two commands. The test window is gone.

![Full dom0 screen with the test xterm in front of KeePassXC](screenshots/pr196-bd2b839-2-after.png)

PR #196, after the two commands. The window is still there, and this capture is byte-identical to the one taken before the commands.

The captures before the commands are [`screenshots/stock-4.3.20-1-before.png`](screenshots/stock-4.3.20-1-before.png) and [`screenshots/pr196-bd2b839-1-before.png`](screenshots/pr196-bd2b839-1-before.png).

## How it was run

1. [`run11356.sh`](run11356.sh), started by the driver [`all11356.sh`](all11356.sh), ran while holding the screen for exclusive use.
2. For each build it stops the test qube's `qubes-guid`. Then it starts the binary under test as the dom0 user, with the arguments that `qvm-start-daemon` uses plus `-f`. The command ends in `... ; echo "qubes-guid exit status: $?"`.
3. It opens the window and captures the screen with [`shot.py`](shot.py).
4. It runs `xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768` and `xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2`, waits 4 s, and restores both properties to their original values.
5. It captures the screen again. This second capture is taken after the restore, so the panel shows the normal desktop again.

While the properties were wrong, the `qubes-guid` of every other running qube was paused with `SIGSTOP` and resumed after the restore. So only the test qube's daemon saw the bad values, and all the others were still running afterwards.

The PR binary is the PR head built as a Fedora 41 RPM from `rpm_spec/gui-daemon.spec.in`. The PR targets `main`, so the package is 4.4.0. Only its `/usr/bin/qubes-guid` was run, from `/var/tmp`. The installed package was not changed.

[`attempt1/`](attempt1/) is an earlier run of the same test a few minutes before. It had the same result (window gone with 4.3.20, kept with the PR binary), but it read the exit status through `runuser` and reported `0`. This run reads it in the shell that runs `qubes-guid` directly and gets `1`.

The test qube and all test files were removed at the end.

## Environment

- Qubes OS 4.3.2 on physical hardware, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6.
- dom0 display: `xfwm4-4.18.0-4.fc41` and `xorg-x11-server-Xorg-21.1.23-3.fc41`.
- Test qube: a throwaway qube on the `fedora-44-xfce` template with `qubes-gui-agent-4.3.21-1.fc44`.
- Kernel samepage merging (KSM) was off. Nothing in this test depends on timing or memory accounting.

## Files

- [`run11356.log`](run11356.log): the full log, with package versions, binary hashes, both runs and the daemon stderr of each.
- [`run11356.sh`](run11356.sh) and its driver [`all11356.sh`](all11356.sh): the test.
- [`shot.py`](shot.py): the screen capture.
- [`screenshots/`](screenshots/): the four full-screen captures.
- [`attempt1/run11356-attempt1.log`](attempt1/run11356-attempt1.log): the earlier run.

## Not covered

- Which window managers set these properties inconsistently on their own. Here an X client set them directly, as in the issue.
- The PR package was not installed through `dnf`, and the regression cases from the table in the PR body (3 entries, xfwm4 changing the number of desktops) were not repeated here.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11356 -->
## Models used for each step of QubesOS/qubes-issues#11356

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record of the finder) |
| verification | Claude Opus 5.5 (the 12 Dec run on the dom0 display), with earlier advisory review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon |
| review | Claude Opus 5.5 (earlier judge); this rework: plan and prose council by GPT 6.3 Astra (rounds 1 to 3) |
| text | Claude Opus 5.5 (prose_writer.py clean-context writer, then lane edits by Claude Opus 5.5), cuts by GPT 6.3 Astra; earlier versions Claude Opus 5.5 |
| kind judgement | unknown (original tag); kept [bug:low] by Claude Opus 5.5 in this lane, not disputed by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-issues#11356 -->
