A client qube behind qubes-miragevpn gets no answer when a reply arrives through the tunnel as IPv4 fragments, for example a UDP reply bigger than the tunnel MTU. Ping, small UDP, DNS and HTTP work.

After reassembly, `ingest_public` hands the original fragment to `Nat.of_ipv4` instead of the complete packet: the result of `Fragments.process` is bound to `_packet` and dropped ([unikernel.ml#L230-L231](https://github.com/robur-coop/qubes-miragevpn/blob/102878042f24c46479b418c4f2f0127b1fe9524d/unikernel.ml#L230-L231)). The client-side path at L132-L133 already uses the reassembled packet.

I saw it on bare-metal Qubes OS 4.3.2 with main `1028780` built with the project's Dockerfile, and an OpenVPN 2.7.10 server qube sending 2,500 and 3,500-byte UDP replies. The fragments leave `tun0` in the server qube, and none reach `eth0` in the client qube. The topology and captures are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/robur-coop__qubes-miragevpn__25/README.md

Proposed fix: #25, which passes the reassembled packet to NAT. With it all replies arrive intact, and the other traffic works as before.

<details><summary>Fragmented replies received by the client, main and #25</summary>

```
main:  5_udp_2500B_fragmented_reply: 0/3 intact
       5_udp_3500B_fragmented_reply: 0/3 intact
#25:   5_udp_2500B_fragmented_reply: 3/3 intact
       5_udp_3500B_fragmented_reply: 3/3 intact
```

</details>

Written with AI assistance: AI models found the bug by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.
