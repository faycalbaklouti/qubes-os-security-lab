# `qubes-run-x11vnc` with `-localhost`, live check: the VNC server of a GUI qube listened only on loopback

The VNC server of a GUI qube set up like sys-gui-vnc listened on every address with no password. On Qubes OS 4.3.2, stock `qubes-gui-vnc` 4.3.21 starts x11vnc on `0.0.0.0:5900` and `[::]:5900`. With the one-line `-localhost` change from [`patch.diff`](patch.diff), it listens on `127.0.0.1:5900` and `[::1]:5900` only. In both cases `qvm-connect-tcp 5900:<gui qube>:5900` in a second qube still reaches the lightdm login screen. The raw output is in [`stock.log`](stock.log) and [`patched.log`](patched.log).

The stock listener is not reachable out of the box. With a NetVM attached, the qube's own input firewall (policy drop) still drops the connection. The NetVM gets an unauthenticated VNC session only after TCP 5900 is also opened in that firewall, using the destination-qube rule from the port-forwarding section of the firewall documentation. With `-localhost`, that same connection is refused.

No pull request was opened. The change is hardening, not a security fix, and no user has reported the problem, so it stays in this tracker. An earlier container check of the same line, with a second change that this run doesn't test, is [QubesOS__qubes-gui-agent-linux__x11vnc-localhost](../QubesOS__qubes-gui-agent-linux__x11vnc-localhost/README.md).

## Result

| Check | Stock | Patched |
|---|---|---|
| addresses x11vnc listens on | all | loopback only |
| NetVM connects, qube firewall as shipped | timed out after 8 s | timed out after 8 s |
| NetVM connects, TCP 5900 opened in the firewall of the qube | VNC session, no password | refused |
| client qube through qrexec | full screen received | the same |
| loopback client in the GUI qube, IPv4 and IPv6 | both accepted | both accepted |

Stock is `qubes-gui-vnc-4.3.21-1.fc44`, and patched is the same with `-localhost`.

- x11vnc listens on (`ss -ltnp`) `0.0.0.0:5900`, `[::]:5900` with stock, and on `127.0.0.1:5900`, `[::1]:5900` with `-localhost`.
- The NetVM connects to `10.137.0.24:5900`. With the qube firewall as shipped, both builds timed out after 8 s, and the input chain's policy-drop counter went from 0 to 7 packets.
- With TCP 5900 opened in the qube's firewall, stock gave `RFB 003.008`, security types `[1]` (None), `SecurityResult 0`, `ServerInit 2048x1536`. With `-localhost` the result was `[Errno 111] Connection refused`.
- The client qube ran `qvm-connect-tcp 5900:<gui qube>:5900`, then an RFB client on `127.0.0.1:5900`. Both builds gave a handshake, security type None, and all 3,145,728 pixels received (lightdm greeter).
- The RFB client inside the GUI qube connected to `127.0.0.1:5900` and `[::1]:5900`.

Stock listener and NetVM connection after opening TCP 5900 in the qube's firewall, from `stock.log`:

```text
LISTEN 0      32           0.0.0.0:5900      0.0.0.0:*    users:(("x11vnc",pid=676,fd=8))
LISTEN 0      32              [::]:5900         [::]:*    users:(("x11vnc",pid=676,fd=9))
[...]
[rfb  0.013s] TCP connected 10.137.0.24:5900 (local 10.137.0.26:51430)
[rfb  0.190s] server ProtocolVersion b'RFB 003.008\n'
[rfb  0.193s] security types offered [1] (1=None, 2=VNCAuth)
[rfb  0.196s] SecurityResult 0 (OK)
```

The same with `-localhost`, from `patched.log`:

```text
LISTEN 0      32         127.0.0.1:5900      0.0.0.0:*    users:(("x11vnc",pid=677,fd=8))
LISTEN 0      32             [::1]:5900         [::]:*    users:(("x11vnc",pid=677,fd=9))
[...]
[rfb  0.016s] connect 10.137.0.24:5900 FAILED: [Errno 111] Connection refused
```

Both screens are the GUI qube's whole 2048x1536 framebuffer, received over VNC through `qvm-connect-tcp` in the client qube. Stock first, then with `-localhost`:

![Stock: lightdm greeter received through qvm-connect-tcp](vnc-stock.png)

![With -localhost: lightdm greeter received through qvm-connect-tcp](vnc-patched.png)

## Environment

