# L5b-whonix-firewall-22-body: done

Target: https://github.com/Whonix/whonix-firewall/pull/22 (in-place body edit, posted 2026-12-13T02:38Z with add_traces.py through `JQ-L5b/apply.py`).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6c16a5373183411604deab80146a28d18d5725f/proofs/Whonix__whonix-firewall__22/README.md

## Gates
1. PR open, not draft, head `ce33b36f30ed5fabb7cab658104e68d33573d8d4` = the head the proof built. 0 comments, reviews or threads; nothing quoted or answered.
2. Proof: `.deb` builds of base 919cbd69 and head ce33b36f in a whonix-workstation-18 clone, AF_PACKET capture on the gateway's vif. Before: 3 IPv6 UDP + 2 ICMPv6 echo (multicast ff02::1) captured on the vif, IPv4 UDP rejected locally. After: IPv6 sends rejected locally (EPERM), 0 captured, `meta l4proto != tcp` counter 5. Regression: HTTPS over Tor IsTor true; repo tests 95/95 + reloadfirewall errexit pass. Default mode passes. The firewall_allow_udp=true branch is untested, which the body now says.
3. Clarity: replaced stale key lines and an overclaim; described the full change.

## What changed against the live body and the lane draft
- The draft's capture lines (`23:52:54 ... sport=42346`) are from an earlier run and don't appear in the published proof; the key lines now quote the published before/after logs (checked line by line).
- The draft said the 95-check dry run covers `firewall_allow_udp=true`. No dry-run test sets it (the tunnel test sets only TUNNEL_FIREWALL_ENABLE), and the live run didn't either. The body now states that the new `meta l4proto != { tcp, udp }` rule is untested and that ICMP is newly rejected in that mode. Follow-up for the orchestrator: a dry-run case with firewall_allow_udp=true would close this gap before the maintainer asks.
- The live body described only the `ip protocol` -> `meta l4proto` swap. The body now also names the ICMPv6 Neighbor Discovery accept (mirrors the existing input-chain rule) and the new rule in the UDP branch.
- Impact kept as defense in depth, with the new fact from the run (eth0 has link-local IPv6 by default in the workstation qube) and the limit (packets were seen on the gateway's vif only; the run enabled IPv6 on the gateway vif for a unicast target, and all captured packets were multicast).
- Folds: before, after, Tor HTTPS regression, repo tests. ANSI stripped; lab qube names e2e-l5-ws / e2e-l5-gw -> test-ws / test-gw in the folded traces.

## Rendered check
Live body identical to the dump (29673 chars), OPEN, head unchanged, <details> 4/4, fence lines 10, disclosure last. GitHub render: 4 <details>, 5 <pre>, no stray fence. Logged with log_action.sh.
