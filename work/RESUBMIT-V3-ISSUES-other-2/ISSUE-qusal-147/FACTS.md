# Facts for ben-grande/qusal#147 (rewrite of our own open issue)

Title: unchanged, "sys-wireguard: missing DNS= drops all client connections, unvalidated Endpoint can widen the dom0 firewall rule, plus SshAgent and audiovm policy gaps [bug:mid]".

Kind: `bug`. No security-grounds paragraph and no security claim. Describe behaviour only.

Repository form: no issue template; the examples are plain bug reports. Keep the four numbered items, because our PR #148 says it "Fixes three of the four problems from #147". Our PR #148 is open and carries the explanation, so the issue stays short and points to it.

## The four items

1. `qvm-wireguard` in dom0 copies the `Endpoint` that `sys-wireguard` returns into `qvm-firewall add accept` without checking it. `Endpoint = 0.0.0.0/0:1-65535` becomes a rule that accepts every host on UDP and TCP ports 1-65535, and an IPv6 endpoint makes the script fail (`line 55: ip: unbound variable`). As ben noted in the #148 review, a check can't stop `sys-wireguard` from naming a different single endpoint; it only keeps the rule to one host and one port. Cause pointer: https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/admin/bin/qvm-wireguard#L53-L77
2. `qusal.SshAgent` passes the raw ssh-agent protocol to client qubes, so a client can send any agent request (add, remove or lock keys for every client, load a PKCS#11 provider). Found by reading the code. Not in #148: in the review ben recommended a filtering proxy in the upstream distributions (Debian, Fedora) instead.
3. When the WireGuard config has no `DNS=` line, `50-sys-wireguard-var` inserts a bare `drop` into the `custom-dnat` prerouting chain, so every new connection from client qubes is dropped, not only DNS. Cause pointer: https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var#L33-L34
4. The `sys-audio` and `sys-usb` policies don't allow the `admin.Events` for the `audiovm` property (`property-pre-set`, `property-set`, `property-pre-reset`, `property-reset`), so the audio qube doesn't get them.

## Who hits it and when

- Item 3: anyone using `sys-wireguard` with a WireGuard config that has no `DNS=` line: client qubes lose all new connections.
- Item 1: every run of `qvm-wireguard`; the rule is only as narrow as the `Endpoint` line.

## Steps (item 3, from the proof run)

1. In `sys-wireguard`, use a `/etc/wireguard/wireguard.conf` without a `DNS=` line and let the qusal network hook load its rules (`50-sys-wireguard-var`, then the tunnel and NAT rules).
2. From a client qube, ping an address behind the tunnel and open a TCP connection to port 443.
- Expected: only DNS from client qubes is dropped (there is no DNS server to forward it to).
- Actual (observed): 0 of 3 pings and 0 TCP packets leave through the tunnel interface; with no qusal rules loaded, 3 and 3 leave.

## Status

- Fix for items 1, 3 and 4: our open PR #148. Item 2 stays open here.
- Affected: current main `ec65bd82` (5 Oct 2025).
- Workaround for item 3: add a `DNS=` line to the WireGuard config.
- Proof page (items 1 and 3 on main and on #148, bare-metal Qubes OS 4.3.2, a dummy `wg0` instead of a real tunnel): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/ben-grande__qusal__147/README.md

## Decisive lines for one fold (verbatim from run.log on that page)

main `ec65bd82`, `sys-wireguard` returns `Endpoint = 0.0.0.0/0:1-65535`, then `qvm-firewall <qube> list`:
```
0   accept  -     udp       1-65535  -               -          -       -
1   accept  -     tcp       1-65535  -               -          -       -
```
main `ec65bd82`, no `DNS=`, client packets that left through `wg0`:
```
  oifname "wg0" ip saddr 10.137.0.23 icmp type echo-request counter packets 0 bytes 0
  oifname "wg0" ip saddr 10.137.0.23 tcp dport 443 counter packets 0 bytes 0
```
Baseline with no qusal rules loaded:
```
  oifname "wg0" ip saddr 10.137.0.23 icmp type echo-request counter packets 3 bytes 252
  oifname "wg0" ip saddr 10.137.0.23 tcp dport 443 counter packets 3 bytes 156
```

## Ending

Last line: `Written with AI assistance: AI models found these bugs, ran items 1 and 3 on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.`

## Leave out

The old remark that an earlier patch spelled the event names with `:`, the opcode number, the IPv6 detail beyond one clause, the PR's test table (it is in #148), lab qube names.
