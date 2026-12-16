# FACTS: robur-coop/qubes-miragevpn#24

Kind and tag: bug, [bug:mid] (kept). No security claim; no security-grounds paragraph.

Title (new): Client qubes lose IPv4-fragmented UDP replies from the tunnel [bug:mid]
(old: ingest_public discards Fragments.process reassembled packet and passes raw fragments to Nat.of_ipv4 [bug:mid])

What the user sees: a client qube behind qubes-miragevpn gets no answer when a reply arrives through the tunnel as IPv4 fragments (for example a UDP reply bigger than the tunnel MTU). Ping, small UDP, DNS and HTTP work.

Who hits it and when: any client of qubes-miragevpn that receives a fragmented IPv4 packet from the VPN side.

Cause (one sentence): `ingest_public` passes each packet to `Fragments.process`, binds the reassembled result to `_packet` and drops it, then hands the original fragment to `Nat.of_ipv4`, so a fragmented reply is never delivered.
Cause permalink: https://github.com/robur-coop/qubes-miragevpn/blob/102878042f24c46479b418c4f2f0127b1fe9524d/unikernel.ml#L230-L231
(The client-side path at L132-L133 already uses the reassembled packet.)

Observed (bare-metal Qubes OS 4.3.2, Xen 4.19.6; client qube -> qubes-miragevpn built with the project's Dockerfile -> OpenVPN 2.7.10 server qube; captures on the server's `tun0` and the client's `eth0`):
- main 1028780 (same hash as upstream qubes-miragevpn.sha256): the fragmented UDP replies leave the server's `tun0`, none reach the client's `eth0`.
- PR #25: all arrive intact.
- Ping, small UDP, DNS and HTTP work on both.

Decisive lines (one fold, verbatim from the proof page and the PR):
```
main:  5_udp_2500B_fragmented_reply: 0/3 intact
       5_udp_3500B_fragmented_reply: 0/3 intact
#25:   5_udp_2500B_fragmented_reply: 3/3 intact
       5_udp_3500B_fragmented_reply: 3/3 intact
```

Expected: the reassembled reply reaches the client.
Actual: nothing reaches the client.

Steps: from a client qube behind qubes-miragevpn, have a host on the VPN side send a UDP reply larger than the tunnel MTU (the test used 2,500 and 3,500-byte replies from a UDP server in the OpenVPN server qube); it never arrives. No single command reproduces it without that server; the topology is on the proof page.

Not covered: IPv6, an external uplink behind the server, outbound packets above the 1439-byte tunnel MTU.

Fix (say 'Proposed fix: #25'): our PR #25 (https://github.com/robur-coop/qubes-miragevpn/pull/25, "Fixes #24", open) passes the reassembled packet to NAT.
Workaround: none known.
Affected: main 1028780, the current HEAD.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/robur-coop__qubes-miragevpn__25/README.md

Disclosure facts: AI models found the bug by code reading, built both unikernels, ran the bare-metal test and wrote this text; nobody re-ran the test by hand.
