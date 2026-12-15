1. Changing the IPv6 `proto` match in `NftablesWorker.prepare_rules()` (`qubesagent/firewall.py:549`) from fixed-header `ip6 nexthdr` to transport-layer `meta l4proto` and updating the four expected lines in `test_003_prepare_rules6` is the smallest fix, and the diff does only that.

2. `NftablesWorker.prepare_rules()` (`qubesagent/firewall.py:501-617`) owns translating QubesDB firewall rule dicts into nftables input per address family. Every place in the diff that computes or checks IPv6 protocol matching:
- `qubesagent/firewall.py:549`: formats the nftables L4 protocol match when `'proto' in rule` and `family == 6` (1 production site on base `573c5c05`, 1 on head `1b2fef59`, tree `ed6659f645466c148016687492c0c0deb03722a6`).
- `qubesagent/test_firewall.py:280, 281, 285, 287`: expected nftables output lines in `TestNftablesWorker.test_003_prepare_rules6`.

3. Searched the repository for `nexthdr`, `l4proto`, `ip protocol`, `prepare_rules`, `icmpv6`, and `NftablesWorker`, and checked `git log` on `qubesagent/` and `network/`:
- Existing repository nftables files already match transport protocols via `meta l4proto` (`network/qubes-ipv6.nft:11,23,24`, `network/qubes-ipv4.nft:14,16`, and `network/vif-route-qubes:140`, from commit `28b95535`); no other occurrence of `nexthdr` remains in the repository.
- No separate Python helper or constant exists for nftables match strings; `NftablesWorker.prepare_rules()` builds rule strings inline and already maps `icmp` to `icmpv6` at `qubesagent/firewall.py:547-548`, which the patch reuses unchanged.
- Existing test fixture `TestNftablesWorker` (`qubesagent/test_firewall.py:184`, using the `NftablesWorker` stub at `qubesagent/test_firewall.py:112` and `test_003_prepare_rules6` at `qubesagent/test_firewall.py:263-295`) already covers IPv6 `prepare_rules` output and is reused directly.

4. None. The diff adds zero branches, helpers, or tests: deleting the single line change in `qubesagent/firewall.py:549` leaves both protocol-only and port-qualified IPv6 `proto=` rules broken when extension headers are present, and deleting the hunk in `qubesagent/test_firewall.py:277-290` breaks `test_003_prepare_rules6`. No touched test exercises a guard instead of behaviour; `test_003_prepare_rules6` asserts generated IPv6 nftables rules across `tcp`, `udp`, `icmp` with `icmptype`, and `specialtarget=dns`.

5. Changes beyond the bug:
- Operators and defaults: none (`supported_rule_opts`, QubesDB rule parsing, IPv4 `ip protocol` output, conntrack cleanup in `FirewallWorker.is_blocked()`, and the default-disabled `ipv6` feature are untouched).
- Public behaviour: unchanged for IPv4 and for IPv6 packets without extension headers; on an `ipv6`-enabled net qube, IPv6 packets with extension headers now match `proto=` rules on their L4 transport protocol rather than bypassing `drop proto=...` or missing `accept proto=...`.
- Existing tests: four expected-output lines in `TestNftablesWorker.test_003_prepare_rules6` (`qubesagent/test_firewall.py:280,281,285,287`) change because that test asserted the buggy `ip6 nexthdr` output directly.

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
