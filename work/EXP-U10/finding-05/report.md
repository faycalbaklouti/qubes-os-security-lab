# EXP-U10-05: `qubes-gui-vnc` (`sys-gui-vnc`) binds unauthenticated `x11vnc` to `0.0.0.0:5900`/`[::]:5900` instead of documented `localhost:5900`, clobbers `xorg.conf` backup, and orphans `x11vnc` on stop

The official Qubes GUI-domain documentation states that `sys-gui-vnc` runs its VNC server on `localhost:5900` (reached via `qubes.ConnectTCP`), yet `/usr/bin/qubes-run-x11vnc` omits `-localhost` and launches `x11vnc` as `root` on `0.0.0.0:5900` and `[::]:5900` with zero VNC authentication (`SecurityType=1 None`). It also overwrites `/etc/X11/xorg.conf.backup_guivm_vnc` across unclean LightDM restarts and leaves orphaned `x11vnc` processes running on stop.

## Affected versions and configuration
- `qubes-gui-vnc` subpackage of `QubesOS/qubes-gui-agent-linux` (`4.3.21` / `main` `2ff799a`, installed in `sys-gui-vnc` via `qubes-vm-guivm`).
- Configuration: Opt-in `sys-gui-vnc`. Network exposure requires an administrator to attach a `NetVM` to `sys-gui-vnc` (the official docs say *"A VNC server session is running on `localhost:5900` in `sys-gui-vnc`. In order to reach the VNC server, we encourage to not connect `sys-gui-vnc` to a `NetVM`"*); backup clobbering and orphaned `x11vnc` processes affect default `sys-gui-vnc` (`netvm=""`) as well.

## Root cause
1. Missing `-localhost` (`appvm-scripts/usrbin/qubes-run-x11vnc:129`): `OPTIONS_VNC="-display :0 -auth /var/run/lightdm/root/:0 -forever"` binds `0.0.0.0:5900` and `[::]:5900` with `SecurityType=1 (None)` and no TLS. Because `pillar/qvm/sys-gui-vnc.sls` copies the `dom0` administrator's password hash to `user` in `sys-gui-vnc`, attaching a `NetVM` exposes both unlocked GUI-domain control and cleartext `dom0` password keystrokes at the LightDM greeter to any peer on that network. Passing `-localhost` restricts `x11vnc` to `127.0.0.1:5900` and `[::1]:5900` while keeping `qubes.ConnectTCP` (`localhost:5900`) intact.
2. Unconditional backup overwrite (`qubes-run-x11vnc:108-110`) and missing stop (`qubes-run-x11vnc:138-145`): `guivm_vnc_pre()` copies `/etc/X11/xorg.conf` over `/etc/X11/xorg.conf.backup_guivm_vnc` even when the backup already exists from a prior crashed run, permanently replacing a custom `xorg.conf` with the generated template, and `guivm_vnc_post()` never stops the backgrounded `x11vnc -forever` daemon.

## Verification (Evidence tier: real `x11vnc 0.9.17-1.fc41` + `Xvfb` container run)
| Check | Stock `qubes-run-x11vnc` | With Patch |
|---|---|---|
| Listening sockets (`ss -tlnp`) | `0.0.0.0:5900` and `[::]:5900` | `127.0.0.1:5900` and `[::1]:5900` |
| External interface RFB connect (`10.88.0.x:5900`) | Connected with `RFB 003.008`, `SecurityType=1 (None)` | `ConnectionRefusedError` |
| Loopback `127.0.0.1:5900` (`qubes.ConnectTCP` path) | Connected (`RFB 003.008`) | Connected (`RFB 003.008`) |
| Unclean LightDM restart (`pre` -> `pre` -> `post`) | Custom `xorg.conf` lost; `1` orphaned `x11vnc` left running | Custom `xorg.conf` preserved; `0` orphaned `x11vnc` processes |

## Minimal fix
- `patch/qubes-gui-agent-linux-x11vnc-localhost-and-cleanup.patch`:
  - Add `-localhost` to `OPTIONS_VNC`, record `/run/qubes-x11vnc.pid` and terminate it in `guivm_vnc_post()`, and guard `xorg.conf.backup_guivm_vnc` with `[ ! -e /etc/X11/xorg.conf.backup_guivm_vnc ]`.
