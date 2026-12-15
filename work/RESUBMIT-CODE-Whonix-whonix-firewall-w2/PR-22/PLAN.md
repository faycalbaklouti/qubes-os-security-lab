# PLAN: Whonix/whonix-firewall#22 (revision)

Problem. In `whonix-workstation-firewall`, the output-chain rule meant to let only TCP leave is
`ip protocol != tcp counter reject`, but the chain is in `table inet filter` and `ip protocol` matches IPv4
only, so IPv6 UDP and ICMPv6 skip it and reach the following `counter accept` in full mode. A Qubes
`whonix-workstation-18` qube has link-local IPv6 on `eth0` by default; the 13 Dec live run captured IPv6 UDP
and ICMPv6 echo from the workstation on the gateway's `vif` (base), none with the fix.

Owner: `nft_output()`, the non-tunnel branch, `else` arm of `if [ "${firewall_allow_udp}" = "true" ]`
(the only place the rule is added). Existing idiom: the ND accept
`icmpv6 type "{ nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert, nd-redirect }" counter accept`
is written inline, identical, in 4 places (workstation input, gateway output, host output, firewall-common
input); no shared function. Fixtures: `tests/test_firewall_dry_run.sh` `test_workstation_default`, and the golden
rulesets `test-output/new/workstation-{default,ip-list,timesync}.nft` (they hold the changed line).

## Options
A. Keep head ce33b36f: `meta l4proto != tcp`, a 4-type ND accept before the `if`, plus a new
   `meta l4proto != { tcp, udp }` reject in the `firewall_allow_udp=true` arm, assert updated.
   Cons: the allow-udp hunk changes a mode the bug doesn't touch (ICMP newly rejected there; untested, the PR
   body says so); the ND rule differs from the 4 existing ones (no `nd-redirect`); golden files left stale;
   commit message is one unwrapped line with test counts.
B. Minimal rewrite, only in the `else` arm: ND accept written exactly as the 4 existing rules, then
   `meta l4proto != tcp counter reject`. Allow-udp arm untouched. Replace the existing assert with one check
   that the five-type ND accept in the output chain is directly followed by the dual-stack reject, and in the
   3 golden files replace the old reject line with the two new lines (skuid numbers untouched).
   Cons: outgoing ND (the five ICMPv6 types, any address, as in the other four copies) becomes accepted in the
   opt-in timesync-fail-closed mode and with outgoing_allow_ip_list too, where the final reject used to catch
   it; needed anyway in full mode, where rejecting ND would break IPv6 to the gateway.
C. Per-family pair (`ip protocol != tcp` + `ip6 nexthdr != tcp`): two rules for one idea; `ip6 nexthdr`
   stops at extension headers, `meta l4proto` does not. Rejected.
D. ND accept at the top of the output chain for all modes, as the gateway/host do: also changes tunnel mode.
   Rejected (beyond the bug).

## Maintainers' preference (evidence)
- The host firewall's ND output rule says it "Matches the gateway and workstation firewall behavior"
  (whonix-host-firewall:136-141): they expect ND to pass on the workstation, which B keeps under the fix.
- Same ND text in 4 places; the workstation header NOTE asks to keep it similar to the gateway script.
- Rule commits update the golden files in step: e991bd2 and 6224584 (merged by Aaron Rainbolt).
- Smallest behaviour change: qubes-code-quality C3.3; the PR body already flagged the allow-udp hunk as
  untested.

## Verification
Dry-run suite as CI runs it, three arms (base fails the two asserts, fix passes, fix reverted fails).
`.deb` stock/patched/reverted via `dpkg-buildpackage -b` on Debian 13, installed into a throwaway
`whonix-workstation-18` clone on a shared Qubes OS 4.3.2 lab: IPv6 UDP and ICMPv6 echo to `ff02::1` and the
gateway link-local with a capture on the gateway `vif`; regression: HTTPS over Tor, IPv6 neighbor entry for
the gateway still resolves, IPv4 DNS. Diff size before/after recorded.

## Choice
B, kept after council round 1 (Astra asked for a narrower scope, Neon chose B; the evidence on outgoing ND in
every mode is in round-1/RESPONSES.md). The test became one order check; the live run gained the checks both
critics listed.
