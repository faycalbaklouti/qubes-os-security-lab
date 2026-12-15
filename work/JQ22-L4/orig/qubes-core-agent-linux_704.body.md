Fixes two bugs in `FirewallWorker` (`qubesagent/firewall.py`) that leave existing connections open when `qvm-firewall` rules are tightened on a running qube.

Because the `forward` chain accepts `ct state established,related` before per-VM rules, tightening rules relies on `qubes-firewall` to delete newly blocked `conntrack` entries.

### Change

- Compare port-range bounds (`dstports`) and `dport` as integers instead of strings (`'2000' <= '18080' <= '20000'` was `False` lexicographically), raising `RuleParseError` on invalid ranges.
- Parse portless protocols (`icmp`, `icmpv6`, `gre`, numeric `unknown`) and `[OFFLOAD]` entries in `conntrack_get_connections()`, stopping at the reply tuple, and pass `--icmp-type` / `--icmpv6-type` (or omit `--dport`) in `conntrack_drop()`.
- Strip IPv6 link-local `%zone` suffixes and match Qubes virtual DNS (`10.139.1.1`/`2`, recorded pre-DNAT in `conntrack`) in `is_blocked()`.

Fixes QubesOS/qubes-issues#11321

Written with AI assistance.
