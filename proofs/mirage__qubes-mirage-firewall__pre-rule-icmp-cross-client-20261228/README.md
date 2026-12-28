# Mirage firewall delivers ICMP errors from a drop-all qube to another qube

In an isolated OCaml test, the Mirage firewall rewrote an ICMP error from a client qube with a drop-all policy so that it is addressed to another client qube. The test runs the NAT, rule and client-table code of the firewall with mirage-nat 3.1.0. The test doesn't run the dispatcher, Xen or a live Qubes OS system, so it is a unit-level result and not a live reproduction. This page backs mirage/qubes-mirage-firewall#ISSUE_NUM.

## Result

Client C has one `action=drop` rule. Client D has a connection through the firewall, so the NAT table holds an entry for it. C sends an ICMP error that quotes that entry.

| Step | Code | Result |
|---|---|---|
| Rules for C | `Rules.from_client` | `Drop`, rule 0 |
| NAT step for the same packet | `My_nat.translate` | rewritten: the outer destination is D, and the quoted header carries the address and port of D |
| Interface for the new destination | `Client_eth.lookup` | the interface of D |
| Same error with a wrong firewall port | `My_nat.translate` | no match, so the packet falls through to the rules |

The rewrite held for a TCP, a UDP and an ICMP echo connection of D. On UDP it held for four error types: Destination Unreachable, Time Exceeded, Parameter Problem and Redirect. In the second test, each rewritten packet serialised to a valid IPv4 packet and parsed again. A marker string in the quoted payload survived the rewrite, because mirage-nat copies the bytes after the transport header unchanged ([nat_rewrite.ml#L24-L48](https://github.com/mirage/mirage-nat/blob/ef7b7b616e39eee1af921398e65284eda253c2f0/lib/nat_rewrite.ml#L24-L48)).

## Code path

The firewall is `main` at `6188bf46460ba53c27d2571d3a302d14c73def83`, which is release 0.9.6 plus two commits. mirage-nat is release 3.1.0 at `ef7b7b616e39eee1af921398e65284eda253c2f0`. Its main branch is one commit later, at `d73729355c327d4f43ddf75eed005344a4182c75`, and changes only the changelog.

- A client packet enters after the source check: [dispatcher.ml#L359-L376](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L359-L376)
- The NAT step runs before the rules: [dispatcher.ml#L307-L314](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L307-L314)
- The rules run only without a NAT match: [dispatcher.ml#L315-L328](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L315-L328) and [rules.ml#L106-L116](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/rules.ml#L106-L116)
- The quoted header selects the table entry: [nat_rewrite.ml#L249-L257](https://github.com/mirage/mirage-nat/blob/ef7b7b616e39eee1af921398e65284eda253c2f0/lib/nat_rewrite.ml#L249-L257)
- The error is rewritten for the client: [nat_rewrite.ml#L195-L219](https://github.com/mirage/mirage-nat/blob/ef7b7b616e39eee1af921398e65284eda253c2f0/lib/nat_rewrite.ml#L195-L219)
- The new destination is found among the clients: [dispatcher.ml#L131-L134](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L131-L134) and [dispatcher.ml#L205-L211](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L205-L211)
- The source port is random: [my_nat.ml#L20-L21](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/my_nat.ml#L20-L21)

mirage-nat looks at the quoted header only, on purpose: the outer header may come from a router that isn't in the table ([nat_rewrite.ml#L221-L231](https://github.com/mirage/mirage-nat/blob/ef7b7b616e39eee1af921398e65284eda253c2f0/lib/nat_rewrite.ml#L221-L231)). A NAT library can't know which interface a packet came in on. I think the firewall has to decide which packets it passes in.

## How the tests ran

Both tests ran in the same container image with OCaml 5.5.2, mirage-nat 3.1.0 and tcpip 9.0.1. The second test also pins pf-qubes 0.1.2 and ran with arp 4.1.0, and the log of the first test doesn't record those two versions. Both tests compile the unmodified firewall modules for packets, rules, NAT and the client table from a read-only checkout. Two small stubs replace the QubesDB and Xen modules, which the tests can't use. Mock clients implement the client link with fixed rules. The connection of D enters the NAT table through the call the dispatcher makes for an accepted packet ([dispatcher.ml#L224-L227](https://github.com/mirage/qubes-mirage-firewall/blob/6188bf46460ba53c27d2571d3a302d14c73def83/dispatcher.ml#L224-L227)).

The first test checks the rule verdict and the NAT step for one TCP connection. The second test builds each packet on the wire, parses it again, and covers TCP, UDP and ICMP echo connections and four error types. The first test prints port 443 in its summary lines, but the connection it builds goes to port 22. The second test uses port 443 and checks it, with the same result.

## Decisive output

Lines from the two logs, unchanged except that the external test address is shortened to `[ext]` in one line.

```text
[CHECK 2b] Client C (10.137.0.22) QubesDB ruleset denies outbound traffic (rule number 0   any   drop explicitly drops this packet)
[P2-TCP] CONFIRMED wire-level: C(drop)->1.1.1.1 (xl_port=37731) rewritten to outer_dst=10.137.0.23 (Client D VIF), inner=10.137.0.23:50000->[ext]:443, marshaled=96B, covert_marker=INTACT
[P2-UDP-DestUnreach-Port] CONFIRMED wire-level: xl_port=22669 -> outer_dst=10.137.0.23, marshaled=76B, marker=INTACT
[P2-UDP-TimeExceeded] CONFIRMED wire-level: xl_port=22669 -> outer_dst=10.137.0.23, marshaled=76B, marker=INTACT
[P2-UDP-ParamProblem] CONFIRMED wire-level: xl_port=22669 -> outer_dst=10.137.0.23, marshaled=76B, marker=INTACT
[P2-UDP-Redirect] CONFIRMED wire-level: xl_port=22669 -> outer_dst=10.137.0.23, marshaled=76B, marker=INTACT
[P2-ICMP] CONFIRMED wire-level: xl_id=0x253d -> outer_dst=10.137.0.23, inner_id=0x1234, marshaled=72B
[P2-NEG] PASS: wrong xl_port returns None (falls through to Rules.from_client -> Drop)
```

The second test has one more line. An error from C can also quote the reverse direction of a connection of client D. That error then matches the other table entry. The result is a packet for the external host with the address of C as source, which the dispatcher would send to the net qube. I expect a net qube with anti-spoofing to drop that packet and didn't test it.

## What the tests don't show

- A live run. Nothing booted on Xen or Qubes OS. I read the dispatcher but didn't run it. The tests call the NAT and client-table functions directly, in the order the dispatcher calls them.
- A recipient. No test shows what a Linux client qube does with the rewritten error. The expectation comes from QubesOS/qubes-issues#11462, where a similar error reached a sibling qube through `sys-firewall` on Qubes OS 4.3.2. Some log lines end with remarks such as `ct state related` or `dropped by sys-net`. Those are expectations of the test author, and the tests don't check them.
- Guessing the port. The source port of the firewall is one of about 64,500 random values. No test shows how fast a sender could find it.
- Other releases. Only the commit above was tested.

## Related reports

- mirage/qubes-mirage-firewall#238 (point 2) and mirage/qubes-mirage-firewall#243 cover the default rules between client qubes. That is a separate problem, and a change in `rules.ml` alone doesn't stop this one, because the NAT step runs before the rules.
- QubesOS/qubes-issues#11462 reports the same kind of error through the Linux `sys-firewall`, reproduced live on Qubes OS 4.3.2.
- A search of mirage/qubes-mirage-firewall and mirage/mirage-nat on 28 Dec 2026 found no issue or pull request about this.

## Files

- [verify_mirage_invariants.ml](verify_mirage_invariants.ml) and [verify_mirage_invariants.log](verify_mirage_invariants.log) are the first test. Checks 1a and 1b concern mirage/qubes-mirage-firewall#238, not this report.
- [verify_wire_level.sh](verify_wire_level.sh) and [verify_wire_level.log](verify_wire_level.log) are the second test. The script writes its OCaml program inline and expects the firewall checkout mounted read-only at `/src`. Lines that start with `P1` concern mirage/qubes-mirage-firewall#238.

<details><summary>Which model did each step</summary>

| Step | Model | Notes |
|---|---|---|
| Source audit, finding and first test | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) | One model for the whole session, no fallback. |
| Independent check and second test | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) | One model for the whole session, no fallback. Same model family as the first step, so this is not a cross-family review. |
| Issue text and this page | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`) | The session started on Claude Sonnet 5.6 and moved to Sonnet 5.5 after two provider errors. No Sonnet 5.6 text is used here. Three later turns ended in a provider safety stop and ran again on Sonnet 5.5. |

</details>

Written with AI assistance: AI models found the bug, wrote and ran the isolated tests and wrote this page. Nobody re-ran the tests by hand.
