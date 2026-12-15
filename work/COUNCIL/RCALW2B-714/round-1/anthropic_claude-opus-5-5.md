1. The smallest fix is to emit `meta l4proto <proto>` instead of `ip6 nexthdr <proto>` for family 6 in `prepare_rules()`, and the diff does only that. It changes one line of code (`qubesagent/firewall.py:549`) and the four expected-output lines that this line produces in `test_003_prepare_rules6` (`qubesagent/test_firewall.py:280-281, 285, 287`). I checked in the tree (`ed6659f6`) that nothing else changed.

2. `NftablesWorker.prepare_rules()` (`qubesagent/firewall.py:501-617`) owns the state. The diff builds the protocol match in one place only, line 549 for IPv6. Line 545 is its IPv4 counterpart (`ip protocol`), and line 545 doesn't need the change because IPv4 has no extension headers. The `tcp dport`/`udp dport` lines at 591-602 add their own protocol dependency in nft. They are not a second copy of this match, and the diff doesn't touch them.

3. Nothing in `qubesagent/` already builds this match, so there was no helper to reuse. I searched the whole tree with grep for `nexthdr`, `l4proto` and `ip protocol`. The idiom already exists in the repository's static rulesets: `network/qubes-ipv6.nft:11,23,24`, `network/qubes-ipv4.nft:14,16` and `network/vif-route-qubes:140`. The diff uses that idiom and adds nothing new. For the test, it uses the existing fixture, `TestNftablesWorker.test_003_prepare_rules6`.

4. I would delete nothing. There are no new branches, helpers or tests. The only test change updates the existing assertion on the generated rules, which checks behaviour and not a guard. It fails on main and passes on this commit, according to the three-arms log named in `CONTEXT-shape.md` (I didn't rerun it).

5. The intended behaviour change is that IPv6 rules with `proto=` now also match packets that carry extension headers. This is the fix, and it only matters when the `ipv6` feature is on. The keyword `icmpv6` is now used as an `l4proto` value; per the context it was loaded with nft 1.1.6 here and with 1.0.6 through 1.1.3 in the second run. Nothing else changes: defaults, the IPv4 output, the rule syntax, the public interface and the other tests stay as they were. The four changed expected lines are the output of the bug itself.

BLOCKING: none

NON-BLOCKING:
- commit body, last line, "qubes-ipv6.nft already matches protocols this way" | This is accurate (`network/qubes-ipv6.nft:11,23,24`), so keep it. Nothing to remove.
- The nft keyword is now `icmpv6` inside `meta l4proto`, while `qubes-ipv6.nft` spells it `ipv6-icmp` | Both names are accepted, and the context says the generated rules were loaded on nft 1.0.6 through 1.1.6. Leave the code as it is.

CHOICE: n/a

VERDICT: ship
