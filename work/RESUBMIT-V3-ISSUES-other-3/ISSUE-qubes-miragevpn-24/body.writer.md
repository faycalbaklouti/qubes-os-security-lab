# Client qubes lose IPv4-fragmented UDP replies from the tunnel [bug:mid]

**Summary**

A client qube behind qubes-miragevpn gets no answer when a reply arrives through the tunnel as IPv4 fragments, for example a UDP reply bigger than the tunnel MTU. Ping, small UDP, DNS and HTTP work.

I think the cause is in `ingest_public` ([unikernel.ml#L230-L231](https://github.com/robur-coop/qubes-miragevpn/blob/102878042f24c46479b418c4f2f0127b1fe9524d/unikernel.ml#L230-L231)). It passes each packet to `Fragments.process`, binds the reassembled result to `_packet` and drops it, then hands the original fragment to `Nat.of_ipv4`, so a fragmented reply is never delivered. The client-side path at L132-L133 already uses the reassembled packet.

**Steps to reproduce**

From a client qube behind qubes-miragevpn, have a host on the VPN side send a UDP reply larger than the tunnel MTU. I used a UDP server in the OpenVPN server qube sending 2,500 and 3,500-byte replies. There is no single command that reproduces it without that server; the topology is on the proof page.

**Expected**

The reassembled reply reaches the client.

**Actual**

Nothing reaches the client.

**Affected**

main 1028780, the current HEAD (same hash as the upstream qubes-miragevpn.sha256). No workaround known.

**Proposed fix**

#25 passes the reassembled packet to NAT.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 (Xen 4.19.6): a client qube behind qubes-miragevpn built with the project's Dockerfile, and an OpenVPN 2.7.10 server qube, with captures on the server's `tun0` and the client's `eth0`. On main the fragmented UDP replies leave the server's `tun0` and none reach the client's `eth0`; with #25 they all arrive intact. Ping, small UDP, DNS and HTTP work on both. I did not test IPv6, an external uplink behind the server, or outbound packets above the 1439-byte tunnel MTU. Full logs and the topology are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/robur-coop__qubes-miragevpn__25/README.md).

</details>

<details><summary>Decisive lines</summary>

```
main:  5_udp_2500B_fragmented_reply: 0/3 intact
       5_udp_3500B_fragmented_reply: 0/3 intact
#25:   5_udp_2500B_fragmented_reply: 3/3 intact
       5_udp_3500B_fragmented_reply: 3/3 intact
```

</details>

AI models found the bug by code reading, built both unikernels, ran the test and wrote this text; nobody re-ran the test by hand.
