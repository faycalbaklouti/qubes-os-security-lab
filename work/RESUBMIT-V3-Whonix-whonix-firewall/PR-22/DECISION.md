# DECISION: Whonix/whonix-firewall#22 - rewrite

PR: https://github.com/Whonix/whonix-firewall/pull/22 (open, no comments, no reviews, no labels; head
`fix/workstation-ipv6-nontcp-rule` at ce33b36f30ed5fabb7cab658104e68d33573d8d4; base master 919cbd69, unchanged since
4 Dec; closes our issue Whonix/whonix-firewall#21). Read from the GitHub snapshot taken 2026-12-16T05:11:57Z and a fresh
`git fetch` of `pull/22/head`.

Writer: Claude Opus 5.5 (this lane, `anthropic/claude-opus-5-5`; Fable 5.2 constrained per the 15 Dec rule).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council
2026-12-16T05:25Z.
guide read: no guide exists for Whonix/whonix-firewall (not in the code skill's references/repos/ on aws2, nor in
STYLE-*/repos/ on aws; checked 2026-12-16T05:22Z). Conventions come from the repository's own history and its CI
workflow `.github/workflows/local-firewall-tests.yml`; references/repos/qubes-core-admin-addon-whonix.md is the nearest
Whonix-family reference.

## Why not keep ce33b36f

1. Its code was written by an unrecorded session (RESUBMIT-ATTRIB `unknown` for `patch`), so under the 15 Dec rule it is
   written again here.
2. The test change sits in the fix commit (15 Dec rule: tests in their own commits).
3. It adds `meta l4proto != { tcp, udp } counter reject` to the `firewall_allow_udp=true` arm, which had no such rule:
   ICMP and other non-TCP/UDP traffic become rejected in a mode the bug doesn't touch, and the PR body says that arm
   was not run (C3.3).
4. Its neighbor discovery accept lists four ICMPv6 types; the four copies of that rule already in the repository
   (workstation input, gateway output, host output, firewall-common input) list five, with `nd-redirect` (C2.1).
5. The generated rulesets in `test-output/new/` keep the old line; the repository's rule commits update them together
   with the rule (e991bd2, 6224584).
6. The commit message is one unwrapped line with test counts and no reason (C5.1).
7. The test only swaps the asserted string: it can't tell whether neighbor discovery is accepted before the reject
   (C4.5).

## Earlier rework RESUBMIT-CODE-Whonix-whonix-firewall-w2 (15 Dec)

That lane (Claude Opus 5.5 by its notes) planned the same design and ran live arms, but it ran on lanes4: there is no
`/srv/lanes/RESUBMIT-CODE-Whonix-whonix-firewall-w2/` on aws2, so no transcript can be checked and its code counts as
unverified. Its council stopped after a blocking plan round (round 2 never ran). Reused here: its plan round critiques
as input (COUNCIL/RESUBMIT-CODE-Whonix-whonix-firewall-w2-22/round-1). Not reused: its patch, its FACTS.md and its proof
runs. Every changed line is written in this session, and the end-to-end arms are run again on the final build.

## Owner note (C1.2)

- Owner: `nft_output()` in `usr/bin/whonix-workstation-firewall`, the non-tunnel branch, `else` arm of
  `if [ "${firewall_allow_udp}" = "true" ]`: the only place the non-TCP reject is added.
- Existing pieces: the five-type neighbor discovery accept rule, written inline in 4 places with no shared function;
  `test_workstation_default` in `tests/test_firewall_dry_run.sh` with `pass`/`fail` and the `assert_*` helpers; the
  generated rulesets `test-output/new/workstation-{default,ip-list,timesync}.nft`.
- Siblings: the gateway output chain accepts neighbor discovery before its `firewall_mode_detected` split, so in every
  mode; the host output chain does the same, with the comment "Matches the gateway and workstation firewall behavior";
  the workstation input chain accepts it in every mode.
- Places this patch changes: that `else` arm; `test_workstation_default`; three generated rulesets.

## Design

- In that `else` arm, accept outgoing neighbor discovery with the existing five-type rule, then reject
  `meta l4proto != tcp`, which matches IPv4 and IPv6 and skips IPv6 extension headers.
- `firewall_allow_udp=true` and tunnel mode stay byte-identical.
- One behaviour change beyond the leak: outgoing neighbor discovery is now accepted in the opt-in
  timesync-fail-closed mode and with `outgoing_allow_ip_list`, where the final reject dropped it. This is what the
  gateway and host output chains already do in every mode, and without it the workstation can't reach the gateway's
  IPv6 address that those modes' own rules allow.
- Also beyond the leak, and intended: in timesync-fail-closed mode, IPv6 non-TCP from the sdwdate and systemcheck
  accounts to the gateway is now rejected, as IPv4 non-TCP already was.

## Commit layout (15 Dec rule)

The existing check pins the literal IPv4 rule text, so the fix alone would fail it. Three commits, each passing the
dry-run suite as CI runs it:
1. tests: the existing check matches the non-TCP reject in either form (passes on base and with the fix).
2. the fix, with the three generated rulesets (repository convention; CI compares none of them).
3. tests: neighbor discovery accept directly followed by the dual-stack reject (fails on base, passes with the fix).

## Tree that ships (16 Dec, after the round-3 shape review)

The round-3 shape review asked to remove `nd-router-advert` and `nd-redirect` from the new output accept (RFC 4861
sections 6.2.4 and 8.3: a host never sends them). The orchestrator picked that removal, the three-type tree, because
it is the smaller change and fails closed on a Tor workstation, and granted round 4 (GRANT-ROUND-4). Branch
`rework-3type`: tree 935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f, head dbf0f906707fe71ace07a7fa6a7cec5f49a81bc7 (the fix
commit's message was rewrapped so that "timesync-fail-closed" is not split across a line; the tree is unchanged).
Round 4 (shape) said ship with 0 blocking points. The three-type output rule differs on purpose from the five-type rule
of the input chain and the gateway and host output chains: those chains handle a different direction or a different
role, and this one accepts only what a host sends.

## Kind

`[bug:low]`, unchanged: the packets were seen arriving on the gateway's interface only; no security claim.
Non-security revisions of an already open PR are allowed by the brief (no pacing for rework of submitted items).
