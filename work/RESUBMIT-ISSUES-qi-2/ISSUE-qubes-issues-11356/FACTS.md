# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11356 (bug:low, unchanged)

- Run: tracker 1629f91 `proofs/QubesOS__qubes-issues__11356/run11356.log` lines 11-38 (fold; `e2e-tr2a-gui` shown as `test-qube` 4 times, `/var/tmp/e2e-tr2a/out/` as `/var/tmp/out/` twice). Actual = lines 32-38. Real dom0 screen, shipped 4.3.20; other qubes' GUI daemons paused.
- xfwm4 4.18 did not produce the state: current body and QubesOS/qubes-gui-daemon#196.
- Screenshots dropped from the body; they are on the linked record.

## Round-2 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Links: tracker 1629f915500b7561a6b5d68c2b72567a628cf0f8 (origin/main), folder proofs/QubesOS__qubes-issues__11356 (README.md, run11356.log, screenshots/) and the raw log run11356.log directly. The captures are not embedded because both show the lab name of the test qube in window title bars.
- Visible error: run11356.log lines 32-37 (the six ErrorHandler lines). The exit status 1 comes from the wrapper's report on line 38 (`echo "qubes-guid exit status: $?"` in run11356.sh, proof README "How it was run").
- "xfwm4 4.18 didn't cause this when it went from four desktops to one": QubesOS/qubes-gui-daemon#196, regression table row "xfwm4 4.18 switching 4 to 1 desktops, 5 rounds | keeps running | keeps running".
- Paused daemons and the restore of both values: run11356.log lines 18 and 24-28; proof README "How it was run".
- Steps 2 and the restore sentence: `xprop -root <atom> <atom>` prints the named root properties; the run printed both values before and after (lines 13-14 and 21-22).

## Round-3 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Order of pause, writes, restore and resume: run11356.log lines 18-27 (SIGSTOP at 12:40:12 before both writes, restore at 12:40:16, resume at 12:40:18).
- Foreground daemon: run11356.log line 12 (`qubes-guid ... -f`); exit status and stderr: lines 31-38.
- Steps keep the published order. Why typing them one at a time also reproduces: qubes-gui-daemon v4.3.20 gui-daemon/xside.c lines 2608-2612 (any new root-window property value calls update_work_area()), line 716 (PropertyChangeMask on the root window), lines 479 and 508-511 (offset current_desktop * desktop_coordinates_size); tracker 552ea19c proofs/QubesOS__qubes-gui-daemon__196/trace-1-before.txt (_NET_CURRENT_DESKTOP set to 2 on its own, after the work area was one entry, and qubes-guid exited with BadValue, Value 0x8).
- "I don't know of a window manager that leaves these two root-window properties in this state on its own": proof README of this issue and tracker 552ea19c proofs/QubesOS__qubes-gui-daemon__196/README.md, "Not covered: A real window manager producing this state".
- Dropped: "any X client in dom0 can change them", "I set them with xprop", and the xfwm4 4.18 four-to-one result (no linked log).
- Restore note: step 2 prints the numbers with spaces (log line 13); xprop -set takes them without (log line 24).
- Round 4: the evidence sentence follows the proof README of this issue (run11356.sh starts the binary with `-f` and `; echo "qubes-guid exit status: $?"`, opens the window, runs both xprop commands, waits 4 s and restores both properties; the other qubes' qubes-guid paused with SIGSTOP and resumed after the restore).
