BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace `ip6 nexthdr` with `meta l4proto` for explicit IPv6 protocol matches. The diff does only that and updates the corresponding test expectations.
- Ownership | `NftablesWorker.prepare_rules()` owns rule generation. `qubesagent/firewall.py:549` is the sole changed production site. No duplicate computation, filtering or scheduling.
- Reuse | I searched both trees for `l4proto`, `nexthdr`, `ip protocol` and protocol helpers. [network/qubes-ipv6.nft:11-24](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/network/qubes-ipv6.nft#L11-L24) already uses this match. No shared Python helper or constant exists.
- Tests | Keep `TestNftablesWorker.test_003_prepare_rules6` and all four changed expectations at `qubesagent/test_firewall.py:280-281,285,287`. They check generated rules, not a guard. The recorded test fails on base, passes on head and fails again on revert. Delete no hunks, branches or tests.
- Scope | Only the IPv6 protocol selector changes. IPv4, ICMPv6 translation, ports, DNS expansion, rule order, actions and defaults remain unchanged. The existing test retains its inputs and assertions.
- Reviewed tree | `ed6659f645466c148016687492c0c0deb03722a6`, verified against base `573c5c05`.

CHOICE: n/a

VERDICT: ship