- Qubes OS 4.3.2 running nested under KVM. KSM was on at the host, which cannot change listen addresses or whether a TCP connection is accepted, and no result here is a timing or memory figure.
- dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, Xen 4.19.6, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-gui-dom0-4.3.20-1`.
- The GUI qube is an AppVM on a throwaway clone of `fedora-44-xfce`. The clone has all 33 Fedora packages of the `qvm.sys-gui-template` salt state, the same lightdm drop-in, and `qubes-gui-vnc-4.3.21-1.fc44`, `x11vnc-0.9.17-3.fc44`, `lightdm-1.33.1-2.fc44`, `lightdm-gtk-2.0.8-16.fc44`, `qubes-vm-guivm-4.3.9-1.fc44`, `qubes-core-agent-4.3.48-1.fc44` and `selinux-policy-targeted-44.13-1.fc44`. SELinux is enforcing, and x11vnc runs as `xserver_t`.
- Prefs and services are as in `qvm.sys-gui-vnc`: label black, maxmem 4000, guivm dom0, no audiovm, services `lightdm`, `guivm`, `guivm-vnc`. One deliberate difference: `netvm` is a throwaway qube with `provides_network` instead of none, so the network side can be tested.
- The client qube is an AppVM on the same template, with no NetVM. The dom0 policy is `qubes.ConnectTCP +5900 <client qube> <GUI qube> allow`. In the GUI qube, `/etc/qubes-rpc/qubes.ConnectTCP` is a link to `/dev/tcp/127.0.0.1`, so the service always dials `127.0.0.1:<port>`.
- Not applied from the salt formula: the GuiVM admin-API policy file and include lines, the `rc.local` password line, the hidden nm-applet autostart and the root password lock. None of them touches x11vnc or the lightdm unit. [`setup-state.log`](setup-state.log) shows the resulting prefs, services, packages and drop-in.
- Upstream: `QubesOS/qubes-gui-agent-linux` main `2ff799ab8542` has the same `appvm-scripts/usrbin/qubes-run-x11vnc` as `v4.3.21`. The installed file differs from it only in the shebang Fedora rewrites (`#!/usr/bin/bash`).

## How each run was done

Both runs booted the GUI qube fresh with the NetVM attached, and lightdm started x11vnc the normal way, through `ExecStartPost=/usr/bin/qubes-run-x11vnc`.

For the patched run, `patch.diff` was applied with `patch(1)` to the installed `/usr/bin/qubes-run-x11vnc` in the throwaway template. `patch` itself had to be installed in the clone first. `restorecon` kept the `bin_t` label, and `rpm -V qubes-gui-vnc` then flags only that file ([`prep-patched.log`](prep-patched.log)). The same log shows dnf's post-install hook failing to reach dom0 after installing `patch` (`qubes.FeaturesRequest`: `Data vchan connection failed`). That hook only reports template features to dom0.

[`scripts/run-phase.sh`](scripts/run-phase.sh) is the dom0 side of a run, and the other scripts run inside the qubes. [`scripts/rfb_probe.py`](scripts/rfb_probe.py) is a minimal RFB 3.8 client. It logs each handshake step and, given an output path, asks for one full-screen raw update and saves it as PNG.

x11vnc logs `listen6: bind: Address already in use` and `Not listening on IPv6 interface` in both runs. `ss` shows that x11vnc itself holds the IPv6 socket, so no other program is on the port.

## Not covered

- A graphical VNC viewer. The client is `rfb_probe.py`, which does the same RFB handshake and saves the whole framebuffer.
- Running the `qvm.sys-gui-vnc` salt formula itself, which would change the stock `fedora-44-xfce` template. Its steps were applied to a clone instead (see Environment).
- IPv6 from the NetVM side. The GUI qube had only a link-local IPv6 address. IPv6 is covered by `ss` and the loopback check.
- A Debian-based GUI qube, and bare metal (nothing here depends on the hardware).

## Files

- [`stock.log`](stock.log) and [`patched.log`](patched.log): the two runs, including x11vnc's own connection log and the SELinux denials of that boot (one each, `systemd-oomd`, unrelated).
- [`prep-patched.log`](prep-patched.log): applying the diff in the template.
- [`vnc-stock.png`](vnc-stock.png) and [`vnc-patched.png`](vnc-patched.png): the GUI qube's whole 2048x1536 screen, received through `qvm-connect-tcp`.
- [`setup-state.log`](setup-state.log): the throwaway qubes' prefs, services, template packages, lightdm drop-in and `qubes.ConnectTCP` link, recorded before cleanup. [`cleanup.log`](cleanup.log): the removal of every throwaway qube and the policy file, with leftover counts.
- [`traces.md`](traces.md): the two runs as collapsed blocks, ready to paste under a PR description.
- [`tested-paragraph.md`](tested-paragraph.md): the short "Tested" paragraph for the PR description.
- To repeat: create the qubes as recorded in `setup-state.log`, and copy `scripts/` and `patch.diff` (as `x11vnc-localhost.diff`) to `/root/e2e/unblock-vnc/` in dom0. Then run `bash run-phase.sh stock; bash local-check.sh stock`, `bash prep-patched.sh`, `bash run-phase.sh patched; bash local-check.sh patched` and `bash cleanup.sh`.
- [`attempts/`](attempts/): two earlier tries, kept for the record. In the first stock run the client script crashed while parsing the update header, after a complete handshake (fixed in `scripts/rfb_probe.py`). In the first patched try `patch` was missing in the template, so the file stayed unchanged, and that run was stopped.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
