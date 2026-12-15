BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace `ip6 nexthdr` with `meta l4proto` when generating explicit IPv6 protocol matches. The diff does only that and updates the corresponding test expectations.
- Ownership | `NftablesWorker.prepare_rules()` owns protocol translation at `qubesagent/firewall.py:543-549`. Line 549 is the only changed production site. No duplicate computation, filtering or scheduling.
- Reuse | Searched both trees for `ip6 nexthdr`, `meta l4proto`, protocol helpers and `prepare_rules`. The existing precedent is `network/qubes-ipv6.nft:11,23-24`. No separate Python helper or constant handles this translation.
- Tests | Keep `TestNftablesWorker.test_003_prepare_rules6` and all four expectations at `qubesagent/test_firewall.py:280-281,285,287`. They check generated rules, not a guard. The recorded test fails before the fix, passes with it and fails after reversion.
- Scope | No additional operators, defaults, rule ordering or public API change. IPv4, implicit protocol selection and ICMPv6 translation remain unchanged. Delete no hunks, branches or tests.
- Reviewed tree | `ed6659f645466c148016687492c0c0deb03722a6` matches the supplied patch exactly.

CHOICE: n/a

VERDICT: ship
