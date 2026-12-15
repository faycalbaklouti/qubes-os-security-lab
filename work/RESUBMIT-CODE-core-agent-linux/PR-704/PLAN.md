# PR-704 plan (revision of our open PR QubesOS/qubes-core-agent-linux#704)

## Problem

A qube can keep using an established connection after the user blocks it. The firewall compares port numbers as strings and skips conntrack entries without a destination port (QubesOS/qubes-issues#11321).

## Options

A. The two fixes, in the three functions that own them (`qubesagent/firewall.py`):
   - `is_blocked()`: compare range bounds with `int()`; a rule with `dstports` or `specialtarget=dns` never matches a flow without a port (nft only builds `tcp dport`/`udp dport` matches for them); conntrack's `icmpv6` is compared as the rules' `icmp` (as `prepare_rules()` maps `icmp` to `icmpv6` for IPv6).
   - `conntrack_get_connections()`: keep entries without `dport=`; take the first `dst=` (the original direction; portless lines have no `dport=` to stop at, so the reply tuple's `dst=` overwrote it); for protocols conntrack prints as `unknown <number>`, use the number (measured: `conntrack -D --proto unknown` exits 2 "unsupported protocol", `--proto 50` deletes the ESP entry).
   - `conntrack_drop()`: add `--dport` only when the flow has one.
   About 15 changed non-test lines. Rule values stay unvalidated in Python: dom0 writes them, and `nft` rejects bad ones before the conntrack pass (`apply_rules_family()` runs `run_nft()` first).
   Tests, in the existing classes: `TestFirewallWorker.test_is_blocked_port_range` (18080 in `2000-20000`, 443 not in `1024-65535`); `TestNftablesWorker.test_011_apply_rules_drop_portless` through `apply_rules()` with `subprocess.Popen` and `subprocess.run` patched, using real conntrack lines (ICMP, GRE, ESP for IPv4, ICMPv6 for IPv6). Existing tests unchanged.
   Limit: ignoring `icmptype` can retain a blocked flow or delete an allowed one.

B. A plus ICMP-type matching and deletion. Carry the original direction's `type=` in a fourth field. This requires adapting two existing fixtures but keeps a port and an ICMP type distinct.

C. Keep the head; only drop the tool trailer and fix `Fixes:`. Fails C1.6, C3.1-C3.3 and C3.7 (DECISION.md).

D. Delete every conntrack entry of the qube on each rule change and let nft decide again. No rule mirroring at all, but it also cuts allowed connections (new NAT mappings), and it reverses the per-flow design of 292a8ac1 (QubesOS/qubes-issues#4141), which marmarek merged.

## What the maintainers would prefer, with evidence

B. The firewall already supports ICMP types, so eviction must respect them. This preserves the per-flow design of 292a8ac1. The repository guide favors reuse and visible errors (#593), which argues against C's extra parsing and error handling.

## Verification plan

- Run `./run-tests` and CI's ShellCheck command. For the range regression, use the parser's own result on each revision. Exercise both decisions independently. Require assertion failures on the unpatched and reverted implementations, not unpacking errors. Keep the existing fixtures in their native format for each control.
- Test installed packages in both Fedora and Debian firewall qubes on Qubes OS 4.3.2. Record the template, package and conntrack versions, source trees and KSM state for stock, patched and reverted runs. Check the PR scenario and the issue's default drop policy.
- Check the original ICMP entry before and after the unrelated type change as well as ping replies. Keep an allowed TCP connection open across the change. Check new connections after reset. DNS is covered by unit tests; the planned live setup has no DNS server.

## Decision

Round 1 (GPT 6.3 Astra, the only valid critique) blocked A: once ICMP flows reach `is_blocked()`, ignoring the rule's `icmptype` keeps flows of other types under a type-specific `accept` and deletes allowed ones under a type-specific `drop`, while `prepare_rules()` does emit `icmp type N`. Chosen: B, as below (answers in COUNCIL/RCAL-704/round-1/RESPONSES.md).

- Every flow is `(proto, dst, dport, icmptype)`: `dport` for port protocols, the original direction's `type=` for ICMP and ICMPv6, both `None` otherwise (libnetfilter_conntrack prints `sport=/dport=` only for TCP, UDP, UDP-Lite, SCTP and DCCP, `type=/code=/id=` only for ICMP and ICMPv6).
- `is_blocked()`: bounds with `int()`; port and DNS rules never match a flow without a port; `icmpv6` compared as `icmp`; a rule's `icmptype` must equal the flow's.
- `conntrack_drop()`: `--dport` or `--icmp-type`/`--icmpv6-type` when the flow has one (measured: type-specific deletion removes only that type's entry).
- `conntrack_get_connections()`: as in A, plus the type.
- Tests: the two numeric range examples; through `apply_rules()`, IPv4 echo allowed by `icmptype=8` and timestamp request deleted with `--icmp-type 13` to the same host, an allowed GRE flow, ESP deleted by number, a port rule and the DNS target before the policy; IPv6 echo deleted with `--icmpv6-type 128`, constructed type 139 fixture kept. Compare all deletion calls. The two existing fixtures gain a fourth `None` in the candidate.
- Both plan rounds were incomplete. The round 2 verification changes above are requirements, not results. The range test in c3d9c2da still needs the writer's correction.
