# RCAL-704 round 1 (plan): answers

Author: Claude Opus 5.5. Round result: incomplete (GPT 6.3 Astra valid; Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s). The round runs again as round 2 on the revised plan, so that at least two critiques count.

## GPT 6.3 Astra, blocking

1. ICMP type ignored, A can delete allowed ICMP flows and keep disallowed ones. Accepted: fixed in the owner. `prepare_rules()` emits `icmp type N` / `icmpv6 type N`, and once ICMP flows reach `is_blocked()` the type is a rule field that applies to them, so the decision must compare it. Plan changed to B. Evidence that conntrack can do the type-specific side: `scratch/ct-probe-type.sh` (kernel 7.0, conntrack 1.4.8), two ICMP flows to one host (type 8 and type 13): `conntrack -D --proto icmp --icmp-type 13` deleted only the type-13 entry; `--proto icmpv6 --icmpv6-type 128` deleted the ICMPv6 echo; a type with no flow deleted nothing.
2. B must also delete by type, one tuple shape. Accepted: every flow is `(proto, dst, dport, icmptype)`, with `dport` set for port protocols, `icmptype` (the `type=` of the original direction) for ICMP and ICMPv6, both `None` otherwise. `conntrack_drop()` adds `--dport` or `--icmp-type`/`--icmpv6-type`. No variable-length tuples.
3. Tests must show selective enforcement. Accepted. `test_011_apply_rules_drop_portless` now has, through `apply_rules()` with the conntrack listing and deletion patched: IPv4 echo (allowed by an `icmptype=8` rule) and timestamp request (deleted with `--icmp-type 13`) to the same host, an allowed GRE flow, an ESP flow deleted by number, a port rule and the DNS target before the default policy; IPv6 echo request (deleted with `--icmpv6-type 128` by `drop proto=icmp icmptype=128`) and node information query (type 139, kept). Both numeric range examples stay in `test_is_blocked_port_range`. Live plan: the PR's scenario, the issue's `0 drop`, a selective ICMP-type change (`drop icmptype=13` keeps a running ping and its entry, `drop icmptype=8` stops it), on the installed package.

## GPT 6.3 Astra, non-blocking

1. Pre-existing mismatches (DNS rules with a port range, proto-less port rules on SCTP/DCCP flows): accepted, out of scope; tracker note in TRACKER-NOTES.md, not in this PR.
2. Changes stay in the three functions, whitespace split for `unknown  50`, no edits to `prepare_rules()`, DNS discovery or error handling: agreed, that is the plan.
3. Update existing fixture tuples where the representation changes: accepted. `test_conntrack_get_connections` and `test_is_blocked` get a fourth `None` in their tuples; every assertion keeps its meaning.
4. CI, revert and installed-package checks: kept, with the allowed TCP connection across an unrelated rule change, `qvm-firewall reset`, and a control build of the same source without the change for the "reverted" arm. Build source and versions are recorded in the proof. DNS is checked in the unit tests; the live chain has no DNS server, which the proof will say.
5. to 9. Wording of PLAN.md (opening sentence, range example, "never listed", the recovery and "CLI-only" claims, diff counts and rule numbers): PLAN.md is an internal record, not a posted text. The PR text is written later from FACTS.md by the prose step; FACTS.md takes the corrections: the user-visible problem first, "compares port numbers as strings", "skips conntrack entries without a destination port", no claim about recovery after a deletion, no "CLI-only" discount. The commit and PR are one commit with its tests, `Fixes QubesOS/qubes-issues#11321`, no tool trailer, updated in place with no reply.

## Choice

B, as GPT chose: a consistent 4-tuple, type-aware decision and deletion, tests that tell selective from blanket deletion. A's saving (no fixture edits) is not worth a decision function that disagrees with the nft rules for a supported rule field.
