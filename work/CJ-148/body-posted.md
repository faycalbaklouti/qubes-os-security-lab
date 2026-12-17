Fixes three of the four problems from #147. The `qusal.SshAgent` filter is no longer part of this PR.

`qvm-wireguard` in dom0 takes only the first uncommented `Endpoint` from `sys-wireguard` and refuses anything other than one host or address and one port. That keeps the `qvm-firewall add accept` rule from widening to every host and port, as `Endpoint = 0.0.0.0/0:1-65535` did on `main`. It can't stop a compromised `sys-wireguard` from naming a different single endpoint. Hostnames must be lowercase, as `qvm-firewall` requires. The parser also handles `Endpoint=host:port` without spaces and IPv6 endpoints, which failed before.

When `DNS=` is missing, `50-sys-wireguard-var` drops only DNS forwarded from client qubes, instead of inserting a bare `drop` into `custom-dnat`. On `main` that `drop` blocks all new connections from client qubes, not only DNS (last table row).

The sys-audio and sys-usb policies allow the `property-pre-set`, `property-set`, `property-pre-reset` and `property-reset` events for `audiovm`. Policy arguments use `_` where the event name has `:`. The `pre-` events matter because core-admin moves the `audiovm-<name>` tag before `property-set` is filtered, so only `property-pre-set` reaches the old audio qube when a qube leaves it. Also fixes the `bitcoin-clinet` tag typo.

Tested on a Qubes OS 4.3.2 dom0 (bare metal, qubes-core-dom0 4.3.53), comparing `main` (`ec65bd82`) and this branch (`5d329b7a`) with the real scripts and policy on throwaway qubes. Full record: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/51103dc909fda630eb0a2998ebdc94a9849409ba/proofs/ben-grande__qusal__148/README.md)

| Check | `main` | this PR |
|---|---|---|
| `qvm-wireguard`, `Endpoint = vpn.example.com:51820` | accept vpn.example.com udp/tcp 51820, then drop | same |
| `qvm-wireguard`, `Endpoint = 0.0.0.0/0:1-65535` | accept any host, udp/tcp 1-65535 | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0`, firewall unchanged |
| `qvm-wireguard`, `Endpoint=198.51.100.7:51820` / `[<public-ip>]:51820` | `Endpoint (IP:Port) not found` / `ip: unbound variable` | single-host accept rules |
| audio qube subscribed to `admin.Events`; a qube joins, then leaves it | no audiovm events | `property-set` on join, `property-pre-set` (newvalue dom0) on leave |
| netvm without `DNS=`: client ping to netvm; forwarded TCP/443 and UDP/53 packets leaving | 0/2 replies; 0 and 0 | 2/2 replies; 3 and 0 |

Nothing was logged in dom0's journal for the events the policy filters out.

Harness checks (output in the record above): `qvm-wireguard` with stubbed `qvm-*` tools passes 11 cases, 9 of which fail on `main`; `shellcheck` is clean; both policy files parse with the `qubes-core-qrexec` policy parser.

Not tested: a real WireGuard tunnel (the test qube has no `wg-quick`, and a dummy uplink stands in for the tunnel), `55-sys-wireguard-tunnel`, and a running audio qube with `qvm-start-daemon`. The events were received by a subscriber on qubesd's socket. The sys-usb copy of the policy has the same four lines and was only checked with the parser.

<details><summary>Trace: qvm-wireguard in dom0, main vs PR, four Endpoint lines</summary>

```
## environment
Sat Dec 12 12:08:19 PM UTC 2026
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-4.19.6-7.fc41.x86_64
free_memory            : 2594
xen_version            : 4.19.6
KSM run=0
30e26be1767d8f572d218f3fbf1e5cf128495b1f478d1fcfca9bbee9b7d43847  /root/e2e/I/main/salt/sys-wireguard/files/admin/bin/qvm-wireguard
645bd2bca805efce149b88cf9a6f7954f3ccb171d1f5a687cfd91ddee46b749b  /root/e2e/I/pr/salt/sys-wireguard/files/admin/bin/qvm-wireguard
2e9d646ee25e2ca0af266427c63c94be9141ab32c936d2442ebb66164c3ff8a7  /root/e2e/I/main/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var
d24136af5efa6cc7504d41619be115adde24e274f19d991df12eb08d581b4f48  /root/e2e/I/pr/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var
329e9cc0a65ec925ac3cbad873dc2eef1fca20565c196c90bbda31fdf0577398  /root/e2e/I/main/salt/sys-audio/files/admin/policy/default.policy
2581cb45a52bf1332108a076863b8b6389451df6663d3b374447cfb1165e77bb  /root/e2e/I/pr/salt/sys-audio/files/admin/policy/default.policy

