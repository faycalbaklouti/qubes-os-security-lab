# PLAN: QubesOS/qubes-core-agent-linux#714 (firewall: match IPv6 protocol with meta l4proto) [sec:low]

Author of this plan and of the code: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-3, writer gate fallback).

## Problem

`NftablesWorker.prepare_rules()` (`qubesagent/firewall.py`) emits `ip6 nexthdr <proto>` for a rule with `proto=`.
That compares only the Next Header field of the fixed IPv6 header, so a packet with an extension header (tested: an
8-byte Destination Options header) does not match: with `drop proto=udp` then `accept`, such packets leave; with
`accept proto=udp dstports=N` then `drop`, they are blocked.

## Security grounds (cross-family kind review: confirmed [sec:low])

Attacker: root in a qube whose firewall rules dom0 sets (a default app qube has passwordless root; an unprivileged
`setsockopt(IPV6_DSTOPTS)` got EPERM). Boundary: the per-qube firewall rules enforced by its net qube. Precondition:
the `ipv6` feature on the net qube (off by default) and deny-list rules (`drop proto=...` then `accept`); allow-lists
fail closed. Shown: bare-metal Qubes OS 4.3.2, qubes-core-agent 4.3.48: 4 Destination Options packets passed the
drop rules, 0 with the change.

## State of the PR

One commit 0392af3d on main 573c5c05, tree ed6659f6: one code line and the four expected-output lines of the
existing `test_003_prepare_rules6`; tool `Co-authored-by` trailer. No human comment or review. The original author
session is unknown; lane RESUBMIT-CODE-core-agent-linux-w2b rewrote it to the same tree, but its surviving transcript
on aws2 shows Claude Opus 5.5, not the Fable 5.2 its summary names. So the lines are written again in this lane.

## Code options

A. Keep the change: `ip6 nexthdr` -> `meta l4proto` on the one line that builds the IPv6 protocol match, same as the
   repository's static rules (`network/qubes-ipv6.nft` lines 11, 23, 24). One commit.
B. Split the test into its own commit. Not possible while keeping every commit green: the existing test asserts the
   generated text, so the fix alone fails `test_003_prepare_rules6` and the updated expectation alone fails on main.
   The expected-output update is part of the change that alters the output, not a new test.
C. Add a new test for an extension-header packet. Not possible at unit level (the module only generates nft text);
   the live proof covers it.

Choice: A, one commit, with the test-commit rule's exception recorded (B is impossible with green commits). Owner:
`prepare_rules()`; the IPv4 branch (`ip protocol`) needs nothing; `tcp dport`/`udp dport` are untouched.

## Proof

The tree will be byte-identical to the posted head (ed6659f6), so the 12 Dec bare-metal runs hold and are not
repeated. New here: `./run-tests` + shellcheck on the commit in a Fedora container, three arms of
`qubesagent.test_firewall`.

## Text options

1. Security grounds first (four grounds, narrowed to what was tested: "the packets used in this test needed
   `CAP_NET_RAW`", the held judge point of 14 Dec), then cause and change in two sentences, then the bold testing
   fold with the three-row table and the decisive nft/tcpdump lines, proof link, disclosure sentence.
2. Keep the current body with a grounds paragraph inserted. It has three long trace folds with lab names; the 15 Dec
   standard wants decisive lines only. So option 1.

Maintainers' preference: what-and-why for the package maintainer, testing in its own bold fold (marmarek, 15 Dec);
security grounds in the first lines (user, 14 Dec). Title becomes `... [sec:low]`.
