Four bugs in `qusal` (`ec65bd82`):

1. `dom0` `qvm-wireguard` passes the `Endpoint` fields returned by `sys-wireguard` straight into `qvm-firewall add accept`. A compromised `sys-wireguard` can always name a different single endpoint, but it can also turn the rule into `0.0.0.0/0` ports `1-65535`, which accepts traffic to every host and port, or make the script fail on an IPv6 endpoint (unbound variable).
2. `qusal.SshAgent` exposes the raw `ssh-agent` socket through `socat`, so a client qube can send any agent request, including PKCS#11 provider loading (opcode 20) and removing, adding or locking keys for every client of that agent. Not part of #148: per review there, a request filter belongs upstream.
3. `50-sys-wireguard-var` inserts an unqualified `drop` into `prerouting` `custom-dnat` when `DNS=` is absent.
4. `sys-audio` / `sys-usb` policies omit the `admin.Events` rules for the four `audiovm` property events (`property-pre-set_audiovm`, `property-set_audiovm`, `property-pre-reset_audiovm`, `property-reset_audiovm`). An earlier version of the linked patch spelled these with `:`, which the qrexec policy parser rejects.

Fix for 1, 3 and 4: #148.

Written with AI assistance.