# A. qvm-wireguard
$ qvm-start e2e-I-wg

## A: 'Endpoint = vpn.example.com:51820' with qvm-wireguard from main
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Firewalling e2e-I-wg to reach only 'vpn.example.com:51820'
e2e-I-wg: command failed with code: 127
exit status: 127 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  vpn.example.com  udp       51820    -               -          -       -
1   accept  vpn.example.com  tcp       51820    -               -          -       -
2   drop    -                -         -        -               -          -       -

## A: 'Endpoint = vpn.example.com:51820' with qvm-wireguard from pr
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Firewalling e2e-I-wg to reach only 'vpn.example.com:51820'
e2e-I-wg: command failed with code: 127
exit status: 127 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  vpn.example.com  udp       51820    -               -          -       -
1   accept  vpn.example.com  tcp       51820    -               -          -       -
2   drop    -                -         -        -               -          -       -

## A: 'Endpoint=198.51.100.7:51820' with qvm-wireguard from main
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Endpoint (IP:Port) not found: /etc/wireguard/wireguard.conf
exit status: 1 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

## A: 'Endpoint=198.51.100.7:51820' with qvm-wireguard from pr
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Firewalling e2e-I-wg to reach only '198.51.100.7:51820'
e2e-I-wg: command failed with code: 127
exit status: 127 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  198.51.100.7/32  udp       51820    -               -          -       -
1   accept  198.51.100.7/32  tcp       51820    -               -          -       -
2   drop    -                -         -        -               -          -       -

## A: 'Endpoint = [<public-ip>]:51820' with qvm-wireguard from main
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
/root/e2e/I/main/salt/sys-wireguard/files/admin/bin/qvm-wireguard: line 55: ip: unbound variable
exit status: 1 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

## A: 'Endpoint = [<public-ip>]:51820' with qvm-wireguard from pr
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Firewalling e2e-I-wg to reach only '2001:db8::1:51820'
e2e-I-wg: command failed with code: 127
exit status: 127 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  <public-ip>/128  udp       51820    -               -          -       -
1   accept  <public-ip>/128  tcp       51820    -               -          -       -
2   drop    -                -         -        -               -          -       -

## A: 'Endpoint = 0.0.0.0/0:1-65535' with qvm-wireguard from main
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Firewalling e2e-I-wg to reach only '0.0.0.0/0:1-65535'
e2e-I-wg: command failed with code: 127
exit status: 127 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       1-65535  -               -          -       -
1   accept  -     tcp       1-65535  -               -          -       -
2   drop    -     -         -        -               -          -       -

## A: 'Endpoint = 0.0.0.0/0:1-65535' with qvm-wireguard from pr
$ qvm-wireguard e2e-I-wg
Running 'test' on e2e-I-wg
Running 'cp' on e2e-I-wg
Invalid Endpoint host/IPv4 address: 0.0.0.0/0
exit status: 1 (non-zero after the firewall step only means wg-quick is missing)
$ qvm-firewall e2e-I-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
```

</details>

<details><summary>Trace: audiovm events reaching the audio qube, main vs PR policy</summary>

```
# B. sys-audio admin.Events policy (audiovm = e2e-I-aud)

## B: policy from main
$ qubes-policy-lint (full rendered file)
lint: OK
$ cat /etc/qubes/policy.d/29-e2e-i.policy
admin.Events *                @tag:audiovm   @adminvm allow target=dom0
admin.Events +domain-start    e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +domain-stopped  e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +domain-shutdown e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +connection-established e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events * @tag:audiovm   @anyvm deny
$ qvm-prefs e2e-I-cli audiovm e2e-I-aud   # qube joins the audio qube
$ qvm-prefs e2e-I-cli audiovm dom0        # qube leaves the audio qube
$ qvm-prefs -D e2e-I-cli audiovm
events delivered to e2e-I-aud about e2e-I-cli:
  (none)
