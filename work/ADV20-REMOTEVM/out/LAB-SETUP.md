# How the two test systems were prepared

Both systems are fresh copies of one Qubes OS 4.3.2 install, booted under QEMU/KVM. The exact commands that created the qubes are in `setup-calling-system.log` and `setup-second-system.log` (shell traces from dom0).

## Calling system

| Qube | Class | Role |
|---|---|---|
| `a20-work` | AppVM | the calling qube; `default_dispvm=a20-dvm` |
| `a20-relay` | AppVM, `netvm=sys-firewall` | relay qube; has `test.Relay` and `qubesair.SSHProxy` in `/usr/local/etc/qubes-rpc/` |
| `a20-vault`, `a20-drop` | AppVM | targets of the one-system runs; each has the test service `test.Where` |
| `a20-vault-remote`, `a20-drop-remote`, `a20-work-remote` | RemoteVM, `relayvm=a20-relay`, `transport_rpc=test.Relay` | the RemoteVM side of the three qubes above, as in `TC_10_RemoteVM` |
| `air-vault`, `air-drop` | RemoteVM, `relayvm=a20-relay`, `transport_rpc=qubesair.SSHProxy` | qubes on the second system |
| `air-other` | RemoteVM, `relayvm=a20-drop` | a RemoteVM behind another relay, for the limit cases |
| `a20-dvm`, `a20-disp1` | disposable template and a named disposable | for the `@dispvm` checks |

All AppVMs are based on `fedora-44-xfce` with 500 MB of memory. `test.Where` prints the qube it runs in and the source it was told (`ran-in=<hostname> source-seen=<QREXEC_REMOTE_DOMAIN>`). dom0 has the same service as `test.WhoAmI`.

The relay qube's `~/.ssh/config` sends every host name to the second system's relay, as `doc/qrexec-remotevm.rst` suggests:

```
Host *
    HostName remote-relay
    HostKeyAlias remote-relay
    User user
    ProxyCommand socat - TCP:10.0.2.2:42022
    BatchMode yes
    StrictHostKeyChecking yes
```

`10.0.2.2` is the lab host as seen from QEMU's user-mode network. `rendezvous.py` runs there and joins this connection to one that the second system's relay keeps open (`socat TCP:10.0.2.2:42023 TCP:127.0.0.1:22`). Key-based SSH runs end to end between the two relay qubes; the forwarder only passes bytes.

## Second system

| Qube | Class | Role |
|---|---|---|
| `air-relay` | AppVM, `netvm=sys-firewall` | relay qube; `openssh-server` installed for this session, listening on 127.0.0.1 |
| `air-vault`, `air-drop` | AppVM | targets; each has `test.Where` |
| `a20-work` | RemoteVM, `relayvm=air-relay` | the calling qube of the other system |

## Policy files

`policy-calling-system.policy` and `policy-second-system.policy` are the files as installed at the end of the day. Rules were added to the calling system's file between runs: `+airstrict` before the two-systems cases, `+denyvault` and `+otherrelay` before the limit cases. Each of these rules matches one service argument only, so cases that ran earlier are not affected; a line number that a log quotes from this file can differ by a few lines between runs.

## Lab-only settings

In `sys-net` of both systems: `ethtool -K eth0 sg off`. Without it, traffic forwarded for other qubes is lost in this nested setup. `sys-whonix` and `sys-usb` were shut down to save memory. Neither setting touches qrexec.

## The prompt

Keys were sent to the virtual machine's keyboard through QMP, one at a time (`qtype.py`). The screen was dumped through QMP after typing, checked by eye, and only then Enter was sent. The screen locker and screen blanking were switched off in the dom0 session first.
