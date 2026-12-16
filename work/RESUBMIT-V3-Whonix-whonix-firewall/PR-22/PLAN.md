# PLAN: Whonix/whonix-firewall#22 (rewrite of code, commits and text)

Problem. In `whonix-workstation-firewall` the output-chain rule that should let only TCP leave is
`ip protocol != tcp counter reject`, but the chain lives in `table inet filter` and `ip protocol` matches IPv4 only,
so IPv6 UDP and ICMPv6 skip it and reach the `counter accept` that follows in full mode. A Qubes-Whonix 18 workstation
has a link-local IPv6 address on eth0 by default; the 13 Dec run captured its IPv6 UDP and ICMPv6 echo on the
gateway's vif.

Owner: `nft_output()`, non-tunnel branch, `else` arm of `if [ "${firewall_allow_udp}" = "true" ]` (the only place
the rule is added). Existing idiom: the five-type ND accept rule, inline and identical in 4 places (workstation
input, gateway output, host output, firewall-common input). Fixtures: `test_workstation_default` and the
`assert_contains` helper (grep regex, used for placement checks in ce029ee), generated rulesets
`test-output/new/workstation-{default,ip-list,timesync}.nft`.

## Code options
A. Keep head ce33b36f (4-type ND accept before the `if`, new `!= { tcp, udp }` reject in the allow-udp arm). Changes
   a mode the bug doesn't touch, untested there; differs from the 4 existing ND rules; generated rulesets stale; code
   by an unrecorded session. Rejected.
B. Only in the `else` arm: the existing five-type ND accept, then `meta l4proto != tcp counter reject`. Allow-udp and
   tunnel arms byte-identical. Outgoing ND becomes accepted in timesync-fail-closed and with `outgoing_allow_ip_list`
   too (the gateway and host output chains already accept it in every mode; "Matches the gateway and workstation
   firewall behavior", whonix-host-firewall:136-141).
C. Per-family pair `ip protocol != tcp` + `ip6 nexthdr != tcp`: two rules for one idea, and `ip6 nexthdr` sees
   extension headers as non-TCP. Rejected.
D. B plus a `firewall_mode_detected = full` and empty-allow-list condition around the ND accept (the 15 Dec critic's
   ask). Adds a branch to keep ND blocked in modes whose own rules allow the gateway's IPv6 address, which ND is
   needed to reach; no maintainer asked for it. Rejected unless critics bring evidence.

## Commit layout (15 Dec rule; each commit passes the dry-run suite as CI runs it)
1. `tests: match the workstation non-TCP reject in either form` - relax the existing literal check to the regex
   `\(ip protocol\|meta l4proto\) != tcp counter reject` (passes on base and with the fix).
2. `workstation firewall: reject IPv6 non-TCP output too` - the fix plus the three generated rulesets (repository
   convention e991bd2/6224584). Body: cause, change, why ND is accepted.
3. `tests: check the workstation ND accept precedes the non-TCP reject` - replace the relaxed check with the exact
   `meta l4proto != tcp counter reject` and one inline order check in `test_workstation_default`: the line after the
   output-chain ND accept (`grep --after-context=1`) must be that reject, reported with `pass`/`fail`. It fails on
   base (no output ND rule, IPv4-only reject) and when the two rules swap; no new helper for one caller (C3.2).

## Text options
- V: what leaks and when (sentence 1 without code names), cause in one sentence, the change, the one mode change
  beyond the fix (ND in timesync/allow-list). T: where it ran, three arms, regression, untested scope, proof link.
  F: decisive lines of stock and patched probes plus counters. Trailer `Fixes #21`, then the disclosure sentence.
- Alternative: reuse commit 2's body as visible text (D2.1) - chosen if it reads as user-facing.

## Verification
Dry-run suite in a Debian trixie container with helper-scripts, per commit, plus three arms of the new check (base
fails, fix passes, fix reverted fails). Workstation rulesets per mode diffed base vs fix with `nft --check`.
`dpkg-buildpackage -b` stock and fix; installed into a throwaway whonix-workstation-18 AppVM behind a throwaway
whonix-gateway-18 on a shared Qubes OS 4.3.2 lab (aws3/aws4 unreachable now): IPv6 UDP and ICMPv6 echo probes as
user with a capture on the gateway vif, stock / fix / stock again; regression: HTTPS over Tor, IPv4 DNS, IPv6 TCP
and ND still leaving. Shortstat before/after recorded.

## Maintainers' preference (evidence)
- Rule commits update generated rulesets in step (e991bd2, 6224584, merged by Aaron Rainbolt / Patrick Schleizer).
- Placement checks over bare presence: ce029ee ("assert ... PLACEMENT, not mere presence").
- Same ND rule text everywhere; workstation header asks to keep it similar to the gateway script.

## Choice
B with the three-commit layout (to be confirmed by the plan round).
