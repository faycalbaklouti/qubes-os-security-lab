# #704 shape round on the rewritten tree 3e2c1a389d96caff1d85c3e9a883ef02bf49e08b

Why this round: the pre-judges held the earlier tree d043d638 because its firewall.py lines were taken unchanged from a
candidate whose author can't be verified. Claude Opus 5.5 wrote every firewall.py line of this tree again on 16 Dec 2026
(06:21-06:23 UTC), from the behaviour the earlier records describe. The tests (test_firewall.py) and the commit layout are
unchanged: the file is identical to the earlier tree's.

Owner: `FirewallWorker.is_blocked()` decides whether the new rules still allow a tracked flow (it mirrors the nft rules of
`NftablesWorker.prepare_rules()`); `conntrack_get_connections()` parses `conntrack -L`; `conntrack_drop()` deletes one
entry; `apply_rules_family()` is their only caller. The change stays in these three functions.

What differs from the earlier tree (same behaviour, same tests):
- The parser collects the key=value fields of the original direction into a dict and stops at the reply direction's second
  `src=`, instead of breaking at the first `dport=` or `type=` and guarding `dst=` with `not dst`.
- `conntrack_drop()` tests `is not None` for the port and the ICMP type.
- Comments on the two non-obvious mappings ('unknown' protocols by number; ICMPv6 named 'icmp' in rules).

Duplication counts: `icmp`/`icmpv6` naming: 1 place on base (`prepare_rules()`, rule to nft), 2 on head (`is_blocked()`,
conntrack to rule, the opposite direction on different data; no shared helper exists to call). Parsing of conntrack
fields: 1 place on base, 1 on head.

Size (C3.1): 48 changed non-test lines (earlier tree 38, posted head 371 changed lines). Two bugs of the same function
(string compare of range bounds, skipped portless entries) and the ICMP type that portless entries need; the dict parser
replaces the loop it rewrites (8 lines out, 8 in) and removes the ordering dependence that needed the `not dst` guard.

Ask: the five shape questions, on this exact tree; removal only.
