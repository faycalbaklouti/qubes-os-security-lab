# `qubes-run-x11vnc` with `-localhost`, container check: x11vnc listened only on loopback

The script that starts x11vnc for sys-gui-vnc made x11vnc listen on every address, with no password, in a container test with real x11vnc and Xvfb. A client on a non-loopback address got a VNC session. With the two-line patch, x11vnc listened only on 127.0.0.1 and ::1, and a loopback client, the path `qubes.ConnectTCP` uses, still connected. The raw output is in [`before-after-x11vnc.log`](before-after-x11vnc.log) and the patch is [`patch.diff`](patch.diff).

A later live check in a sys-gui-vnc-style qube covers the `-localhost` line: [QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live](../QubesOS__qubes-gui-agent-linux__x11vnc-localhost-live/README.md). No pull request was opened. The change is hardening, not a security fix, and no user has reported the problem, so it stays in this tracker.

## Result

| Check | Stock | Patched |
|---|---|---|
| listening sockets | all addresses | loopback only |
| non-loopback connect | accepted, no password | refused |
| loopback connect | accepted | accepted |
| unclean restart | custom xorg.conf replaced | custom xorg.conf kept |

Stock is `2ff799a`, and patched is the same with the 2-line patch.

- Listening sockets (`ss -tlnp`): `0.0.0.0:5900` and `[::]:5900` with stock, and `127.0.0.1:5900` and `[::1]:5900` with the patch.
- Non-loopback connect (`10.0.2.100:5900`): accepted with stock (`RFB 003.008`, `sec_types=[1, 1]` = None), and refused with the patch (`ConnectionRefusedError`).
- Loopback connect (`127.0.0.1:5900`, the `qubes.ConnectTCP` path): accepted (`RFB 003.008`) with both.
- Unclean restart (`pre` -> `pre` -> `post`): stock overwrote `/etc/X11/xorg.conf` (`Section "Module"`), and the patch kept the custom `/etc/X11/xorg.conf` (`CustomAdminXorgConf`).

The last row is the backup guard. With the patch, the start script backs up a custom `/etc/X11/xorg.conf` only if no backup exists, so a second start without a stop preserves it.

## Scope

- By default `sys-gui-vnc` (`qvm/sys-gui-vnc.sls`) sets `netvm: ""`. So unauthenticated external VNC exposure only happens if an administrator attaches a NetVM to `sys-gui-vnc`. The live check later showed that a NetVM alone is not enough: the qube's own input firewall drops the connection until TCP 5900 is also opened there.
- Passing `-localhost` makes `qubes-run-x11vnc` match `qubes-doc/user/advanced-topics/gui-domain.rst`, which says "A VNC server session is running on `localhost:5900` in `sys-gui-vnc`".
- `lightdm.service` in Fedora 41 uses the default `KillMode=control-group`. So systemd terminates `x11vnc` when `lightdm.service` stops, and no PID file is needed.

## What was tested

- Target: `QubesOS/qubes-gui-agent-linux` `main` (`2ff799ab8542`, matches `4.3.21`), package `qubes-gui-vnc`, script `qubes-run-x11vnc`.
- Environment: Fedora 41 container (`x11vnc-0.9.17-1.fc41.x86_64`, `xorg-x11-server-Xvfb-21.1.21-1.fc41.x86_64`, `lightdm-1.32.0-11.fc41.x86_64`).

## Not covered

- A booted `sys-gui-vnc` qube. The live record linked above ran the `-localhost` line in a qube.

## Files

- [`patch.diff`](patch.diff): the two-line patch.
- [`before-after-x11vnc.log`](before-after-x11vnc.log): the container run, stock and patched.

Models used: tests by a model that no record names, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
