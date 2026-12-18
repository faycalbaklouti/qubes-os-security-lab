# qubes-core-agent-linux#707, earlier head `584cd300`: the printer applet starts only with the cups service

The printer tray applet starts with the desktop session in a Debian 13 app qube with the 4.3.48 agent, although the printing service is off by default. The applet is `applet.py` from `system-config-printer` and takes about 39 MiB RSS. With the drop-in from head `584cd300` of the pull request, it doesn't start while the `cups` service is off. With the service on, it was running when checked 25 s after the session started.

[QubesOS/qubes-core-agent-linux#707](https://github.com/QubesOS/qubes-core-agent-linux/pull/707) is open on 18 December 2026. It was revised on 16 December 2026 to head `72e69b71`, with the drop-in and a unit test in separate commits. The [record of that revision](../QubesOS__qubes-core-agent-linux__707-v3/README.md), which the PR description links, shows that the drop-in has the same bytes as in the head tested here.

## Result

Each build of `qubes-core-agent` ran in a Debian 13 app qube, on a fresh template clone.

| Agent in the template | `cups` off | `cups` on |
|---|---|---|
| 4.3.48, from `release4.3` | **running**, VmRSS 39324 kB | (not run) |
| 4.3.48 + this PR | not running; drop-in present | running, VmRSS 39564 kB |

The drop-in is the line `AutostartCondition=if-exists /run/qubes-service/cups`.

With the template's official `qubes-core-agent 4.3.47-1+deb13u1`, an earlier run found the applet running with 39376 kB ([`t707.log`](t707.log)). That log also has both runs with the PR: not running with `cups` off, and running with 39452 kB with `cups` on.

Raw logs: [`traces.md`](traces.md) holds the run in the table as folded blocks. The same steps are in four files: [setup](trace-0-setup.txt), [4.3.48 with `cups` off](trace-1-before.txt), [with the PR and `cups` off](trace-2-after.txt) and [with the PR and `cups` on](trace-3-regression.txt). The console log of that run, [`t707c.log`](t707c.log), stops after the 4.3.48 part.

## How it was tested

Tested PR head: `584cd3007b7d059bd4f973b4b7eed0bd27e5a354`. Its commit was cherry-picked onto `release4.3` (`ca9f081c`, applies cleanly).

1. Debian packages were built for `release4.3` (`e1cf5585`) and for the backport. The build ran `dpkg-buildpackage` in a Debian trixie container with the Qubes R4.3 VM apt repository ([`debb.sh`](debb.sh)).
2. Two fresh clones of the template were made, one per build, each with an app qube without network.
3. Only `qubes-core-agent_4.3.48-1_amd64.deb` was installed in each template clone, with `dpkg -i`. The hashes are in the log.
4. In each app qube, 25 s after the session started, [`t707c.sh`](t707c.sh) recorded the output of `pgrep -af system-config-printer/applet.py`, the VmRSS of the applet and the drop-in file.

With no print jobs, the applet shows no window or tray icon, so the evidence is the process list, not screenshots.

## Environment

- Template: the official `qubes-template-debian-13-xfce-4.3.0-202609140233`, with `system-config-printer 1.5.18-4` as shipped. Its RPM signature was checked, and it was installed on this host for the test.
- dom0: bare-metal Qubes OS 4.3.2, Xen 4.19.6, kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Not covered

- Fedora templates. They don't install the applet by default.
- A remote CUPS setup through a user's own `~/.config/autostart` copy, which the PR keeps working by design.

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
