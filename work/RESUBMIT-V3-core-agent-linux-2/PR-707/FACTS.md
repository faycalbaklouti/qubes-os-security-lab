# Facts for the body of QubesOS/qubes-core-agent-linux#707

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026, from the final diff (commits 45cf8725
and 880380d0, tree 39816272) and the proof folder. Place: V visible, T bold Testing and verification fold, F plain
fold with decisive lines. The proof page link is written PROOF_URL. Kind and priority: perf:low (an unneeded process,
no security claim). No issue exists for this PR.

## What happens (V)
- The printer tray applet of system-config-printer (a Python process) starts at login in Debian qubes even when the
  cups service is disabled, which is the default, and no local CUPS runs. qubes-core-agent recommends
  system-config-printer, so Debian templates usually have it.

## Cause (V)
- control-printer-icon.sh is meant to hide the applet when cups is off, but systemd runs it only after cups.service
  starts (ExecStartPost). When the service is disabled, the script never runs.

## The change (V)
- A drop-in for the applet's autostart entry: start it only if /run/qubes-service/cups exists, the flag of the cups
  service. org.gnome.Evolution-alarm-notify.desktop does the same with the flag of evolution-data-server.
- With the cups service enabled, the applet starts as before. A user's own autostart copy of the entry still takes
  priority.
- A unit test (separate commit) installs the drop-ins and checks that qubes-session-autostart accepts the entry only
  when the flag exists.

## Verification (T: three to five plain sentences)
- Live: bare-metal Qubes OS 4.3.2, official debian-13-xfce template with system-config-printer 1.5.18-4, Debian
  packages of qubes-core-agent 4.3.48 built from release4.3 with and without the drop-in; the applet was checked 25 s
  after the session started.
- Without the drop-in and cups off: applet.py running (VmRSS 39324 kB). With the drop-in and cups off: not running.
  With the drop-in and cups on: running (VmRSS 39564 kB).
- The drop-in is the same file, byte for byte, as on the earlier head of this PR on the same base commit, which is
  what the live run used.
- `./run-tests` and CI's shellcheck line pass on each commit; the new test fails on main without the drop-in.
- Not run: Fedora templates (they don't install system-config-printer by default).
- Full logs: PROOF_URL

## Decisive lines (F, one fold per run)
Without the drop-in, cups off:
```
   [base-cupsoff] drop-in: cat: /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf: No such file or directory
   [base-cupsoff] applet processes: 912 /usr/bin/python3 /usr/share/system-config-printer/applet.py
```
With the drop-in, cups off:
```
   [pr-cupsoff] drop-in: [Desktop Entry] AutostartCondition=if-exists /run/qubes-service/cups
   [pr-cupsoff] applet processes:
```
With the drop-in, cups on:
```
   [pr-cupson] cups service: on; /run/qubes-service/cups: /run/qubes-service/cups
   [pr-cupson] applet processes: 907 /usr/bin/python3 /usr/share/system-config-printer/applet.py
```
Unit test, the test commit alone on main and then the series:
```
test_00_print_applet_needs_cups_service (qubesagent.test_autostart_dropins.TestAutostartDropins.test_00_print_applet_needs_cups_service) ... FAIL
Ran 36 tests in 0.351s
OK
```

## Not for the body
- Model names, lane names, lab host names, KSM state. The RSS numbers only in the fold, not as a saving claim.
