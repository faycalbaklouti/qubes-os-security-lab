Client qubes behind qubes-miragevpn lose replies that arrive through the tunnel as IPv4 fragments, such as UDP replies larger than the tunnel MTU. Ping, small UDP, DNS and HTTP work.

`ingest_public` passes the original fragment to `Nat.of_ipv4`. The reassembled packet from `Fragments.process` is bound to `_packet` and ignored ([unikernel.ml#L230-L231](https://github.com/robur-coop/qubes-miragevpn/blob/102878042f24c46479b418c4f2f0127b1fe9524d/unikernel.ml#L230-L231)). The client side already uses the reassembled packet (L132-L133).

Reproduced on bare-metal Qubes OS 4.3.2 using main `1028780` (project Dockerfile) and an OpenVPN 2.7.10 server qube sending 2,500- and 3,500-byte UDP replies. Fragments leave the server qube's `tun0` but never reach the client qube's `eth0`. Topology and captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/robur-coop__qubes-miragevpn__25/README.md

Proposed fix #25 passes the reassembled packet to NAT. All replies arrive intact and other traffic still works.

<details><summary>Fragmented replies received by the client, main and #25</summary>

```
main:  5_udp_2500B_fragmented_reply: 0/3 intact
       5_udp_3500B_fragmented_reply: 0/3 intact
#25:   5_udp_2500B_fragmented_reply: 3/3 intact
       5_udp_3500B_fragmented_reply: 3/3 intact
```

</details>

Written with AI assistance: AI models found the bug by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.
