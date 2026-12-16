1. Client qubes behind qubes-miragevpn lose fragmented IPv4 replies because the VPN passes an original fragment to NAT instead of the reassembled packet. PR #25 fixes this by using the packet that the existing reassembly code returns.

2. Client qubes lose replies that arrive through the tunnel as IPv4 fragments, including large UDP replies. Ping, small UDP replies, DNS and HTTP still work in the reported tests.

3. `ingest_public` passes the reassembled packet from `Fragments.process` to `Nat.of_ipv4`.

4. The reassembly code already produces the packet NAT needs. The client side already uses that result.

5. I'd check that NAT receives the complete packet exactly once, including when fragments arrive out of order, and that incomplete packets aren't forwarded. I'd also check the captures for the reported before-and-after results.

6. I skimmed these sentences:

   > Reproduced on bare-metal Qubes OS 4.3.2 using main `1028780` (project Dockerfile) and an OpenVPN 2.7.10 server qube sending 2,500- and 3,500-byte UDP replies.

   > Written with AI assistance: AI models found the bug by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.

7. There's no “Testing and verification” section. I'd open “Fragmented replies received by the client, main and #25” to compare the actual results before merging.
