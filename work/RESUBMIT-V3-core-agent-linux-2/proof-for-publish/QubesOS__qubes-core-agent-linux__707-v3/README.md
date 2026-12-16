# The printer applet starts only with the cups service (QubesOS/qubes-core-agent-linux#707)

In Debian qubes the printer tray applet starts at login even when the cups service is off. This branch adds an autostart drop-in that starts it only when the service is on, and a unit test for it.

## The change

Two commits on main `573c5c05`:

| Commit | What | Tree |
|---|---|---|
| `45cf8725` | `autostart-dropins/print-applet.desktop`: `AutostartCondition=if-exists /run/qubes-service/cups` | `257c4907` |
| `880380d0` | `qubesagent/test_autostart_dropins.py` and its RPM `%files` line | `39816272` |

The drop-in file is blob `ae77f0165b9b84845c963024fd5f00ecf3983eaf`, the same bytes as the file of the earlier head
`584cd300` of this pull request. The packaging lines that install drop-ins are unchanged, and main has not moved
since. So the live run below is the run of this runtime change. The patches are in `patch/`.

## Live run in Debian 13 qubes

The live run has its own [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c924e65f28ffe6fb25bda410624b6d7775b19dd/proofs/QubesOS__qubes-core-agent-linux__707/README.md). It used bare-metal Qubes OS 4.3.2, the
official debian-13-xfce template with system-config-printer 1.5.18-4, and Debian packages built with
`dpkg-buildpackage` from release4.3 with and without the drop-in. The applet was checked 25 s after the session
started.

| Package in the template | cups off | cups on |
|---|---|---|
| qubes-core-agent 4.3.48 from release4.3 | `applet.py` running, VmRSS 39324 kB | not run |
| 4.3.48 + the drop-in | not running, drop-in present | `applet.py` running, VmRSS 39564 kB |

The traces are [trace-1-before.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c924e65f28ffe6fb25bda410624b6d7775b19dd/proofs/QubesOS__qubes-core-agent-linux__707/trace-1-before.txt), [trace-2-after.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c924e65f28ffe6fb25bda410624b6d7775b19dd/proofs/QubesOS__qubes-core-agent-linux__707/trace-2-after.txt) and
[trace-3-regression.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6c924e65f28ffe6fb25bda410624b6d7775b19dd/proofs/QubesOS__qubes-core-agent-linux__707/trace-3-regression.txt).

## Repository checks

`./run-tests` and CI's shellcheck line in a Fedora 44 container, logs in `logs/ci/`:

| Tree | ./run-tests | shellcheck |
|---|---|---|
| main `573c5c05` | 35 tests OK | clean, 113 files |
| the drop-in alone (`45cf8725`) | 35 tests OK | clean |
| the series (`880380d0`) | 36 tests OK, the new test passes | clean |
| the test alone on main | the new test fails | clean |

## Not covered

- Fedora templates, which don't install system-config-printer by default.
- A remote CUPS setup through a user's own `~/.config/autostart` copy of the entry. That copy has priority over the
  system entry and its drop-ins, so it keeps starting the applet.

Written with AI assistance: AI models wrote the change, the test and this page and ran the live run and the repository's checks, with nothing checked by hand.
