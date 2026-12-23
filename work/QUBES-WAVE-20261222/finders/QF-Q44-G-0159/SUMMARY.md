# Audit Summary - Chunk Q44-G-0159

- **Chunk:** `Q44-G-0159` | tree `r44` | class `G` | `qubes-core-agent-linux/qubesagent/firewall.py:1-702`
- **Comparison tree (`r43`):** byte-for-byte identical to `r44`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0159 LEDGER.tsv` -> `OK Q44-G-0159 rows=36` (exit 0)

## Exact Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 36
- **clean:** 24
- **lead:** 12
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 8 distinct leads across 12 lead functions)

### High Confidence (4)
1. **LEAD Q44-G-0159-01** (`qubes-core-agent-linux/qubesagent/firewall.py:661`, `NftablesWorker.init` + sibling `qubes-ipv4.nft:26`/`qubes-ipv6.nft:32`) — **[NEW]** Unconditional `ct state established,related accept` before `jump qubes-forward` (and before `oifgroup 2 counter drop`) allows a compromised/firewalled downstream qube to forge ICMP/ICMPv6 `RELATED` error packets referencing a peer qube's conntrack entry to bypass both inter-qube isolation (`AppVM A -> AppVM B`) and its own `policy=drop` firewall (`AppVM A -> remote R`).
2. **LEAD Q44-G-0159-02** (`qubes-core-agent-linux/qubesagent/firewall.py:173`, `update_dns_info` / `apply_rules_family` / `handle_addr`) — **[NEW upstream; prior internal reproducer only]** Uncaught `qubesdb.Error` on `>=3072`-byte DNS RRsets or `==64`-byte `/dns/` paths skips `conntrack_drop` and crash-loops `qubes-firewall` to permanent failure.
3. **LEAD Q44-G-0159-03** (`qubes-core-agent-linux/qubesagent/firewall.py:200`, `conntrack_drop` / `conntrack_get_connections` / `is_blocked` / `prepare_rules`) — **[Partially known `ADV:07`/`#11321`/`#704` + new residual gaps]** Active connections survive firewall tightening (lexicographical port-range compare, skipped portless/ICMP flows, ignored `icmptype`/IPv6 `icmpv6`, pre-DNAT DNS mismatch, missing `tcp/udp` check on `specialtarget=dns`, plus new residual post-DNAT `dst4` mismatch and duplicate-`dsthost` `ret_dns` overwrite).
4. **LEAD Q44-G-0159-04** (`qubes-core-agent-linux/qubesagent/firewall.py:549`, `NftablesWorker.prepare_rules`) — **[Known `ADV:24`/`#714`, unmerged]** IPv6 protocol rules emit `ip6 nexthdr` instead of `meta l4proto`, allowing extension-header bypass of IPv6 `drop proto=...` rules.

### Medium Confidence (3)
5. **LEAD Q44-G-0159-05** (`qubes-core-agent-linux/qubesagent/firewall.py:333`, `dns_addresses` / `prepare_rules` / `handle_addr`) — **[Partially known `ADV:41` + new gaps]** Unvalidated `/etc/resolv.conf` parsing (IPv6 link-local RDNSS `%iface`, multi-space/tab) breaks `nft` loading including the `drop` fallback (fail-open), crashes `handle_addr:318` on combined `RuleParseError`, and diverges from `qubes-setup-dnat-to-ns`'s `systemd-resolved` lookup.
6. **LEAD Q44-G-0159-06** (`qubes-core-agent-linux/qubesagent/firewall.py:569`, `NftablesWorker.prepare_rules`) — **[NEW]** `specialtarget=dns` silently skips rules with port ranges covering port 53 (fail-open on `drop` rules ahead of `accept`) and emits invalid `icmp dport 53` syntax when combined with `proto=icmp`.
7. **LEAD Q44-G-0159-07** (`qubes-core-agent-linux/qubesagent/firewall.py:354`, `resolve_dns` / `main` / `apply_rules_family`) — **[Partially known `ADV:78` + new gaps]** Single-threaded blocking DNS resolution stalls firewall updates/expirations for all qubes on `sys-firewall`, `sd_notify('READY=1')` enables forwarding before `update_connected_ips()` populates anti-spoofing, and stale chains remain active while DNS stalls.

### Low Confidence (1)
8. **LEAD Q44-G-0159-08** (`qubes-core-agent-linux/qubesagent/firewall.py:682`, `NftablesWorker.cleanup` / `FirewallWorker.main`) — **[Known `ADV:05`/`#11352`, no guest trigger]** Clean stop/restart (`SIGTERM`) deletes `qubes-firewall` nftables tables while base `forward` policy is `accept`, failing open until restarted.
