# Facts for mirage/qubes-mirage-firewall#239 (rewrite of our own open issue)

Title (as it should read): drop dsthost= rules are skipped when the Mirage firewall can't resolve the name, always behind an OpenBSD-like net qube [sec:low]

The issue keeps three numbered points, because palainp refers to "the first point", "the second point" and "the last point of #239" in his PR #244. Keep the numbering: point 1, point 2, point 3.

Repository form: this repository has no issue template. Plain paragraphs like the examples, a short numbered list for the three points, one fold for the trace.

## Security grounds (first lines)

- Attacker: a compromised client qube behind the Mirage firewall, whose rules are `drop dsthost=<name>` followed by `accept`.
- Boundary: the qube's firewall policy set in dom0 with `qvm-firewall`, enforced by the Mirage firewall; the qube reaches the host the user blocked.
- Precondition and how common: a `drop dsthost=` rule ahead of an `accept`, and the firewall failing to resolve the name. That always happens in the OpenBSD-like net qube setup from the README (rare), and in normal setups while the firewall's own DNS lookups fail or time out.
- Shown: on bare-metal Qubes OS 4.3.2, current main (`80bdb884`) let TCP SYNs to the blocked address (198.51.100.66:80) leave the firewall, both behind an OpenBSD-like net qube (a Fedora qube stood in for OpenBSD) and in the normal setup with DNS not answering.

## The three points

1. Behind an OpenBSD-like net qube (`netvm` empty, `--ipv4-gw`), the firewall can't send its own DNS queries: the console logs `No uplink interface`. So no `dsthost=` rule ever resolves there: `accept dsthost=` rules block the traffic they should allow, and `drop dsthost=` rules are skipped.
2. When a lookup fails, a `drop dsthost=` rule is skipped (`Ignoring rule 0 evil.example drop, could not resolve`), so the next `accept` lets the packet through. This also happens in the normal setup when the firewall's lookup times out.
3. When the firewall picks a source port for its own DNS query, it checks the outgoing tuple, while the NAT table keys client flows by the reply tuple. So it can pick an external port that a client's DNS flow already holds. A late reply to the firewall's lookup can then reach that client, and the client's own reply can be taken by the firewall's resolver. A reply can't move from one client to another. Very low probability. Shown with a harness against the real mirage-nat 3.1.0 from the main build, not in a live run.
   Cause pointer: https://github.com/mirage/qubes-mirage-firewall/blob/80bdb88499771ed74fbeae001f24b58643a2acbb/my_nat.ml#L48

## Status

- palainp's open PR #244 (not ours) fixes points 1 and 2. On 13 Dec I tested it on bare-metal Qubes OS 4.3.2 and posted the result there: behind the OpenBSD-like net qube the firewall resolves `dsthost=` names through the gateway, and an unresolved `drop dsthost=` rule drops the packet (`Could not resolve 0 evil.example drop, dropping the packet`). Normal rules behave as on main.
- Point 3 is not in #244. palainp wrote that it will take him more time; his question about it is answered in my comment on #244.

## Steps a maintainer can paste (point 2, normal setup)

1. In dom0: `qvm-firewall <client> reset`, `qvm-firewall <client> del --rule-no 0`, `qvm-firewall <client> add drop dsthost=evil.example`, `qvm-firewall <client> add accept`
2. Make the firewall's DNS lookups fail: in my test the net qube had no uplink and its DNS server on 10.139.1.1 stopped answering.
3. From the client, connect to the address `evil.example` normally resolves to (198.51.100.66 in my test) on TCP port 80, while capturing in the net qube on the firewall's vif.
- Expected: nothing to 198.51.100.66 leaves the firewall.
- Actual (observed): SYNs to 198.51.100.66:80 leave the firewall, and the console logs `Ignoring rule 0 evil.example drop, could not resolve`.

## Workaround

- Prefer allow lists (`accept dsthost=<name>`, then `drop`): an unresolved accept rule is skipped, so its traffic is dropped (shown on main).
- Behind an OpenBSD-like net qube, use addresses (`dsthost=<IP or subnet>`) instead of names; those need no lookup.

## Affected

Current main (`80bdb884`, 13 Dec 2026) and the earlier base `1c582c82`.

## Proof page

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/244.md (results table, raw logs; the point 3 harness is in question-239-point3.md next to it).

## Decisive lines for one fold (verbatim from the raw logs on that page; console lines without their timestamps)

main `80bdb884`, OpenBSD-like net qube, rules `drop dsthost=evil.example`, `accept`:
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

## Ending

Last line: `Written with AI assistance: AI models found these bugs, ran the tests on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.`

## Leave out

The old 17 dune scenarios and reproducible-build hashes, the reference diff and audit-notes links (the fix is #244 now), the real OpenBSD 7.6 run and its unbound note (already in a comment), the long verbatim traces, lab qube names, timestamps.
