# DECISION: Whonix/whonix-firewall#22 - rewrite

PR: https://github.com/Whonix/whonix-firewall/pull/22 (open, 0 comments, 0 reviews; head ce33b36f; fixes our issue #21).
Base: master 919cbd69 (tag 19.6-1, unchanged since 4 Dec). Revision: one commit on master, replacing ce33b36f.
Writer: Claude Opus 5.5 (this lane; Fable 5.2 unavailable per the writer gate on 15 Dec, which the 15 Dec rule allows).

## Why not keep ce33b36f
1. It adds `meta l4proto != { tcp, udp } counter reject` to the `firewall_allow_udp=true` branch, which had no such
   rule: a behaviour change in a mode the bug doesn't touch (ICMP and other non-TCP/UDP traffic newly rejected there),
   untested, as the PR body itself says (qubes-code-quality C3.3).
2. Its ND accept lists four ICMPv6 types; the four copies of that rule already in the repository list five
   (`nd-redirect` too). The revision copies the existing line (C2.1).
3. It leaves the golden rulesets in `test-output/new/` with the old line; the repository's rule commits update them in
   the same commit (e991bd2, 6224584).
4. The commit message is one unwrapped line with test counts and backticks, and no reason (C5.1).
5. The test only swapped the assert string, so it can't tell an accept from a reject or catch a wrong order (C4.5).

## Owner note (C1.2)
- Owner: `nft_output()` in `usr/bin/whonix-workstation-firewall`, non-tunnel branch, the `else` arm of
  `if [ "${firewall_allow_udp}" = "true" ]`, the only place the rule is added.
- Existing pieces: the five-type ND accept rule, written inline in 4 places (workstation input, gateway output, host
  output, firewall-common input; no shared function); the fixture `test_workstation_default` in
  `tests/test_firewall_dry_run.sh`; the golden rulesets.
- Siblings: the gateway and host output chains accept ND before their mode split; the workstation input chain accepts
  ND in every mode.
- Places this patch changes: that `else` arm; `test_workstation_default`; three golden rulesets.

## Counts (C3.7, C3.1, C6.4)
- ND accept rule text: 4 places on base, 5 on head. Reason: the same rule in a fifth chain; a helper in firewall-common
  for one line would touch three unrelated scripts (C3.2, C1.6).
- `ip protocol != tcp`: 1 on base, 0 on head.
- Non-test code lines changed: old head 6 (+5/-1), revision 4 (+3/-1).
- `git diff --shortstat` against master: old head `2 files changed, 7 insertions(+), 3 deletions(-)`; revision
  `5 files changed, 16 insertions(+), 6 deletions(-)`. The growth is the three golden rulesets (+2/-1 each,
  repository convention) and the order check in the test (+7/-2). No maintainer has commented on the PR.

## Behaviour beyond the bug (C3.3), stated for the text
- In non-tunnel modes, IPv6 traffic other than TCP is rejected like IPv4: UDP, ICMPv6 echo, MLD reports, other ICMPv6.
- Outgoing ND (the five types, any address) is accepted in every non-tunnel mode, including the opt-in
  timesync-fail-closed mode and with `outgoing_allow_ip_list`, where the final rule rejected it before. This matches the
  gateway and host output chains and the workstation input chain.
- Unchanged, byte-identical rulesets: `firewall_allow_udp=true` and tunnel mode.

## Sibling audit (C1.2)
Other `ip protocol` rules: `whonix-workstation-firewall:232` (input, IPv4 TCP reset; IPv6 TCP still reaches the final
`counter reject`, so only the reply type differs), `:429-430` paired with `ip6 nexthdr tcp`, `firewall-common:412-413`
paired, `:627-630` paired. Only line 396 let IPv6 reach an accept. Line 232 is a tracker note, not part of this PR.

## Review findings triage (C3.8)
Council round 1 (plan): Astra 3 blocking, Neon 4 blocking; answers in COUNCIL/.../round-1/RESPONSES.md:
(a) fixed in the owner: order check in the test, golden files, wording; (d) rejected with evidence: narrowing ND
to full mode (the project accepts outgoing ND in every mode elsewhere), keeping IPv6 non-TCP for the time-sync
accounts (IPv4 non-TCP is already rejected for them). No (b) or (c) items.

## Submission status
Non-security (`[bug:low]`, defense in depth: the packets were seen on the gateway's interface only). New non-security
submissions are stopped since 14 Dec; this is a revision of an open PR that the lane task asks for, so the judge decides
whether to push it.
