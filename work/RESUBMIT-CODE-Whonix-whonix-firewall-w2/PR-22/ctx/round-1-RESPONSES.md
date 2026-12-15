# Responses, round 1 (plan) - Whonix/whonix-firewall#22

Author: anthropic/claude-opus-5-5 (Fable 5.2 unavailable per the writer gate; 15 Dec rule). Critiques counted:
GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and is not counted.
Diff against master: old head ce33b36f `2 files, 7 insertions(+), 3 deletions(-)`; revision `5 files, 16 insertions(+),
6 deletions(-)`. Non-test code went from +5/-1 to +3/-1; the rest is the three golden rulesets (+2/-1 each) and the test.

## GPT 6.3 Astra

BLOCKING 1 (ND accepted in timesync-fail-closed and outgoing_allow_ip_list modes): rejected, with evidence. The project
accepts outgoing ND in every mode elsewhere: the gateway's output rule (`whonix-gateway-firewall:341-342`) sits before
`if [ "${firewall_mode_detected}" = "full" ]`, the host's (`whonix-host-firewall:136-141`) has no mode condition, and the
workstation's own input rule (`whonix-workstation-firewall:188-189`) accepts incoming ND in every mode. On base the
workstation therefore accepts a neighbor solicitation in timesync mode but rejects its own advertisement with the final
rule. Neon reached the same conclusion from `gateway-timesync.nft`. Limiting the change to full mode with an empty
allow-list needs a mode condition around both rules and keeps `ip protocol != tcp` (the bug in #21) in two modes. The
exact effect is recorded for the text: in timesync-fail-closed and allow-list modes, outgoing ND is now accepted where
the final rule rejected it; the generated rulesets for those modes differ from base by exactly the two lines
(PR-22/logs-unit-arms.txt). The commit message now says the rule is the one the other chains use "in every mode".

BLOCKING 2 (IPv6 non-TCP from the time-sync accounts): rejected, with evidence. On base the `ip protocol != tcp` reject
already precedes the per-user accepts (lines 393-420), so IPv4 non-TCP from sdwdate and systemcheck is rejected in
timesync-fail-closed mode today. The traffic those exceptions exist for is TCP: sdwdate's SOCKS port 9108 (lines 367-378)
and the Control Port Filter Proxy (`tcp dport`, lines 422-427). IPv6 non-TCP from those accounts is the gap #21 names;
the revision makes IPv6 match IPv4. timesync-fail-closed is opt-in (both default configs set `firewall_mode=full`).
Added to the live run: with `firewall_mode=timesync-fail-closed` set on the patched workstation, sdwdate must succeed and
the restarter load full mode.

BLOCKING 3 (the ND assert cannot fail on a broken rule or order): fixed in the test. One check replaces the ND presence
assert: the exact five-type ND accept line in the output chain must be followed directly by
`add rule inet filter output meta l4proto != tcp counter reject`, written with the fixture's `pass`/`fail` (no new
helper). Four arms: base 94 passed 1 failed, fix 95/0, fix reverted 94/1, ND accept moved after the reject 94/1.
The reject-before-`counter accept` order is not asserted on base either and the revision doesn't move the reject; the
live run checks it (IPv6 UDP rejected locally). Fresh neighbor resolution: the live run flushes the neighbor cache, then
starts an IPv6 TCP connection to the gateway's link-local address, and records the ND rule's counter.

NON-BLOCKING:
- Keep the change in `nft_output()`, UDP-enabled and tunnel modes untouched: accepted; both rulesets are byte-identical
  to base.
- Five-type set; C3.7 note; the "only tcp can leave" comment: accepted. ND accept rule text: 4 places on base, 5 on head.
  A helper in firewall-common for this one line would touch three unrelated scripts (C1.6, C3.2), so it stays inline like
  the other four. The new one-line comment right above the ND accept says why it is there, which qualifies the older
  "only tcp can leave" note; the older note is left as it is.
- Reject C: agreed.
- Golden files: accepted; the three files whose generated rules change, skuid numbers untouched; generated
  workstation-default and workstation-ip-list are byte-identical to them, workstation-timesync differs only in skuid
  numbers, as on master.
- Live checks: accepted; IPv4 UDP (non-DNS) rejected, IPv6 TCP SYN to the gateway's link-local seen on the vif, rules and
  package versions captured per run; no counts in the commit message.
- PLAN prose: internal file; the points go into FACTS.md for the text step.

## Gemini 4 Neon

BLOCKING 1 (golden-file update misstated): fixed. The implementation inserts the ND accept and replaces the reject in all
three files (two lines for one); the PLAN text said "one line" and is corrected below.

BLOCKING 2 (ND assert): fixed, as Astra 3: exact output-chain line with the five types and `counter accept`, the reject
pinned to the output chain, and their order checked.

BLOCKING 3 (live ND check and lint): accepted. The live run waits for `whonix-firewall` to be active, flushes the
workstation's IPv6 neighbor cache, starts an IPv6 TCP connection to the gateway's link-local address, and records the ND
rule's counter and the neighbor entry. Lint: shellcheck has the same 7 findings (by message) on base and head for the
workstation script, 0 for the test; `bash -n` passes on both changed scripts; `test_reloadfirewall_errexit.sh` passes.
C1.5 modes: `firewall_allow_udp=true` and tunnel identical to base; full, timesync and allow-list differ by the two
lines; `nft --check` passes for all five on base and head.

BLOCKING 4 (scope and trade-off wording): accepted. The rule matches five ICMPv6 types at any address, like the other four
copies; it is not limited to link-local. The restricted-mode effect is stated as in Astra 1. Narrowing the five-type set
(for example dropping `nd-redirect` on a host) would be a repository-wide change and stays out.

NON-BLOCKING:
- Commit hygiene: accepted; one commit replacing ce33b36f, body wrapped at 72, no test counts, `Fixes #21` last, no
  co-author trailer; the judge signs. The ND comment stays one line but keeps its reason, because both critics asked to
  qualify "only tcp can leave".
- C1.2 sibling audit: done. Other `ip protocol` rules: `whonix-workstation-firewall:232` (input, IPv4 TCP reset; IPv6 TCP
  still reaches the final `counter reject`, so nothing passes, only the reply type differs: out of scope, tracker note),
  `:429-430` paired with `ip6 nexthdr tcp`, `firewall-common:412-413` paired, `:627-630` paired. Only line 396 let IPv6
  reach an accept.
- PLAN prose: as above, for FACTS.md.

## Decision
Option B, unchanged in scope; test strengthened; live checks extended as listed.
