BLOCKING: none

NON-BLOCKING:
- Smallest fix | Match the transport protocol after IPv6 extension headers with `meta l4proto`. The diff does only that and updates the affected expectations.
- State ownership | `NftablesWorker.prepare_rules()` owns the protocol match at `qubesagent/firewall.py:543-549`. Line 549 is the only changed production site. No duplicate computation, filtering or scheduling.
- Existing helpers and fixtures | Searched for `meta l4proto`, `ip6 nexthdr`, `ip protocol` and protocol helpers. No Python helper duplicates this work. The [existing IPv6 rules](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-ipv6.nft#L11-L24) already use `meta l4proto`.
- Deletions | None. `test_003_prepare_rules6` checks generated rules at `qubesagent/test_firewall.py:280-281,285,287`, not a guard. The recorded runs fail with either hunk alone and pass all 22 firewall tests together.
- Scope | Only the explicit IPv6 protocol selector changes. IPv4, ICMP translation, port and address matching, rule ordering, actions and defaults stay unchanged. No existing assertion is weakened.

CHOICE: n/a

VERDICT: ship
