# Title
`qubes-gui-vnc: bind x11vnc to localhost and preserve xorg.conf backup [bug:low]`

# Target
- Repository: `QubesOS/qubes-gui-agent-linux` (base branch `main`, tested on `2ff799ab8542` / `4.3.21`)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/patches/f05-qubes-gui-agent-linux-x11vnc-localhost.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ea55eb7c9d16a57f56039d0b236322a267042be4/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost/README.md

# PR Body

`qubes-run-x11vnc` starts `x11vnc` without `-localhost`, so it listens with no authentication (`SecurityType=None`) on `0.0.0.0:5900` and `[::]:5900` instead of `localhost:5900` as documented in `qubes-doc` (`user/advanced-topics/gui-domain.rst`). It also overwrites `/etc/X11/xorg.conf.backup_guivm_vnc` if `lightdm` restarts after an unclean stop, losing a custom `/etc/X11/xorg.conf`.

By default `sys-gui-vnc` has `netvm=""` so no external interface is present, but if an administrator attaches a NetVM (for example temporarily or for remote access), unauthenticated VNC is immediately reachable on the network instead of staying restricted to `qubes.ConnectTCP` on loopback. Adding `-localhost` binds `127.0.0.1:5900` and `[::1]:5900` while keeping `qubes.ConnectTCP` working. Guarding the backup copy with `[ ! -e /etc/X11/xorg.conf.backup_guivm_vnc ]` prevents overwriting the saved config on restart.

Tested in a Fedora 41 container (`x11vnc-0.9.17-1.fc41`, `xorg-x11-server-Xvfb-21.1.21-1.fc41`, `bash -n`) against `2ff799a`: stock accepted unauthenticated RFB connections on the non-loopback address (`0.0.0.0:5900`) and overwrote the backup with the generated template; patched binds only `127.0.0.1:5900` and `[::1]:5900`, refuses the non-loopback address, accepts loopback `127.0.0.1:5900`, and restores the original `xorg.conf`. Not tested inside a full booted `sys-gui-vnc` qube. Full proof: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ea55eb7c9d16a57f56039d0b236322a267042be4/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost/README.md).

<details>
<summary>Before and after verification (Fedora 41 container, x11vnc 0.9.17 + Xvfb)</summary>

```text
=== Fedora lightdm.service ===
[Unit]
Description=Light Display Manager
Documentation=man:lightdm(1)

# Replaces getty.
Conflicts=getty@tty1.service
After=getty@tty1.service

# Replaces plymouth-quit since it quits plymouth on its own.
Conflicts=plymouth-quit.service
After=plymouth-quit.service

# We need all the dependencies of the services we are replacing.
# Pulled from getty@.service and plymouth-quit.service (except
# for plymouth-quit-wait.service since it waits until plymouth
# is quit, which we do).
# bug #2167386: Avoid X rejecting connections from processes started with a different host name
# than the one X itself was started with.
After=rc-local.service plymouth-start.service systemd-user-sessions.service livesys-late.service systemd-hostnamed.service

# We need DBus to be present.
Requires=dbus.service

# We need the DBus socket and user slice to be present.
Wants=dbus.socket user.slice
After=dbus.socket user.slice

# LighDM takes responsibility for stopping plymouth, so if it fails
# for any reason, make sure plymouth still stops.
OnFailure=plymouth-quit.service

[Service]
Type=dbus
ExecStart=/usr/sbin/lightdm
Restart=always
IgnoreSIGPIPE=no
BusName=org.freedesktop.DisplayManager
LimitMEMLOCK=16777216

[Install]
Alias=display-manager.service
x11vnc-0.9.17-1.fc41.x86_64
xorg-x11-server-Xvfb-21.1.21-1.fc41.x86_64
lightdm-1.32.0-11.fc41.x86_64
NON_LO_IP=10.0.2.100
=== BEFORE (stock 2ff799a) ===
LISTEN 0      32           0.0.0.0:5900      0.0.0.0:*    users:(("x11vnc",pid=271,fd=8))
LISTEN 0      32              [::]:5900         [::]:*    users:(("x11vnc",pid=271,fd=9))
  connect(10.0.2.100:5900) -> OK banner=b'RFB 003.008\n' sec_types=[1, 1]
  connect(127.0.0.1:5900) -> OK banner=b'RFB 003.008\n' sec_types=[1, 1]
  restored xorg.conf line1: Section "Module"
=== AFTER (patched minimal 2-line fix) ===
LISTEN 0      32         127.0.0.1:5900      0.0.0.0:*    users:(("x11vnc",pid=314,fd=8))
LISTEN 0      32             [::1]:5900         [::]:*    users:(("x11vnc",pid=314,fd=9))
  connect(10.0.2.100:5900) -> ConnectionRefusedError: [Errno 111] Connection refused
  connect(127.0.0.1:5900) -> OK banner=b'RFB 003.008\n' sec_types=[1, 1]
  restored xorg.conf line1: CustomAdminXorgConf
```

</details>

Written with AI assistance.
