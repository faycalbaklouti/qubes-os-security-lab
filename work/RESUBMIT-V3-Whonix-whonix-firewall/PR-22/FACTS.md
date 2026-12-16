# FACTS (D1) for Whonix/whonix-firewall#22 - input for the prose step, not the body

Written from the final diff (tree cbcdff60, head 2c2501d) and the proof folder. Placement: V visible, T bold Testing
and verification fold, F plain trace folds, P proof page, X drop. Title stays
`workstation firewall: use meta l4proto != tcp in inet table [bug:low]`; the subject of the fix commit is now
`workstation firewall: reject IPv6 non-TCP output too`, so the title may follow it:
`workstation firewall: reject IPv6 non-TCP output too [bug:low]`.

STATE: the shape round (round 3) said shrink (drop `nd-router-advert` and `nd-redirect` from the output accept). The
item is held for the orchestrator; no body was written (D1.1: the text is written after the shape review says ship).
If the three-type tree (branch rework-3type, tree 935a8d0e) is chosen, the rule wording below changes accordingly.

## Symptom (V; sentence 1 without code names)
- In its default full mode, Whonix-Workstation's firewall lets IPv6 UDP and ICMPv6 out, although it rejects IPv4
  traffic other than TCP. On a Qubes-Whonix 18 workstation, IPv6 UDP datagrams and ICMPv6 echo requests sent by a
  user process reached Whonix-Gateway's interface to the workstation.

## Who and when (V)
- Any Whonix-Workstation with IPv6 on its interface. A Qubes-Whonix 18 workstation has a link-local address on eth0
  out of the box (`disable_ipv6 = 0`). Full mode, no tunnel, `firewall_allow_udp` unset, `outgoing_allow_ip_list`
  empty.

## Cause (V, one sentence)
- The output chain is in `table inet filter` and sees both families, but the rule meant to let only TCP leave is
  `ip protocol != tcp`, which matches IPv4 only, so IPv6 non-TCP packets reach the `counter accept` that follows.

## Change (V, behaviour terms)
- The reject becomes `meta l4proto != tcp`, which matches both families.
- ICMPv6 neighbor discovery is accepted right before it, with the same rule the input chain and the gateway and host
  output chains use, so IPv6 on the link to the gateway keeps working.
- Three generated example rulesets in `test-output/new/` are updated with the rule. Tests are in their own commits:
  the existing check first accepts either form, and the last commit checks the order ND accept, non-TCP reject,
  full-mode accept.

## Behaviour beyond the fix (V, one or two sentences)
- In timesync-fail-closed mode and with `outgoing_allow_ip_list`, outgoing neighbor discovery used to hit the final
  reject and is now accepted, as on the gateway and host; in timesync-fail-closed mode IPv6 non-TCP from the sdwdate
  and systemcheck accounts is now rejected, as IPv4 non-TCP already was.
- `firewall_allow_udp=true` and tunnel mode generate byte-identical rulesets (P: logs/modes-results.txt).

## Why this design (F or V if asked)
- One family-independent rule instead of a second `ip6 nexthdr` rule; `meta l4proto` also skips IPv6 extension
  headers.
- Without the ND accept the new reject would drop the workstation's neighbor solicitations.

## Verification
- T: dry-run suite as CI runs it (Debian 13 container, helper-scripts master, nftables 1.1.3): 95 passed, 0 failed
  on master and on each of the three commits; the new order check fails on master, with the fix reverted, with the
  two rules swapped, with both moved below the full-mode accept, with the ND verdict changed to drop, and with
  `nd-neighbor-advert` removed (94 passed, 1 failed each). P: logs/suite-results.txt, logs/suite-*.log.
- T: workstation rulesets per mode, master vs fix, all pass `nft --check`; full, timesync-fail-closed and allow-list
  differ by the two lines; allow-udp and tunnel identical. P: logs/modes-results.txt, rulesets/.
- T: `dpkg-buildpackage -b` of master and of the fix (Debian 13): 3:19.6-1 packages that differ only in
  `/usr/bin/whonix-workstation-firewall`. P: logs/build-results.txt, build/sums-*.txt.
- T/F: live run on Qubes OS 4.3.2 (results: LIVE section below, filled from logs/live-*.log).
- shellcheck: the same codes on master and on the fix for the script and the test (2 SC1091, 2 SC2034, 6 SC2154).

## LIVE (filled after the run)

## Limits (V at most one)
- V: the packets were seen arriving on the gateway's interface only; nothing here shows them going past the gateway.

## Kind
- `[bug:low]`, unchanged; defense in depth, no security claim.

## References and trailer
- `Fixes #21`. Earlier proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md
- New proof: PROOF_URL (proof-for-publish/Whonix__whonix-firewall__22-rework).
- Disclosure sentence (added from the records, not by the writer): `Written with AI assistance: an AI model found the
  bug in a code audit; Claude Opus 5.5 wrote the patch and tests and ran the test suite, the package builds and the
  live run on Qubes OS 4.3.2; another model reviewed the plan and the patch.`
