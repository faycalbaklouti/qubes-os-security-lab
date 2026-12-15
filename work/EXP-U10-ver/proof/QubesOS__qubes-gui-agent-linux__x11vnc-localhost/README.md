# Proof: `qubes-gui-vnc` (`qubes-run-x11vnc`) `-localhost` binding and `xorg.conf` backup guard

- **Target repo:** `QubesOS/qubes-gui-agent-linux` `main` (`2ff799ab8542`, matches `4.3.21`)
- **Environment:** Fedora 41 container (`x11vnc-0.9.17-1.fc41.x86_64`, `xorg-x11-server-Xvfb-21.1.21-1.fc41.x86_64`, `lightdm-1.32.0-11.fc41.x86_64`)
- **Files:** `patch.diff`, `before-after-x11vnc.log`

## Summary of Results

| Check | Stock `2ff799a` | With 2-line patch |
|---|---|---|
| Listening sockets (`ss -tlnp`) | `0.0.0.0:5900` and `[::]:5900` | `127.0.0.1:5900` and `[::1]:5900` |
| Non-loopback connect (`10.0.2.100:5900`) | Accepted (`RFB 003.008`, `sec_types=[1, 1]` = None) | Refused (`ConnectionRefusedError`) |
| Loopback connect (`127.0.0.1:5900`, `qubes.ConnectTCP` path) | Accepted (`RFB 003.008`) | Accepted (`RFB 003.008`) |
| Unclean restart (`pre` -> `pre` -> `post`) | `/etc/X11/xorg.conf` overwritten (`Section "Module"`) | Custom `/etc/X11/xorg.conf` preserved (`CustomAdminXorgConf`) |

## Scope and Caveats
- By default `sys-gui-vnc` (`qvm/sys-gui-vnc.sls`) sets `netvm: ""`, so unauthenticated external VNC exposure only happens if an administrator attaches a NetVM to `sys-gui-vnc`. Passing `-localhost` aligns `qubes-run-x11vnc` with `qubes-doc/user/advanced-topics/gui-domain.rst` ("A VNC server session is running on `localhost:5900` in `sys-gui-vnc`").
- Checked `lightdm.service` in Fedora 41: it uses default `KillMode=control-group`, so systemd terminates `x11vnc` when `lightdm.service` stops; no PID file is needed.
- Tested in a Fedora 41 container with real `x11vnc` and `Xvfb`; not tested inside a full booted `sys-gui-vnc` qube.
