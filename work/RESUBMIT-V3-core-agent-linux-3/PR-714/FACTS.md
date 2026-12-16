# Facts: QubesOS/qubes-core-agent-linux#714 "firewall: match IPv6 protocol with meta l4proto" [sec:low]

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-3), 16 Dec 2026, from the final diff, the commit
message, the published proof pages and this lane's CI logs.

## Security grounds (first, in the body's first lines)
- Attacker: a compromised qube with root inside it (a default app qube has passwordless root) whose firewall rules
  dom0 sets.
- Boundary: the per-qube firewall rules that dom0 sets and that the qube's net qube (`qubes-firewall`) enforces.
- Precondition: the `ipv6` feature is set on the net qube (off by default), and the qube's rules drop a protocol and
  accept the rest (for example `drop proto=udp`, then `accept`).
- Shown: on bare-metal Qubes OS 4.3.2 with qubes-core-agent 4.3.48, all 4 packets with an 8-byte Destination
  Options header (UDP and TCP to port 80) passed the `drop` rules; the same packets without the header were
  blocked. With the change, 0 passed.
- Privilege, as observed: the client sent these packets as root; an unprivileged process got EPERM from
  `setsockopt(IPV6_DSTOPTS)`. Do not claim which capability is required in general.

## Symptom
- With IPv6 enabled, a firewall rule with `proto=` doesn't match an IPv6 packet that carries an extension header.
- Deny-list rules (`drop proto=udp`, then `accept`): such packets are let out.
- Allow-list rule tested (`accept proto=udp dstports=53531`, then `drop`): legitimate UDP packets with the header
  were dropped.

## Cause
- `NftablesWorker.prepare_rules()` emits `ip6 nexthdr <proto>`. That compares only the Next Header field of the fixed
  IPv6 header, which holds the extension header's type (60 for Destination Options) instead of 17 (UDP) or 6 (TCP).

## The change
- The rule uses `meta l4proto <proto>`, which matches the transport protocol after the extension headers, as
  `network/qubes-ipv6.nft` already does. One code line, plus the four expected-output lines of the existing test
  `test_003_prepare_rules6` (one commit: the fix alone fails the old expectations, the new expectations alone fail
  on main).

## Verification
- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qubes-core-dom0 4.3.53), 12 Dec 2026, `ipv6` feature set. A firewall
  qube first with the released qubes-core-agent 4.3.48, then with an RPM built from `v4.3.48` plus this change
  (`firewall.py` is the same on v4.3.48 and main). The client qube sent plain and Destination Options (PadN) UDP and
  TCP port 80 packets; `tcpdump` ran in the qube upstream of the firewall qube.
- Table (proof page P1):

  | Client rules | released 4.3.48 | with this change |
  |---|---|---|
  | `drop proto=udp`, `drop proto=tcp dstports=80`, `accept` | 4 (all with the header) | 0 |
  | `accept proto=tcp dstports=443`, `drop` | 0 | 0 |
  | `accept proto=udp dstports=53531`, `drop` | 2 (plain UDP only) | 4 (plain and with the header) |

- Decisive lines, released 4.3.48, first row (fw24-before.txt):
  ```
  		ip6 nexthdr udp reject with icmpv6 admin-prohibited
  15:06:42.398872 vif96.0 In  IP6 (flowlabel 0x2d308, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 45994 > 53531: [udp sum ok] UDP, length 10
  4 packets captured
  ```
  With the change, same row (fw24-after.txt):
  ```
  		meta l4proto udp reject with icmpv6 admin-prohibited
  0 packets captured
  ```
- Unit tests: `./run-tests` passes on main and on the commit (35 tests) in the repository's CI setup (Fedora 44
  container), CI's shellcheck line is clean; `qubesagent.test_firewall` 22/22 with the commit; with main's
  `firewall.py` the updated `test_003_prepare_rules6` fails.
- Not tested live: ICMPv6 rules (the unit test covers the generated rule), extension headers other than Destination
  Options, Debian templates.
- Proof page: write the placeholder PROOF_URL where the link goes (one link; the publisher replaces it). That page
  shows the table, the decisive lines, the unit-test runs and links the full logs of the 12 Dec run.

## References
- No qubes-issues ticket; the PR carries the explanation.
