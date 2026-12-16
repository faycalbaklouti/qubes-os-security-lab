# Council RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24, round 2 (prose, robur-coop/qubes-miragevpn), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 43 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A client qube behind qubes-miragevpn gets no answer when a reply arrives through the tunnel as IPv4 fragments, for example a UDP reply bigger than the tunnel MTU." WITH "Client qubes behind qubes-miragevpn lose replies that arrive through the tunnel as IPv4 fragments, such as UDP replies larger than the tunnel MTU."
- REPLACE "After reassembly, `ingest_public` hands the original fragment to `Nat.of_ipv4` instead of the complete packet: the result of `Fragments.process` is bound to `_packet` and dropped" WITH "`ingest_public` passes the original fragment to `Nat.of_ipv4`. The reassembled packet from `Fragments.process` is bound to `_packet` and ignored"
- REPLACE "The client-side path at L132-L133 already uses the reassembled packet." WITH "The client side already uses the reassembled packet (L132-L133)."
- REPLACE "I saw it on bare-metal Qubes OS 4.3.2 with main `1028780` built with the project's Dockerfile, and an OpenVPN 2.7.10 server qube sending 2,500 and 3,500-byte UDP replies." WITH "Reproduced on bare-metal Qubes OS 4.3.2 using main `1028780` (project Dockerfile) and an OpenVPN 2.7.10 server qube sending 2,500- and 3,500-byte UDP replies."
- REPLACE "The fragments leave `tun0` in the server qube, and none reach `eth0` in the client qube." WITH "Fragments leave the server qube's `tun0` but never reach the client qube's `eth0`."
- REPLACE "The topology and captures are on the proof page:" WITH "Topology and captures:"
- REPLACE "Proposed fix: #25, which passes the reassembled packet to NAT. With it all replies arrive intact, and the other traffic works as before." WITH "Proposed fix #25 passes the reassembled packet to NAT. All replies arrive intact and other traffic still works."

### Reader

1. Client qubes behind qubes-miragevpn lose fragmented IPv4 replies because the VPN passes an original fragment to NAT instead of the reassembled packet. PR #25 fixes this by using the packet that the existing reassembly code returns.

2. Client qubes lose replies that arrive through the tunnel as IPv4 fragments, including large UDP replies. Ping, small UDP replies, DNS and HTTP still work in the reported tests.

3. `ingest_public` passes the reassembled packet from `Fragments.process` to `Nat.of_ipv4`.

4. The reassembly code already produces the packet NAT needs. The client side already uses that result.

5. I'd check that NAT receives the complete packet exactly once, including when fragments arrive out of order, and that incomplete packets aren't forwarded. I'd also check the captures for the reported before-and-after results.

6. I skimmed these sentences:

   > Reproduced on bare-metal Qubes OS 4.3.2 using main `1028780` (project Dockerfile) and an OpenVPN 2.7.10 server qube sending 2,500- and 3,500-byte UDP replies.

   > Written with AI assistance: AI models found the bug by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.

7. There's no “Testing and verification” section. I'd open “Fragmented replies received by the client, main and #25” to compare the actual results before merging.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-miragevpn-24/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Client qubes don't receive UDP replies that arrive through the VPN tunnel as IPv4 fragments. The issue concerns incoming replies.

2. Client qubes lose fragmented IPv4 UDP replies from the tunnel.

3. Not stated.

4. Not stated.

5. Where are the fragments dropped? I'd check that the fix delivers fragmented replies and that ordinary UDP replies still work.

6. None.

7. Yes. I'd want to see the same fragmented reply reach the client after the fix. No testing section is visible here.