dom0 journal lines since 2026-12-12 12:11:08 mentioning e2e-I / denied / error / traceback:
[2 unrelated qubesd warnings about admin.vm.device.webcam.Attached for other qubes removed]
(end of journal lines)

## B: policy from pr
$ qubes-policy-lint (full rendered file)
lint: OK
$ cat /etc/qubes/policy.d/29-e2e-i.policy
admin.Events *                @tag:audiovm   @adminvm allow target=dom0
admin.Events +domain-start    e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +domain-stopped  e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +domain-shutdown e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +connection-established e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +property-pre-set_audiovm e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +property-set_audiovm e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +property-pre-reset_audiovm e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events +property-reset_audiovm e2e-I-aud @tag:audiovm-e2e-I-aud allow target=dom0
admin.Events * @tag:audiovm   @anyvm deny
$ qvm-prefs e2e-I-cli audiovm e2e-I-aud   # qube joins the audio qube
$ qvm-prefs e2e-I-cli audiovm dom0        # qube leaves the audio qube
$ qvm-prefs -D e2e-I-cli audiovm
events delivered to e2e-I-aud about e2e-I-cli:
  event: e2e-I-cli property-set:audiovm name audiovm newvalue e2e-I-aud oldvalue dom0
  event: e2e-I-cli property-pre-set:audiovm name audiovm newvalue dom0 oldvalue e2e-I-aud
dom0 journal lines since 2026-12-12 12:11:26 mentioning e2e-I / denied / error / traceback:
[1 unrelated qubesd warning about admin.vm.device.webcam.Attached for another qube removed]
(end of journal lines)
```

</details>

<details><summary>Trace: 50-sys-wireguard-var without DNS= in a netvm qube, main vs PR</summary>

```
# C. 50-sys-wireguard-var without DNS=, applied by 60-sys-wireguard-nat, in a netvm qube
$ qvm-start e2e-I-net
$ qvm-start e2e-I-cli

## C: 50-sys-wireguard-var from main (wireguard.conf has no DNS=)
$ sh 50-sys-wireguard-var && nft -f 60-sys-wireguard-nat
insert rule ip  qubes custom-dnat drop
insert rule ip6 qubes custom-dnat drop
nft -f 60-sys-wireguard-nat: OK
table ip qubes {
	chain custom-dnat {
		type nat hook prerouting priority dstnat; policy accept;
		drop
	}
}
table ip qubes {
	chain custom-forward {
	}
}
$ (in e2e-I-cli) ping -c 2 -W 2 10.137.0.12
2 packets transmitted, 0 received, 100% packet loss, time 1054ms
$ (in e2e-I-cli) 3x TCP connect to 192.0.2.1:443 (normal traffic leaving through the uplink)
$ (in e2e-I-cli) 3x UDP DNS query to 192.0.2.1:53
packets leaving e2e-I-net through dummy0: TCP/443: 0, UDP/53: 0

## C: 50-sys-wireguard-var from pr (wireguard.conf has no DNS=)
$ sh 50-sys-wireguard-var && nft -f 60-sys-wireguard-nat
insert rule ip  qubes custom-forward iifgroup 2 udp dport 53 drop
insert rule ip  qubes custom-forward iifgroup 2 tcp dport 53 drop
insert rule ip6 qubes custom-forward iifgroup 2 udp dport 53 drop
insert rule ip6 qubes custom-forward iifgroup 2 tcp dport 53 drop
nft -f 60-sys-wireguard-nat: OK
table ip qubes {
	chain custom-dnat {
		type nat hook prerouting priority dstnat; policy accept;
	}
}
table ip qubes {
	chain custom-forward {
		iifgroup 2 tcp dport 53 drop
		iifgroup 2 udp dport 53 drop
	}
}
$ (in e2e-I-cli) ping -c 2 -W 2 10.137.0.12
2 packets transmitted, 2 received, 0% packet loss, time 1019ms
$ (in e2e-I-cli) 3x TCP connect to 192.0.2.1:443 (normal traffic leaving through the uplink)
$ (in e2e-I-cli) 3x UDP DNS query to 192.0.2.1:53
packets leaving e2e-I-net through dummy0: TCP/443: 3, UDP/53: 0

## cleanup: policy file present: no; e2e-I qubes left: 0
```

</details>

Related to #147

Written with AI assistance.
