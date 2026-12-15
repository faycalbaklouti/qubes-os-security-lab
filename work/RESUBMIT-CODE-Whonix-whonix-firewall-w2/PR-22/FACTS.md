# FACTS (D1) for the Whonix/whonix-firewall#22 text - for the prose step, not the body itself

Written from the final diff and the proof (rule D1.1). Placement per fact: V visible, F fold, P proof folder, X drop.
Title stays: `workstation firewall: use meta l4proto != tcp in inet table [bug:low]`. The current body was drafted by
Gemini 4 Carbon and Gemini 4 Neon (RESUBMIT-ATTRIB), so it needs a new text from Fable or Opus, not an edit.

## Symptom (V; sentence 1 without code names)
- In its default mode, Whonix-Workstation's firewall lets IPv6 UDP and ICMPv6 out, although its comment says only TCP
  may leave; IPv4 UDP is rejected. On a Qubes-Whonix 18 workstation, IPv6 UDP datagrams and ICMPv6 echo requests from
  a user process arrived on the Whonix-Gateway's interface.

## Who and when (V)
- Any Whonix-Workstation whose network interface has IPv6: a Qubes-Whonix 18 workstation has a link-local address on
  eth0 out of the box (disable_ipv6 = 0). Full mode (the default), no tunnel (`TUNNEL_FIREWALL_ENABLE` unset),
  `firewall_allow_udp` unset.

## Cause (V, one sentence)
- The output chain is in `table inet filter`, so it sees IPv4 and IPv6, but the rule `ip protocol != tcp` matches IPv4
  packets only, and IPv6 non-TCP reaches the `counter accept` that follows in full mode.

## The change (V, behaviour terms)
- The reject becomes `meta l4proto != tcp`, which matches both families.
- ICMPv6 neighbor discovery is accepted right before it, with the same rule the input chain and the gateway and host
  output chains use, so IPv6 on the link to the gateway keeps working.
- One existing test check now requires the ND accept followed directly by the dual-stack reject; the three generated
  example rulesets in `test-output/new/` that hold the line are updated.

## Behaviour beyond the fix (V, one clause; D2.3)
- Outgoing ND is now accepted in the opt-in timesync-fail-closed mode and with `outgoing_allow_ip_list`, where the last
  rule rejected it before; this matches the gateway and host output chains. `firewall_allow_udp=true` and tunnel mode
  generate byte-identical rulesets.

## Why this design (V only if asked; F otherwise)
- One family-independent rule instead of a second `ip6 nexthdr` rule (`meta l4proto` also skips IPv6 extension headers).
- Without the ND accept, the new reject would drop the workstation's neighbor solicitations.

## Verification (V: one or two sentences; F: traces; P: logs)
- Dry-run suite as CI runs it (Debian 13, nftables 1.1.3): base with the new check 94 passed 1 failed; the change 95/0;
  the change reverted 94/1; ND accept moved after the reject 94/1 (P: logs/unit-and-mode-checks.log).
- Rulesets per mode, base vs the change: full, timesync-fail-closed and allow-list differ by the two lines;
  `firewall_allow_udp=true` and tunnel are identical; `nft --check` passes for all (P).
- Build: `dpkg-buildpackage -b` on Debian 13; master builds to the same files as the official
  `whonix-firewall_19.6-1_all.deb`; this build differs only in `/usr/bin/whonix-workstation-firewall` (P: build/).
- Live, Qubes OS 4.3.2, throwaway Whonix-Workstation 18 behind a throwaway Whonix-Gateway 18, builds installed with dpkg
  in the running workstation, probes as user, sniffer on the gateway's interface to the workstation (P: logs/1-3):
  | | stock 3:19.6-1 | this change | stock again |
  |---|---|---|---|
  | IPv6 UDP to ff02::1 and to the gateway's link-local address | sent, 9 arrived | rejected locally, 0 arrived | sent, 9 arrived |
  | ICMPv6 echo requests to ff02::1 | 4 arrived | rejected locally, 0 arrived | 4 arrived |
  | IPv4 UDP to the gateway | rejected locally | rejected locally | rejected locally |
  | IPv6 TCP SYN / neighbor solicitations | 6 / 6 arrived | 6 / 6 arrived | 7 / 6 arrived |
  | DNS and HTTPS over Tor | works | works | works |
  V: one or two sentences with the first two rows; F: the stock and revision probe output plus the output-chain
  counters (`meta l4proto != tcp counter packets 10`, ND accept `counter packets 6`).
- Opt-in `firewall_mode=timesync-fail-closed` with this change: loaded in that mode, sdwdate succeeded 12 s after a
  restart, then the restarter loaded full mode (F or P: logs/2-revision-timesync.log).
- Lab setting (F/P): the gateway answered no neighbor solicitation on this link with any build, so the second probe
  round set a static neighbor entry to get unicast IPv6 on the link.
- shellcheck: same findings on base and head for the script; none for the test.

## Limits (V: at most one)
- V: the packets were observed arriving on the gateway's interface; nothing here shows them going past the gateway.
- P: Non-Qubes-Whonix not run; an answered neighbor solicitation was not observed with any build (lab setting above).

## Kind and priority
- `[bug:low]`, unchanged. Defense in depth; no security claim.

## References and trailer
- `Fixes #21` (issue by us). Earlier record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md
- New proof: PROOF_URL (proof-for-publish/Whonix__whonix-firewall__22-revision).
- Models used (RESUBMIT-ATTRIB and this lane): finding by Gemini 4 Carbon, verification by Gemini 4 Carbon and Claude
  Opus 5.5, patch by Claude Opus 5.5, review by COUNCIL CRITICS (fill from the council records), text by the prose
  step's model.
- `Written with AI assistance.` last.

## Not in the visible text
- Council, lane names, lab names, KSM, the old head's history.
