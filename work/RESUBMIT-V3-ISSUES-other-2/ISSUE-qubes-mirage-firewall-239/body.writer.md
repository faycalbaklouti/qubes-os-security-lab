# drop dsthost= rules are skipped when the Mirage firewall can't resolve the name, always behind an OpenBSD-like net qube [sec:low]

A compromised client qube can reach a host the user blocked in dom0 with `qvm-firewall`. This happens when the qube's rules are `drop dsthost=<name>` followed by `accept`, and the Mirage firewall fails to resolve the name. I tested this on bare-metal Qubes OS 4.3.2. On main (`80bdb884`), the firewall let TCP SYNs to the blocked address through in two setups: behind an OpenBSD-like net qube, and in the normal setup while DNS wasn't answering.

1. Behind an OpenBSD-like net qube (`netvm` empty, `--ipv4-gw`), the firewall can't send its own DNS queries, and the console logs `No uplink interface`. So no `dsthost=` name ever resolves there. `accept dsthost=` rules block the traffic they should allow, and `drop dsthost=` rules are skipped.
2. When a lookup fails, the `drop dsthost=` rule is skipped, and the next `accept` lets the packet through. In the normal setup this also happens whenever the firewall's own lookup times out.
3. To pick a source port for its own DNS query, the firewall checks the outgoing tuple. The NAT table keys client flows by the reply tuple ([my_nat.ml#L48](https://github.com/mirage/qubes-mirage-firewall/blob/80bdb88499771ed74fbeae001f24b58643a2acbb/my_nat.ml#L48)). So the firewall can pick an external port that a client's DNS flow already holds. A late reply to the firewall's lookup can then reach that client, and the firewall's resolver can take the client's own reply. A reply can't move from one client to another, and the chance is very low. I showed this with a harness against the real mirage-nat 3.1.0, not in a live run.

#244 fixes points 1 and 2. I tested it on 4.3.2 and posted the result there. Behind the OpenBSD-like net qube, names now resolve through the gateway, and an unresolved `drop dsthost=` rule drops the packet. Point 3 is not part of #244, so this issue stays open for it.

Until #244 is merged, allow lists (`accept dsthost=<name>`, then `drop`) are safe, because an unresolved accept rule drops its traffic. Behind an OpenBSD-like net qube, `dsthost=<IP or subnet>` rules need no lookup.

To reproduce point 2 on main, in the normal setup, run these in dom0:
```
qvm-firewall <client> reset
qvm-firewall <client> del --rule-no 0
qvm-firewall <client> add drop dsthost=evil.example
qvm-firewall <client> add accept
```
Next, make the firewall's DNS lookups fail. In my test the net qube had no uplink, and its DNS server on 10.139.1.1 stopped answering. Then connect from the client to TCP port 80 on the address `evil.example` normally resolves to (198.51.100.66 in my test), while capturing in the net qube on the firewall's vif.

Expected: nothing to 198.51.100.66 leaves the firewall.
Actual: SYNs to 198.51.100.66:80 leave the firewall, and the console logs `Ignoring rule 0 evil.example drop, could not resolve`.

Proof page with the results table and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/244.md (the point 3 harness is in `question-239-point3.md` next to it).

<details><summary><strong>Decisive lines</strong></summary>

main `80bdb884`, OpenBSD-like net qube (a Fedora qube stood in for OpenBSD), rules `drop dsthost=evil.example`, `accept`:
```
[ERROR] [dispatcher] No uplink interface
[WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
```
main `80bdb884`, normal setup, DNS not answering, same rules:
```
[WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
vif442.0 TCP 10.137.0.7:38021 > 198.51.100.66:80 flags=S
```
#244 `60482a73`, normal setup, DNS not answering, same rules:
```
[WARNING] [rules] Could not resolve 0   evil.example   drop, dropping the packet
tcp:198.51.100.66:80                     -> no connection (TimeoutError)
```
</details>

Written with AI assistance: AI models found these bugs, ran the tests on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
