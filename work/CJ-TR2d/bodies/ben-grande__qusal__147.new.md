Four bugs in `qusal` (`ec65bd82`):

1. `dom0` `qvm-wireguard` passes the `Endpoint` fields returned by `sys-wireguard` straight into `qvm-firewall add accept`. A compromised `sys-wireguard` can always name a different single endpoint, but it can also turn the rule into `0.0.0.0/0` ports `1-65535`, which accepts traffic to every host and port, or make the script fail on an IPv6 endpoint (unbound variable).
2. `qusal.SshAgent` exposes the raw `ssh-agent` socket through `socat`, so a client qube can send any agent request, including PKCS#11 provider loading (opcode 20) and removing, adding or locking keys for every client of that agent. Not part of #148: per review there, a request filter belongs upstream.
3. `50-sys-wireguard-var` inserts an unqualified `drop` into `prerouting` `custom-dnat` when `DNS=` is absent, so every new connection from client qubes is dropped, not only DNS.
4. `sys-audio` / `sys-usb` policies omit the `admin.Events` rules for the four `audiovm` property events (`property-pre-set_audiovm`, `property-set_audiovm`, `property-pre-reset_audiovm`, `property-reset_audiovm`). An earlier version of the linked patch spelled these with `:`, which the qrexec policy parser rejects.

Fix for 1, 3 and 4: #148.

Items 1 and 3 were reproduced on bare-metal Qubes OS 4.3.2 with `main` (`ec65bd82`), using throwaway qubes and a dummy `wg0` in place of the tunnel. Item 2 is from reading the code. The run with #148 is in that PR.

| Check on `main` | Result |
|---|---|
| `sys-wireguard` returns `Endpoint = 0.0.0.0/0:1-65535` | `accept` any host, udp and tcp `1-65535` |
| `sys-wireguard` returns `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable` |
| No `DNS=`: client ping / TCP 443 / UDP 53 packets that leave the qube (3 / 3 / 3 without qusal's rules) | 0 / 0 / 0 |

<details><summary>qvm-firewall output on main for the 0.0.0.0/0 endpoint</summary>

```text
----- [stock] sys-wireguard returns: Endpoint = 0.0.0.0/0:1-65535
$ qvm-wireguard e2e-tr2d-wg   (stock)
Running 'test' on e2e-tr2d-wg
Running 'cp' on e2e-tr2d-wg
Firewalling e2e-tr2d-wg to reach only '0.0.0.0/0:1-65535'
$ qvm-firewall e2e-tr2d-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       1-65535  -               -          -       -
1   accept  -     tcp       1-65535  -               -          -       -
2   drop    -     -         -        -               -          -       -
```

</details>

Commands, full output and what wasn't covered: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/34b6a0f0ca61f423a3c5e4470459e5c09a329c68/proofs/ben-grande__qusal__147/README.md

Written with AI assistance.
