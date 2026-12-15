# qubes-core-agent-linux#707: printer applet only with the cups service, live in Debian 13 qubes on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/707, head `584cd3007b7d059bd4f973b4b7eed0bd27e5a354`.

In a Debian 13 GUI qube with the `cups` service off (the default), the `system-config-printer` tray applet (`applet.py`, about 39 MiB RSS) starts in every session today. With the PR's drop-in it doesn't start, and it starts again as soon as the `cups` service is enabled.

| Debian 13 AppVM, fresh template clone per build | `cups` off | `cups` on |
|---|---|---|
| `qubes-core-agent` 4.3.48 from `release4.3` | `applet.py` running, VmRSS 39324 kB | (not run) |
| 4.3.48 + this PR | not running; drop-in `AutostartCondition=if-exists /run/qubes-service/cups` present | `applet.py` running, VmRSS 39564 kB |

An earlier run against the template's official `qubes-core-agent 4.3.47-1+deb13u1` gave the same picture (applet running, 39376 kB), see `t707.log`.

## Setup and builds

- Template: official `qubes-template-debian-13-xfce-4.3.0-202609140233` (RPM signature checked, installed on this host for the test), with `system-config-printer 1.5.18-4` as shipped. Two fresh clones were made, one per build, each with an AppVM (no network).
- The PR's commit was cherry-picked onto `release4.3` (`ca9f081c`, applies cleanly). Debian packages for `release4.3` (`e1cf5585`) and for the backport were built with `dpkg-buildpackage` in a Debian trixie container with the Qubes R4.3 VM apt repository (`debb.sh`), and only `qubes-core-agent_4.3.48-1_amd64.deb` was installed in each template clone with `dpkg -i` (hashes in the log).
- In each AppVM, after the session started (25 s): `pgrep -af system-config-printer/applet.py`, `VmRSS`, and the drop-in file.
- dom0: Qubes OS 4.3.2, Xen 4.19.6, kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

- `t707c.log` (the run above), `t707.log` (earlier run against the official 4.3.47 package), `trace-*.txt`, `traces.md`, `t707c.sh`, `debb.sh`.
- No screenshots: the applet has no visible window or tray icon while there are no print jobs, so the process list is the evidence.

## Not covered

- Fedora templates (they don't install the applet by default).
- A remote CUPS setup through a user's own `~/.config/autostart` copy, which the PR keeps working by design.
