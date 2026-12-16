A compromised client qube can send packets past the Mirage firewall to an address its rules should block. This happens when `drop dsthost=<name>` precedes `accept` and the firewall can't resolve the name. On bare-metal Qubes OS 4.3.2, main (`80bdb884`) let TCP SYNs to the blocked address through behind an OpenBSD-like net qube and in the normal setup while DNS wasn't answering.

1. Behind an OpenBSD-like net qube (`netvm` empty, `--ipv4-gw`), the firewall can't send its own DNS queries, and the console logs `No uplink interface`. No `dsthost=` name resolves there. `accept dsthost=` rules block the traffic they should allow, and `drop dsthost=` rules are skipped.
2. A failed lookup, including a timeout in the normal setup, skips the `drop dsthost=` rule. The next `accept` lets the packet through.
3. The firewall checks the outgoing tuple when choosing its DNS source port. The NAT table keys client flows by the reply tuple ([my_nat.ml#L48](https://github.com/mirage/qubes-mirage-firewall/blob/80bdb88499771ed74fbeae001f24b58643a2acbb/my_nat.ml#L48)). The firewall can therefore reuse a client's external DNS port. A late reply to the firewall's lookup can then reach that client, and the firewall's resolver can take the client's own reply. This is very unlikely and can't redirect replies between clients. A harness using mirage-nat 3.1.0 confirmed the port collision and late reply delivery. I inferred the resolver behaviour from the code and didn't reproduce it live.

#244 fixes points 1 and 2. I posted my Qubes OS 4.3.2 test results there. Behind the OpenBSD-like net qube, names now resolve through the gateway, and when DNS doesn't answer, a `drop dsthost=` rule drops the packet instead of being skipped. This issue stays open for point 3.

On affected builds, allow lists (`accept dsthost=<name>`, then `drop`) fail closed: the final `drop` blocks traffic if the lookup fails. Behind an OpenBSD-like net qube, `dsthost=<IP or subnet>` rules need no lookup.

To reproduce point 2 on main in the normal setup, run in dom0 with `<client>` a test qube behind the Mirage firewall:
```
qvm-firewall <client> reset
qvm-firewall <client> del --rule-no 0
qvm-firewall <client> add drop dsthost=evil.example
qvm-firewall <client> add accept
```
Next, make the firewall's DNS lookups fail. In my test the net qube had no uplink, and its DNS server on 10.139.1.1 stopped answering. Then connect from the client to TCP port 80 on the address `evil.example` normally resolves to (198.51.100.66 in my test), while capturing in the net qube on the firewall's vif.

Expected: nothing to 198.51.100.66 leaves the firewall.
Actual: SYNs to 198.51.100.66:80 leave the firewall, and the console logs `Ignoring rule 0 evil.example drop, could not resolve`.

Test results, logs and the point 3 analysis: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/README.md

<details><summary>Decisive lines</summary>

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

Written with AI assistance: AI models found these bugs, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.
