# PR-704 plan (revision of our open PR QubesOS/qubes-core-agent-linux#704)

Author: Claude Opus 5.5 (this lane, RESUBMIT-V3-core-agent-linux). It continues the plan of lane RESUBMIT-CODE-core-agent-linux
(council RCAL-704, rounds 1 and 2, one valid critique each, GPT 6.3 Astra), which chose option B below and left two open points:
the range test errored on the base instead of failing, and no installed-package run of the candidate existed.

## Problem

A qube keeps using connections it opened before the user blocked them. When a qube's rules change, qubes-firewall deletes the
conntrack entries of connections the new rules block (the forward chain accepts established traffic before the per-qube chain),
but it compares port-range bounds as strings (18080 is not in 2000-20000) and skips every entry without a destination port
(ICMP, GRE, ESP), so those connections keep working (QubesOS/qubes-issues#11321).

## Owner

`FirewallWorker.is_blocked()` decides whether the new rules still allow a tracked flow; it mirrors the nft rules that
`NftablesWorker.prepare_rules()` builds. `conntrack_get_connections()` parses `conntrack -L`, `conntrack_drop()` deletes one entry.
`apply_rules_family()` is their only caller. Nothing else parses conntrack output.

## Options

A. Only the two causes: `int()` on the bounds; keep portless entries (dport `None`), omit `--dport` for them, port and DNS rules
   never match them, `icmpv6` compared as the rules' `icmp`. Ignores a rule's `icmptype`: under `drop proto=icmp icmptype=13`
   it deletes an allowed echo flow; blocked by RCAL-704 round 1.
A'. A, plus "a rule with `icmptype` keeps the flow" (2 lines, tuple unchanged, existing tests untouched). Never deletes an
   allowed flow, but type-specific rules stay unenforced for old flows, as today.
B. A, plus the ICMP type: each flow is `(proto, dst, dport, icmptype)`, the type read from the original direction's `type=`,
   compared with the rule's `icmptype`, and passed to `conntrack -D --icmp-type`/`--icmpv6-type`. Mirrors every field nft uses.
   Cost: the two existing tests that spell out tuples get a fourth `None`.
C. Keep the posted head: 244 changed non-test lines, DNS-matching changes and validation helpers the issue didn't ask for.
D. Delete all of the qube's entries on every change: cuts allowed connections and reverses the per-flow design of 292a8ac1.

## Choice and evidence

B. `prepare_rules()` emits `icmp type N`, so once ICMP flows reach `is_blocked()` the type is a rule field that decides them;
A' would leave the same class of bug (an old flow surviving a tightened rule) for type rules. conntrack deletes by type
(measured in RCAL-704 PROBES.md: `-D --icmp-type 13` removed only the type-13 entry). The repository guide asks for errors
that stay visible and no new machinery, so no validation of rule values in Python (nft rejects bad ones first,
`apply_rules_family()` runs `run_nft()` before the conntrack pass).

## Commits (user rule of 15 Dec: tests in their own commit, each commit passes on its own)

1. Fix (`qubesagent/firewall.py`, +28 -10). Because the tuple grows, the two existing tests that spell out tuples
   (`test_conntrack_get_connections`, `test_is_blocked`) get a fourth `None` in this commit; no assertion changes meaning.
2. Tests, in `TestNftablesWorker` through `apply_rules()` with `subprocess.Popen` and `subprocess.run` patched as
   `test_conntrack_get_connections` does: `test_011` (port range: 18080 and 443 deleted, 30000 kept) and `test_012`
   (portless: ICMP type 13 deleted and type 8 kept under a type rule, GRE kept by address, ESP deleted by number, port and DNS
   rules not matching; ICMPv6 type 128 deleted under an `icmp` rule, 139 kept). They don't depend on the tuple shape, so on
   the base and with the fix reverted they fail by assertion.

## Verification

- `./run-tests` and CI's shellcheck line on main, on each commit and on the base with only the tests (done: 35 OK, 35 OK,
  37 OK, 2 FAIL by AssertionError; ci/logs/).
- Live, Qubes OS 4.3.2 on bare metal (KSM off): a client behind a throwaway firewall qube keeps a TCP connection to port 18080,
  one to port 30000 and a ping open while its rules change: range drop plus `drop icmptype=13`, then `drop proto=icmp`, then
  reset. Stock 4.3.48 package, our build of v4.3.48 plus both commits, and the same build with the fix reverted, in a Fedora 44
  firewall qube; Debian 13 with the patched file copied over the packaged one. The file is identical on main and v4.3.48.
- Limits to state: DNS matching is checked in unit tests only; no Debian package built.
